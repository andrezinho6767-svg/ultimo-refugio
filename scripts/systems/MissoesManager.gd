extends Node
class_name MissoesManager
# Missões v99 — diárias (MIS), extras, escudos (ESC), crônicas, marcos de PB
# e semanais escolhidas (a seção 7 não define semana). Lê data/missoes.json.
# Não é autoload. Não altera DailyMissions, SaveManager, ForgeManager nem a UI.
#
# Registro:
#   MissoesManager.instancia()
#   MissoesManager.garantir(host)
# Persistência: chave extra save_data["missoes_v99"].
# DailyMissions continua no autoload legado (chave daily_missions).

signal missao_progresso(id: String, progresso: int, meta: int)
signal missao_concluida(id: String)
signal recompensa_resgatada(id: String, recompensa: Dictionary)
signal missoes_resetadas(periodo: String)
signal historia_desbloqueada(id: String)
signal falha(id: String, motivo: String)

const DATA_PATH := "res://data/missoes.json"
const SAVE_KEY := "missoes_v99"
const GROUP := "missoes_sys"

static var _instancia: MissoesManager = null

var data: Dictionary = {}
var dia: String = ""
var semana: String = ""
var diarias: Dictionary = {}       # id -> {progresso, concluida, resgatada}
var extras: Dictionary = {}
var escudos: Dictionary = {}       # id -> {nivel, progresso, resgatados}
var cronicas: Dictionary = {}      # id -> {progresso, concluida, resgatada, desbloqueada}
var marcos: Dictionary = {}        # trilha -> {progresso, resgatados: []}
var semanais: Dictionary = {}      # id -> {progresso, concluida, resgatada}
var semanais_ativas: Array = []
var pontos_atividade: int = 0
var bau_semanal_resgatado: bool = false
var _now_unix: int = -1
var _nivel_override: int = -1
var _save_override: Node = null
var _eco_override: Node = null
var _forge_override: Node = null
var _auto_persist: bool = true
var _loaded: bool = false
var _adaptadores: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	_instancia = self
	load_data()
	carregar()
	ligar_adaptadores()


static func obter() -> MissoesManager:
	return instancia()


static func instancia() -> MissoesManager:
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null:
		var existente := arvore.root.get_node_or_null("MissoesSys")
		if existente is MissoesManager:
			_instancia = existente
			return _instancia
	var no := MissoesManager.new()
	no.name = "MissoesSys"
	_instancia = no
	no.load_data()
	no.carregar()
	if arvore != null and arvore.root != null:
		if arvore.root.is_inside_tree():
			arvore.root.add_child(no)
		else:
			arvore.root.add_child.call_deferred(no)
	return no


static func garantir(host: Node) -> MissoesManager:
	var atual_no := instancia()
	if host != null and atual_no.get_parent() == null and host.is_inside_tree():
		host.add_child(atual_no)
	return atual_no


func configurar(save: Node = null, economia: Node = null, forja: Node = null, persistir_auto: bool = true) -> void:
	_save_override = save
	_eco_override = economia
	_forge_override = forja
	_auto_persist = persistir_auto


func set_now_unix(ts: int) -> void:
	_now_unix = ts
	_checar_reset()


func clear_now_override() -> void:
	_now_unix = -1


func set_nivel_conta(nivel: int) -> void:
	_nivel_override = nivel
	_atualizar_desbloqueio_cronicas()


func load_data() -> void:
	data = _read_json(DATA_PATH)
	_loaded = true
	_garantir_estado()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return {}
	return json.data


func now_unix() -> int:
	if _now_unix >= 0:
		return _now_unix
	return int(Time.get_unix_time_from_system())


func nivel_conta() -> int:
	if _nivel_override >= 1:
		return _nivel_override
	var prog := _no("Progression")
	if prog != null and "level" in prog:
		return maxi(1, int(prog.level))
	var save := _save()
	if save != null:
		return maxi(1, int(save.save_data.get("nivel", 1)))
	return 1


# ---------------------------------------------------------------- consultas

func listar_diarias() -> Array:
	_checar_reset()
	return _listar_defs(data.get("diarias", []), diarias, "diaria")


func listar_extras() -> Array:
	return _listar_defs(data.get("extras", []), extras, "extra")


func listar_semanais() -> Array:
	_checar_reset()
	var defs: Array = []
	for id in semanais_ativas:
		var def := _def_por_id(data.get("semanais", {}).get("pool", []), str(id))
		if not def.is_empty():
			defs.append(def)
	return _listar_defs(defs, semanais, "semanal")


func pontos_da_semana() -> int:
	_checar_reset()
	return pontos_atividade


func bau_semanal() -> Dictionary:
	_checar_reset()
	var cfg: Dictionary = data.get("semanais", {}).get("bau", {})
	return {
		"pontos": pontos_atividade,
		"meta": int(cfg.get("pontos", 8)),
		"premio": cfg.get("premio", {}),
		"resgatado": bau_semanal_resgatado,
		"disponivel": pontos_atividade >= int(cfg.get("pontos", 8)) and not bau_semanal_resgatado,
		"origem": "escolhido",
	}


func listar_escudos() -> Array:
	var out: Array = []
	for def in data.get("escudos", {}).get("lista", []):
		var id := str(def.get("id", ""))
		var st: Dictionary = escudos.get(id, _escudo_novo())
		var nv := int(st.get("nivel", 1))
		out.append({
			"id": "esc_" + id,
			"nome": str(def.get("nome", id)),
			"tipo": str(def.get("tipo", "")),
			"nivel": nv,
			"meta": meta_escudo(id, nv),
			"progresso": int(st.get("progresso", 0)),
			"premio": premio_escudo(nv),
			"grupo": "escudo",
		})
	return out


func listar_cronicas() -> Array:
	_atualizar_desbloqueio_cronicas()
	var out: Array = []
	for def in data.get("cronicas", []):
		var id := str(def.get("id", ""))
		var st: Dictionary = cronicas.get(id, {})
		out.append({
			"id": id,
			"titulo": str(def.get("titulo", "")),
			"nivel": int(def.get("nivel", 1)),
			"tipo": str(def.get("tipo", "")),
			"meta": int(def.get("meta", 1)),
			"progresso": int(st.get("progresso", 0)),
			"concluida": bool(st.get("concluida", false)),
			"resgatada": bool(st.get("resgatada", false)),
			"desbloqueada": bool(st.get("desbloqueada", false)),
			"premio": def.get("premio", {}),
			"grupo": "cronica",
		})
	return out


func listar_marcos() -> Array:
	var out: Array = []
	for tr in data.get("marcos", {}).get("trilhas", []):
		var id := str(tr.get("id", ""))
		var st: Dictionary = marcos.get(id, {"progresso": 0, "resgatados": []})
		out.append({
			"id": id,
			"nome": str(tr.get("nome", id)),
			"progresso": int(st.get("progresso", 0)),
			"metas": tr.get("metas", []),
			"resgatados": st.get("resgatados", []),
			"grupo": "marco",
		})
	return out


func meta_escudo(esc_id: String, nivel: int) -> int:
	var base := 1
	for def in data.get("escudos", {}).get("lista", []):
		if str(def.get("id", "")) == esc_id:
			base = int(def.get("base", 1))
			break
	var n := maxi(1, nivel)
	return int(base * n * (n + 1) / 2)


func premio_escudo(nivel: int) -> Dictionary:
	var n := maxi(1, nivel)
	var cfg: Dictionary = data.get("escudos", {})
	return {
		"ouro": int(cfg.get("ouro_por_nivel", 150)) * n,
		"cristais": int(cfg.get("cristais_por_nivel", 5)) * n,
	}


func premio_marco(indice: int) -> Dictionary:
	return {"pb": 10 * (indice + 1)}


# ---------------------------------------------------------------- eventos

## Atualiza todas as missões ativas cujo tipo casa com o evento.
## contexto.fase / contexto.valor alimentam missões de alcance (fase, nível).
func registrar_evento(tipo: String, qtd: int = 1, contexto: Dictionary = {}) -> Dictionary:
	_checar_reset()
	_atualizar_desbloqueio_cronicas()
	var canon := _canon_evento(tipo)
	if canon == "":
		return {"ok": false, "motivo": "evento"}
	if qtd == 0 and not contexto.has("fase") and not contexto.has("valor"):
		return {"ok": false, "motivo": "evento"}
	var mudou: Array = []
	mudou.append_array(_avancar_lista(data.get("diarias", []), diarias, canon, qtd, contexto))
	mudou.append_array(_avancar_lista(data.get("extras", []), extras, canon, qtd, contexto))
	mudou.append_array(_avancar_lista(_defs_semanais_ativas(), semanais, canon, qtd, contexto))
	mudou.append_array(_avancar_escudos(canon, qtd, contexto))
	mudou.append_array(_avancar_cronicas(canon, qtd, contexto))
	mudou.append_array(_avancar_marcos(canon, qtd, contexto))
	if canon == "nivel":
		_atualizar_desbloqueio_cronicas()
	if not mudou.is_empty():
		_persistir_se_preciso()
	return {"ok": true, "tipo": canon, "atualizadas": mudou}


func _avancar_lista(defs: Array, estado: Dictionary, tipo: String, qtd: int, contexto: Dictionary) -> Array:
	var mudou: Array = []
	for def in defs:
		if str(def.get("tipo", "")) != tipo:
			continue
		var id := str(def.get("id", ""))
		var st: Dictionary = estado.get(id, _missao_nova())
		if bool(st.get("resgatada", false)) and str(def.get("grupo", "")) != "":
			pass
		if bool(st.get("concluida", false)):
			continue
		var meta := int(def.get("meta", 1))
		var antes := int(st.get("progresso", 0))
		var agora := antes
		if str(def.get("modo", "")) == "alcance":
			var alcance := int(contexto.get("fase", contexto.get("valor", qtd)))
			agora = maxi(antes, alcance)
		else:
			agora = antes + maxi(0, qtd)
		agora = mini(agora, meta)
		st["progresso"] = agora
		if agora >= meta:
			st["concluida"] = true
		estado[id] = st
		if agora != antes:
			missao_progresso.emit(id, agora, meta)
			mudou.append(id)
		if bool(st.get("concluida", false)) and antes < meta:
			missao_concluida.emit(id)
	return mudou


func _avancar_escudos(tipo: String, qtd: int, contexto: Dictionary) -> Array:
	var mudou: Array = []
	for def in data.get("escudos", {}).get("lista", []):
		if str(def.get("tipo", "")) != tipo:
			continue
		var id := str(def.get("id", ""))
		var st: Dictionary = escudos.get(id, _escudo_novo())
		var nv := int(st.get("nivel", 1))
		var meta := meta_escudo(id, nv)
		var antes := int(st.get("progresso", 0))
		if antes >= meta:
			continue
		var agora := mini(meta, antes + maxi(0, qtd))
		st["progresso"] = agora
		escudos[id] = st
		var sid := "esc_%s_%d" % [id, nv]
		if agora != antes:
			missao_progresso.emit(sid, agora, meta)
			mudou.append(sid)
		if agora >= meta and antes < meta:
			missao_concluida.emit(sid)
	return mudou


func _avancar_cronicas(tipo: String, qtd: int, contexto: Dictionary) -> Array:
	var mudou: Array = []
	for def in data.get("cronicas", []):
		if str(def.get("tipo", "")) != tipo:
			continue
		var id := str(def.get("id", ""))
		var st: Dictionary = cronicas.get(id, _cronica_nova(false))
		if not bool(st.get("desbloqueada", false)) or bool(st.get("concluida", false)):
			continue
		var meta := int(def.get("meta", 1))
		var antes := int(st.get("progresso", 0))
		var agora := mini(meta, antes + maxi(0, qtd))
		st["progresso"] = agora
		if agora >= meta:
			st["concluida"] = true
		cronicas[id] = st
		if agora != antes:
			missao_progresso.emit(id, agora, meta)
			mudou.append(id)
		if bool(st.get("concluida", false)) and antes < meta:
			missao_concluida.emit(id)
	return mudou


func _avancar_marcos(tipo: String, qtd: int, contexto: Dictionary) -> Array:
	var mudou: Array = []
	for tr in data.get("marcos", {}).get("trilhas", []):
		if str(tr.get("tipo", "")) != tipo:
			continue
		var id := str(tr.get("id", ""))
		var st: Dictionary = marcos.get(id, {"progresso": 0, "resgatados": []})
		var antes := int(st.get("progresso", 0))
		var agora := antes
		if tipo == "nivel":
			agora = maxi(antes, int(contexto.get("valor", qtd)))
		else:
			agora = antes + maxi(0, qtd)
		st["progresso"] = agora
		marcos[id] = st
		if agora != antes:
			missao_progresso.emit("marco_" + id, agora, agora)
			mudou.append("marco_" + id)
			var metas: Array = tr.get("metas", [])
			for i in metas.size():
				if antes < int(metas[i]) and agora >= int(metas[i]):
					missao_concluida.emit("marco_%s_%d" % [id, i])
	return mudou


# ---------------------------------------------------------------- resgate

func resgatar(id: String) -> Dictionary:
	_checar_reset()
	if id == "bau_semanal":
		return _resgatar_bau()
	if id.begins_with("esc_"):
		return _resgatar_escudo(id)
	if id.begins_with("marco_"):
		return _resgatar_marco(id)
	if id.begins_with("cronica_"):
		return _resgatar_cronica(id)
	if semanais.has(id) or _def_por_id(data.get("semanais", {}).get("pool", []), id).size() > 0:
		if not semanais_ativas.has(id):
			return {"ok": false, "motivo": "fora_da_semana"}
		var sem := _resgatar_simples(id, semanais, data.get("semanais", {}).get("pool", []))
		if bool(sem.get("ok", false)):
			pontos_atividade += int(data.get("semanais", {}).get("pontos_por_semanal", 2))
			_persistir_se_preciso()
		return sem
	if diarias.has(id) or _def_por_id(data.get("diarias", []), id).size() > 0:
		var dia_res := _resgatar_simples(id, diarias, data.get("diarias", []))
		if bool(dia_res.get("ok", false)):
			pontos_atividade += int(data.get("semanais", {}).get("pontos_por_diaria", 1))
			_persistir_se_preciso()
		return dia_res
	if extras.has(id) or _def_por_id(data.get("extras", []), id).size() > 0:
		return _resgatar_simples(id, extras, data.get("extras", []))
	falha.emit(id, "inexistente")
	return {"ok": false, "motivo": "inexistente"}


func _resgatar_simples(id: String, estado: Dictionary, defs: Array) -> Dictionary:
	var def := _def_por_id(defs, id)
	if def.is_empty():
		return {"ok": false, "motivo": "inexistente"}
	var st: Dictionary = estado.get(id, _missao_nova())
	if not bool(st.get("concluida", false)):
		falha.emit(id, "incompleta")
		return {"ok": false, "motivo": "incompleta"}
	if bool(st.get("resgatada", false)):
		falha.emit(id, "ja_resgatada")
		return {"ok": false, "motivo": "ja_resgatada"}
	var premio: Dictionary = def.get("premio", {})
	var entrega := _entregar(premio)
	if not bool(entrega.get("ok", false)):
		falha.emit(id, str(entrega.get("motivo", "entrega")))
		return entrega
	st["resgatada"] = true
	estado[id] = st
	recompensa_resgatada.emit(id, premio)
	_persistir_se_preciso()
	return {"ok": true, "id": id, "premio": premio}


func _resgatar_cronica(id: String) -> Dictionary:
	_atualizar_desbloqueio_cronicas()
	var def := _def_por_id(data.get("cronicas", []), id)
	if def.is_empty():
		return {"ok": false, "motivo": "inexistente"}
	var st: Dictionary = cronicas.get(id, _cronica_nova(false))
	if not bool(st.get("desbloqueada", false)):
		falha.emit(id, "bloqueada")
		return {"ok": false, "motivo": "bloqueada"}
	if not bool(st.get("concluida", false)):
		return {"ok": false, "motivo": "incompleta"}
	if bool(st.get("resgatada", false)):
		return {"ok": false, "motivo": "ja_resgatada"}
	var premio: Dictionary = def.get("premio", {})
	var entrega := _entregar(premio)
	if not bool(entrega.get("ok", false)):
		return entrega
	st["resgatada"] = true
	cronicas[id] = st
	recompensa_resgatada.emit(id, premio)
	_atualizar_desbloqueio_cronicas()
	_persistir_se_preciso()
	return {"ok": true, "id": id, "premio": premio}


func _resgatar_escudo(id: String) -> Dictionary:
	# id: esc_kills ou esc_kills_1
	var partes := id.split("_")
	if partes.size() < 2:
		return {"ok": false, "motivo": "inexistente"}
	var esc_id := partes[1]
	var st: Dictionary = escudos.get(esc_id, _escudo_novo())
	var nv := int(st.get("nivel", 1))
	var meta := meta_escudo(esc_id, nv)
	var resgatados: Array = st.get("resgatados", [])
	if resgatados.has(nv) or resgatados.has(float(nv)):
		return {"ok": false, "motivo": "ja_resgatada"}
	if int(st.get("progresso", 0)) < meta:
		return {"ok": false, "motivo": "incompleta"}
	var premio := premio_escudo(nv)
	var entrega := _entregar(premio)
	if not bool(entrega.get("ok", false)):
		return entrega
	resgatados.append(nv)
	st["resgatados"] = resgatados
	st["nivel"] = nv + 1
	st["progresso"] = 0
	escudos[esc_id] = st
	recompensa_resgatada.emit(id, premio)
	_persistir_se_preciso()
	return {"ok": true, "id": id, "premio": premio, "proximo_nivel": nv + 1}


func _resgatar_marco(id: String) -> Dictionary:
	# marco_vitorias_0
	var partes := id.split("_")
	if partes.size() < 3:
		return {"ok": false, "motivo": "inexistente"}
	var trilha := partes[1]
	var indice := int(partes[2])
	var def := {}
	for tr in data.get("marcos", {}).get("trilhas", []):
		if str(tr.get("id", "")) == trilha:
			def = tr
			break
	if def.is_empty():
		return {"ok": false, "motivo": "inexistente"}
	var metas: Array = def.get("metas", [])
	if indice < 0 or indice >= metas.size():
		return {"ok": false, "motivo": "inexistente"}
	var st: Dictionary = marcos.get(trilha, {"progresso": 0, "resgatados": []})
	if int(st.get("progresso", 0)) < int(metas[indice]):
		return {"ok": false, "motivo": "incompleta"}
	var resgatados: Array = st.get("resgatados", [])
	if resgatados.has(indice) or resgatados.has(float(indice)):
		return {"ok": false, "motivo": "ja_resgatada"}
	var premio := premio_marco(indice)
	var entrega := _entregar(premio)
	if not bool(entrega.get("ok", false)):
		return entrega
	resgatados.append(indice)
	st["resgatados"] = resgatados
	marcos[trilha] = st
	recompensa_resgatada.emit(id, premio)
	_persistir_se_preciso()
	return {"ok": true, "id": id, "premio": premio}


func _entregar(premio: Dictionary) -> Dictionary:
	var moedas := {}
	for k in ["ouro", "cristais", "jade", "pb", "frag", "essencia", "pontos_espirituais"]:
		if int(premio.get(k, 0)) > 0:
			moedas[k] = int(premio[k])
	var eco := _eco()
	if not moedas.is_empty():
		if eco != null and eco.has_method("add_many"):
			var res: Dictionary = eco.add_many(moedas, "missao")
			if not bool(res.get("ok", false)):
				return {"ok": false, "motivo": "economia", "detalhe": res}
		else:
			var save := _save()
			if save == null:
				return {"ok": false, "motivo": "sem_economia"}
			for moeda in moedas:
				save.save_data[moeda] = int(save.save_data.get(moeda, 0)) + int(moedas[moeda])
	var mats := {"pedra": 1, "perola": 1, "selo": 1, "broca": 1}
	for mat_id in mats:
		var qtd := int(premio.get(mat_id, 0))
		if qtd > 0 and not _dar_material(mat_id, qtd):
			return {"ok": false, "motivo": "material", "id": mat_id}
	var gemas := {"gema_dragao": "dragao", "gema_fenix": "fenix", "gema_tartaruga": "tartaruga", "gema_furia": "furia"}
	for gk in gemas:
		var gq := int(premio.get(gk, 0))
		if gq > 0 and not _dar_gema(str(gemas[gk]), gq):
			return {"ok": false, "motivo": "gema", "id": gk}
	return {"ok": true}


func _dar_material(mat_id: String, qtd: int) -> bool:
	var forge := _forge()
	if mat_id == "pedra" and forge != null and forge.has_method("add_stones"):
		forge.add_stones(1, qtd)
		return true
	var save := _save()
	if save == null:
		return false
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	var mat: Dictionary = save.save_data["mat"]
	if mat_id == "pedra":
		mat["pedra"] = int(mat.get("pedra", 0)) + qtd
		mat["pedra_1"] = int(mat.get("pedra_1", 0)) + qtd
	else:
		mat[mat_id] = int(mat.get(mat_id, 0)) + qtd
	if save.has_method("store"):
		save.store()
	return true


func _dar_gema(gem_id: String, qtd: int) -> bool:
	var forge := _forge()
	if forge != null and forge.has_method("add_gems"):
		forge.add_gems(gem_id, qtd)
		return true
	var save := _save()
	if save == null:
		return false
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	var gem: Dictionary = save.save_data["gem"]
	gem[gem_id] = int(gem.get(gem_id, 0)) + qtd
	if save.has_method("store"):
		save.store()
	return true


# ---------------------------------------------------------------- reset

func chave_dia(unix: int = -1) -> String:
	var t := now_unix() if unix < 0 else unix
	var hora := int(data.get("reset", {}).get("hora", 0))
	var ajustado := t - hora * 3600
	var dt := Time.get_datetime_dict_from_unix_time(ajustado)
	return "%04d-%02d-%02d" % [int(dt.year), int(dt.month), int(dt.day)]


func chave_semana(unix: int = -1) -> String:
	var t := now_unix() if unix < 0 else unix
	var hora := int(data.get("reset", {}).get("hora", 0))
	var ajustado := t - hora * 3600
	var dt := Time.get_datetime_dict_from_unix_time(ajustado)
	var wd := int(dt.weekday) # 0 domingo ... 6 sábado
	var iso := 7 if wd == 0 else wd
	var segunda := ajustado - (iso - 1) * 86400
	var sd := Time.get_datetime_dict_from_unix_time(segunda)
	return "%04d-%02d-%02d" % [int(sd.year), int(sd.month), int(sd.day)]


func _checar_reset() -> void:
	if not _loaded:
		return
	var hoje := chave_dia()
	var semana_atual := chave_semana()
	var mudou := false
	if dia == "":
		dia = hoje
	elif dia != hoje:
		dia = hoje
		for def in data.get("diarias", []):
			diarias[str(def.get("id", ""))] = _missao_nova()
		missoes_resetadas.emit("diario")
		mudou = true
	if semana == "":
		semana = semana_atual
		_sortear_semanais()
	elif semana != semana_atual:
		semana = semana_atual
		pontos_atividade = 0
		bau_semanal_resgatado = false
		_sortear_semanais()
		missoes_resetadas.emit("semanal")
		mudou = true
	if mudou:
		_persistir_se_preciso()


func _sortear_semanais() -> void:
	var pool: Array = data.get("semanais", {}).get("pool", [])
	var ids: Array = []
	for def in pool:
		ids.append(str(def.get("id", "")))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(semana)
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	var n := mini(int(data.get("semanais", {}).get("quantidade", 3)), ids.size())
	semanais_ativas = ids.slice(0, n)
	semanais.clear()
	for id in semanais_ativas:
		semanais[str(id)] = _missao_nova()


func _defs_semanais_ativas() -> Array:
	var defs: Array = []
	for id in semanais_ativas:
		var def := _def_por_id(data.get("semanais", {}).get("pool", []), str(id))
		if not def.is_empty():
			defs.append(def)
	return defs


func _resgatar_bau() -> Dictionary:
	_checar_reset()
	var cfg: Dictionary = data.get("semanais", {}).get("bau", {})
	var meta := int(cfg.get("pontos", 8))
	if bau_semanal_resgatado:
		return {"ok": false, "motivo": "ja_resgatada"}
	if pontos_atividade < meta:
		return {"ok": false, "motivo": "incompleta", "pontos": pontos_atividade, "meta": meta}
	var premio: Dictionary = cfg.get("premio", {})
	var entrega := _entregar(premio)
	if not bool(entrega.get("ok", false)):
		return entrega
	bau_semanal_resgatado = true
	recompensa_resgatada.emit("bau_semanal", premio)
	_persistir_se_preciso()
	return {"ok": true, "id": "bau_semanal", "premio": premio}


# ---------------------------------------------------------------- crônicas

func _atualizar_desbloqueio_cronicas() -> void:
	var anterior_ok := true
	var nv := nivel_conta()
	for def in data.get("cronicas", []):
		var id := str(def.get("id", ""))
		var st: Dictionary = cronicas.get(id, _cronica_nova(false))
		var pode := anterior_ok and nv >= int(def.get("nivel", 1))
		if pode and not bool(st.get("desbloqueada", false)):
			st["desbloqueada"] = true
			historia_desbloqueada.emit(id)
		elif not pode and not bool(st.get("resgatada", false)):
			st["desbloqueada"] = false
		cronicas[id] = st
		anterior_ok = bool(st.get("resgatada", false))


# ---------------------------------------------------------------- adaptadores

func ligar_adaptadores() -> void:
	if _adaptadores:
		return
	_adaptadores = true
	var flow := _no("GameFlow")
	if flow != null:
		if flow.has_signal("enemy_killed") and not flow.enemy_killed.is_connected(_on_enemy_killed):
			flow.enemy_killed.connect(_on_enemy_killed)
		if flow.has_signal("combat_finished") and not flow.combat_finished.is_connected(_on_combat_finished):
			flow.combat_finished.connect(_on_combat_finished)
	var forge := _forge()
	if forge != null:
		if forge.has_signal("item_refined") and not forge.item_refined.is_connected(_on_refined):
			forge.item_refined.connect(_on_refined)
		if forge.has_signal("forged") and not forge.forged.is_connected(_on_forged):
			forge.forged.connect(_on_forged)
	var cons := _no("Consumables")
	if cons != null and cons.has_signal("potion_used") and not cons.potion_used.is_connected(_on_potion):
		cons.potion_used.connect(_on_potion)
	var modos := _no("ModeManager")
	if modos == null:
		modos = _no("ModeSys")
	if modos != null and modos.has_signal("fase_concluida") and not modos.fase_concluida.is_connected(_on_fase_modo):
		modos.fase_concluida.connect(_on_fase_modo)
	var hab := _no("HabilidadesSys")
	if hab == null:
		var arvore := Engine.get_main_loop() as SceneTree
		if arvore != null:
			var grupo := arvore.get_nodes_in_group("habilidades_sys")
			if not grupo.is_empty():
				hab = grupo[0]
	if hab != null and hab.has_signal("skill_upada") and not hab.skill_upada.is_connected(_on_skill_upada):
		hab.skill_upada.connect(_on_skill_upada)


func _on_enemy_killed(_total: int) -> void:
	registrar_evento("kills", 1)


func _on_combat_finished(result: String, stats: Dictionary) -> void:
	if result != "vitoria":
		return
	registrar_evento("vitoria", 1)
	var chefes := int(stats.get("chefes", 0))
	if chefes > 0:
		registrar_evento("boss", chefes)
	var fase := int(stats.get("fase", 0))
	if fase > 0:
		registrar_evento("fase", fase, {"fase": fase})
	if bool(stats.get("arena", false)) or str(stats.get("modo", "")) == "arena":
		registrar_evento("arena", 1)


func _on_refined(_item: Dictionary, _plus: int) -> void:
	registrar_evento("forja", 1)


func _on_forged(_item: Dictionary, success: bool) -> void:
	if success:
		registrar_evento("forja", 1)


func _on_potion(_kind: String, _amount: float) -> void:
	registrar_evento("consumivel", 1)


func _on_fase_modo(_modo: String, fase: int, _estrelas: int, _rec: Dictionary) -> void:
	registrar_evento("fase", fase, {"fase": fase})
	if _modo == "arena":
		registrar_evento("arena", 1)


func _on_skill_upada(_classe: String, _slot: String, _nivel: int) -> void:
	registrar_evento("skill", 1)


# ---------------------------------------------------------------- save

func serialize() -> Dictionary:
	return {
		"dia": dia,
		"semana": semana,
		"diarias": diarias.duplicate(true),
		"extras": extras.duplicate(true),
		"escudos": escudos.duplicate(true),
		"cronicas": cronicas.duplicate(true),
		"marcos": marcos.duplicate(true),
		"semanais": semanais.duplicate(true),
		"semanais_ativas": semanais_ativas.duplicate(),
		"pontos_atividade": pontos_atividade,
		"bau_semanal_resgatado": bau_semanal_resgatado,
	}


func reset_estado() -> void:
	dia = ""
	semana = ""
	diarias.clear()
	extras.clear()
	escudos.clear()
	cronicas.clear()
	marcos.clear()
	semanais.clear()
	semanais_ativas.clear()
	pontos_atividade = 0
	bau_semanal_resgatado = false
	_garantir_estado()
	_checar_reset()
	_atualizar_desbloqueio_cronicas()


func deserialize(bloco: Variant) -> void:
	if not (bloco is Dictionary):
		reset_estado()
		return
	var dados: Dictionary = bloco
	dia = str(dados.get("dia", ""))
	if dados.get("diarias", {}) is Dictionary:
		diarias = (dados.get("diarias", {}) as Dictionary).duplicate(true)
	if dados.get("extras", {}) is Dictionary:
		extras = (dados.get("extras", {}) as Dictionary).duplicate(true)
	if dados.get("escudos", {}) is Dictionary:
		escudos = (dados.get("escudos", {}) as Dictionary).duplicate(true)
	if dados.get("cronicas", {}) is Dictionary:
		cronicas = (dados.get("cronicas", {}) as Dictionary).duplicate(true)
	if dados.get("marcos", {}) is Dictionary:
		marcos = (dados.get("marcos", {}) as Dictionary).duplicate(true)
	semana = str(dados.get("semana", ""))
	if dados.get("semanais", {}) is Dictionary:
		semanais = (dados.get("semanais", {}) as Dictionary).duplicate(true)
	if dados.get("semanais_ativas", []) is Array:
		semanais_ativas = (dados.get("semanais_ativas", []) as Array).duplicate()
	pontos_atividade = int(dados.get("pontos_atividade", 0))
	bau_semanal_resgatado = bool(dados.get("bau_semanal_resgatado", false))
	_garantir_estado()
	_checar_reset()
	_atualizar_desbloqueio_cronicas()


func persistir() -> void:
	var save := _save()
	if save == null:
		return
	save.save_data[SAVE_KEY] = serialize()
	if save.has_method("store"):
		save.store()


func carregar() -> void:
	_garantir_estado()
	var save := _save()
	if save == null:
		_checar_reset()
		_atualizar_desbloqueio_cronicas()
		return
	var bloco: Variant = save.save_data.get(SAVE_KEY, {})
	if bloco is Dictionary and not (bloco as Dictionary).is_empty():
		deserialize(bloco)
	else:
		_checar_reset()
		_atualizar_desbloqueio_cronicas()


# ---------------------------------------------------------------- internos

func _garantir_estado() -> void:
	for def in data.get("diarias", []):
		var id := str(def.get("id", ""))
		if not diarias.has(id):
			diarias[id] = _missao_nova()
	for def in data.get("extras", []):
		var id := str(def.get("id", ""))
		if not extras.has(id):
			extras[id] = _missao_nova()
	for def in data.get("escudos", {}).get("lista", []):
		var id := str(def.get("id", ""))
		if not escudos.has(id):
			escudos[id] = _escudo_novo()
	var primeira := true
	for def in data.get("cronicas", []):
		var id := str(def.get("id", ""))
		if not cronicas.has(id):
			cronicas[id] = _cronica_nova(primeira)
		primeira = false
	for tr in data.get("marcos", {}).get("trilhas", []):
		var id := str(tr.get("id", ""))
		if not marcos.has(id):
			marcos[id] = {"progresso": 0, "resgatados": []}
	for id in semanais_ativas:
		var sid := str(id)
		if not semanais.has(sid):
			semanais[sid] = _missao_nova()


func _missao_nova() -> Dictionary:
	return {"progresso": 0, "concluida": false, "resgatada": false}


func _escudo_novo() -> Dictionary:
	return {"nivel": 1, "progresso": 0, "resgatados": []}


func _cronica_nova(desbloqueada: bool) -> Dictionary:
	return {"progresso": 0, "concluida": false, "resgatada": false, "desbloqueada": desbloqueada}


func _listar_defs(defs: Array, estado: Dictionary, grupo: String) -> Array:
	var out: Array = []
	for def in defs:
		var id := str(def.get("id", ""))
		var st: Dictionary = estado.get(id, _missao_nova())
		out.append({
			"id": id,
			"texto": str(def.get("texto", "")),
			"tipo": str(def.get("tipo", "")),
			"meta": int(def.get("meta", 1)),
			"progresso": int(st.get("progresso", 0)),
			"concluida": bool(st.get("concluida", false)),
			"resgatada": bool(st.get("resgatada", false)),
			"premio": def.get("premio", {}),
			"grupo": grupo,
		})
	return out


func _def_por_id(defs: Array, id: String) -> Dictionary:
	for def in defs:
		if str(def.get("id", "")) == id:
			return def
	return {}


func _canon_evento(tipo: String) -> String:
	var t := tipo.strip_edges().to_lower()
	var aliases: Dictionary = data.get("aliases_evento", {})
	if aliases.has(t):
		return str(aliases[t])
	return t


func _persistir_se_preciso() -> void:
	if _auto_persist:
		persistir()


func _save() -> Node:
	if _save_override != null:
		return _save_override
	return _no("SaveManager")


func _eco() -> Node:
	if _eco_override != null:
		return _eco_override
	return _no("EconomyManager")


func _forge() -> Node:
	if _forge_override != null:
		return _forge_override
	return _no("ForgeSys")


func _no(nome: String) -> Node:
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null:
		return null
	return arvore.root.get_node_or_null(nome)
