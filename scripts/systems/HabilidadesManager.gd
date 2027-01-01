extends Node
class_name HabilidadesManager
# Habilidades v99 — 4 slots por classe (Ofensiva, Defensiva, Mobilidade, Passiva),
# níveis 0–3, pontos = nível da conta + 2 − soma de todos os níveis de skill.
# Lê data/habilidades.json. Não é autoload: project.godot fica fora desta área.
#
# Registro (sem alterar project.godot):
#   var hab = HabilidadesManager.instancia()          # singleton em memória
#   HabilidadesManager.garantir(host)                # cria o nó na árvore
#   Opcional depois: HabilidadesSys="*res://scripts/systems/HabilidadesManager.gd"
#
# Persistência: chave extra save_data["habilidades"] (SaveManager.store grava o
# dicionário inteiro; a sanitização atual preserva chaves extras). Também espelha
# skills_desbloqueadas[classe] com os índices 0..2 quando o slot ativo sobe de 0,
# para o SkillSystem legado continuar vendo o desbloqueio.
#
# SkillSystem (scripts/skills/) não é alterado. Adaptadores has_node/has_method
# leem mana e classe. CombatSys/ManaSys/EquipSys são opcionais.
#
# Monk existe no mapa e foi omitido por decisão do dono (5 classes).

signal skill_upada(classe: String, slot: String, nivel: int)
signal skill_usada(skill_id: String, efeito: Dictionary)
signal cd_iniciado(skill_id: String, duracao: float)
signal cd_terminado(skill_id: String)
signal sem_energia(skill_id: String, custo: float, atual: float)
signal sem_pontos(slot: String, disponiveis: int)
signal skill_resetada(classe: String, slot: String)
signal metamorfose_ativada(forma: Dictionary)
signal metamorfose_terminada
signal furia_changed(atual: float, maximo: float)

const DATA_PATH := "res://data/habilidades.json"
const SAVE_KEY := "habilidades"
const GROUP := "habilidades_sys"
const CLASSES: Array[String] = ["warrior", "trojan", "archer", "taoist", "ninja"]
const SLOTS: Array[String] = ["ofensiva", "defensiva", "mobilidade", "passiva"]
const SLOT_INDEX := {"ofensiva": 0, "defensiva": 1, "mobilidade": 2, "passiva": 3}

static var _instancia: HabilidadesManager = null

var data: Dictionary = {}
var classe: String = "warrior"
var niveis: Dictionary = {}          # classe -> {slot: nivel}
var cooldowns: Dictionary = {}      # skill_id -> restante
var energia: float = 110.0
var energia_max: float = 110.0
var furia: float = 0.0
var furia_max: float = 100.0
var meta_restante: float = 0.0
var meta_forma: Dictionary = {}
var reducao_restante: float = 0.0
var reducao_valor: float = 0.0
var invuln_restante: float = 0.0
var _loaded: bool = false
var _nivel_override: int = -1
var _save_override: Node = null
var _auto_persist: bool = true
var _usar_pool_externo: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	_instancia = self
	load_data()
	carregar()
	_aplicar_pool_da_classe()


static func obter() -> HabilidadesManager:
	return instancia()


static func instancia() -> HabilidadesManager:
	if _instancia != null and is_instance_valid(_instancia):
		if not _instancia._loaded:
			_instancia.load_data()
		return _instancia
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null:
		var existente := arvore.root.get_node_or_null("HabilidadesSys")
		if existente is HabilidadesManager:
			_instancia = existente
			return _instancia
		var grupo := arvore.get_nodes_in_group(GROUP)
		if not grupo.is_empty() and grupo[0] is HabilidadesManager:
			_instancia = grupo[0]
			return _instancia
	var no := HabilidadesManager.new()
	no.name = "HabilidadesSys"
	_instancia = no
	no.load_data()
	no.carregar()
	if arvore != null and arvore.root != null:
		if arvore.root.is_inside_tree():
			arvore.root.add_child(no)
		else:
			arvore.root.add_child.call_deferred(no)
	return no


static func garantir(host: Node) -> HabilidadesManager:
	var atual := instancia()
	if host != null and atual.get_parent() == null and host.is_inside_tree():
		host.add_child(atual)
	return atual


static func atual() -> HabilidadesManager:
	return _instancia if _instancia != null and is_instance_valid(_instancia) else null


func configurar(save: Node = null, persistir_auto: bool = true) -> void:
	_save_override = save
	_auto_persist = persistir_auto


func set_auto_persist(ligado: bool) -> void:
	_auto_persist = ligado


func set_usar_pool_externo(ligado: bool) -> void:
	_usar_pool_externo = ligado


func set_nivel_conta(nivel: int) -> void:
	_nivel_override = nivel


func clear_nivel_override() -> void:
	_nivel_override = -1


func load_data() -> void:
	data = _read_json(DATA_PATH)
	_loaded = true
	_garantir_niveis()
	var meta: Dictionary = data.get("metamorfose", {})
	furia_max = float(meta.get("furia_max", 100))


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("HabilidadesManager: arquivo ausente " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("HabilidadesManager: JSON inválido " + path)
		return {}
	return json.data


# ---------------------------------------------------------------- nível / pontos

## Fórmula da seção 1.4: nível = 1 + floor(sqrt(xp / 40)).
func nivel_de_xp(xp: int) -> int:
	var div := float(data.get("nivel_conta", {}).get("xp_divisor", 40))
	if div <= 0.0:
		div = 40.0
	return 1 + int(floor(sqrt(maxf(0.0, float(xp)) / div)))


func nivel_conta() -> int:
	if _nivel_override >= 1:
		return _nivel_override
	var prog := _no("/root/Progression")
	if prog != null and "level" in prog:
		return maxi(1, int(prog.level))
	var save := _save()
	if save != null:
		return maxi(1, int(save.save_data.get("nivel", save.save_data.get("level", 1))))
	return 1


## Soma os níveis. Sem classe, soma todos os níveis de todas as classes (seção 1.2).
func pontos_gastos(hero_class: String = "") -> int:
	var soma := 0
	var alvos: Array = CLASSES if hero_class.strip_edges() == "" else [_classe(hero_class)]
	for c in alvos:
		var row: Dictionary = niveis.get(c, {})
		for slot in SLOTS:
			soma += int(row.get(slot, 0))
	return soma


## Skill points = nível_da_conta + 2 − soma de todos os níveis de skill.
func pontos_disponiveis(_hero_class: String = "") -> int:
	var bonus := int(data.get("pontos", {}).get("bonus_inicial", 2))
	return nivel_conta() + bonus - pontos_gastos()


# ---------------------------------------------------------------- catálogo

func classes() -> Array[String]:
	return CLASSES.duplicate()


func slots() -> Array[String]:
	return SLOTS.duplicate()


func set_classe(hero_class: String) -> void:
	var c := _canon_classe(hero_class)
	if c == "":
		return
	classe = c
	_aplicar_pool_da_classe()
	_sync_energia_externa()


func get_classe() -> String:
	return classe


func get_skills(hero_class: String = "") -> Array:
	var c := _classe(hero_class)
	var out: Array = []
	for slot in SLOTS:
		out.append(get_skill(c, slot))
	return out


func get_skill(hero_class: String, slot: String) -> Dictionary:
	var c := _canon_classe(hero_class)
	var s := slot.to_lower()
	if c == "" or not SLOTS.has(s):
		return {}
	var pack: Dictionary = data.get("classes", {}).get(c, {})
	var skills: Dictionary = pack.get("skills", {})
	var base: Dictionary = skills.get(s, {})
	if base.is_empty():
		return {}
	var tipo: Dictionary = data.get("tipos", {}).get(s, {})
	var nivel := get_nivel(s, c)
	var efeito := _efeito_no_nivel(c, s, maxi(nivel, 1))
	var row := base.duplicate(true)
	row["classe"] = c
	row["slot"] = s
	row["slot_nome"] = str(data.get("slot_nomes", {}).get(s, s))
	row["tipo"] = str(tipo.get("tipo", s))
	row["indice"] = int(tipo.get("indice", SLOT_INDEX.get(s, 0)))
	row["nivel"] = nivel
	row["nivel_max"] = int(data.get("nivel_max", 3))
	row["energia"] = float(tipo.get("energia", 0))
	row["mana"] = row["energia"]
	row["cd"] = float(tipo.get("cd", 0))
	row["efeito"] = efeito
	row["efeitos_por_nivel"] = {
		"1": _efeito_no_nivel(c, s, 1),
		"2": _efeito_no_nivel(c, s, 2),
		"3": _efeito_no_nivel(c, s, 3),
	}
	row["origem"] = str(base.get("origem", "v99 secao 1.2"))
	row["origem_tipo"] = str(tipo.get("origem", "v99 secao 1.2"))
	return row


func get_skill_por_id(skill_id: String) -> Dictionary:
	for c in CLASSES:
		for slot in SLOTS:
			var sk := get_skill(c, slot)
			if str(sk.get("id", "")) == skill_id:
				return sk
	return {}


func get_nivel(slot: String, hero_class: String = "") -> int:
	var c := _classe(hero_class)
	var row: Dictionary = niveis.get(c, {})
	return clampi(int(row.get(slot.to_lower(), 0)), 0, int(data.get("nivel_max", 3)))


func get_niveis(hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	var row: Dictionary = niveis.get(c, {})
	var out := {}
	for slot in SLOTS:
		out[slot] = int(row.get(slot, 0))
	return out


func get_efeito(slot: String, nivel: int = -1, hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	var n := nivel if nivel >= 1 else get_nivel(slot, c)
	if n < 1:
		return {}
	return _efeito_no_nivel(c, slot.to_lower(), n)


# ---------------------------------------------------------------- upar / reset

func pode_upar(slot: String, hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	var s := slot.to_lower()
	if not SLOTS.has(s):
		return {"ok": false, "motivo": "slot"}
	var atual_nv := get_nivel(s, c)
	var max_nv := int(data.get("nivel_max", 3))
	if atual_nv >= max_nv:
		return {"ok": false, "motivo": "max", "nivel": atual_nv}
	var pts := pontos_disponiveis()
	if pts < 1:
		return {"ok": false, "motivo": "pontos", "disponiveis": pts}
	return {"ok": true, "nivel": atual_nv, "disponiveis": pts}


func upar(slot: String, hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	var s := slot.to_lower()
	var check := pode_upar(s, c)
	if not bool(check.get("ok", false)):
		if str(check.get("motivo", "")) == "pontos":
			sem_pontos.emit(s, int(check.get("disponiveis", 0)))
		return check
	if not niveis.has(c):
		niveis[c] = _niveis_zerados()
	var novo := get_nivel(s, c) + 1
	niveis[c][s] = novo
	_espelhar_desbloqueio(c, s, novo)
	skill_upada.emit(c, s, novo)
	_persistir_se_preciso()
	return {"ok": true, "classe": c, "slot": s, "nivel": novo, "disponiveis": pontos_disponiveis(c)}


func resetar(slot: String = "", hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	if not niveis.has(c):
		niveis[c] = _niveis_zerados()
	if slot.strip_edges() == "":
		niveis[c] = _niveis_zerados()
		skill_resetada.emit(c, "")
	else:
		var s := slot.to_lower()
		if not SLOTS.has(s):
			return {"ok": false, "motivo": "slot"}
		niveis[c][s] = 0
		skill_resetada.emit(c, s)
	_persistir_se_preciso()
	return {"ok": true, "classe": c, "niveis": get_niveis(c), "disponiveis": pontos_disponiveis(c)}


# ---------------------------------------------------------------- uso / CD

func set_energia(atual: float, maximo: float = -1.0) -> void:
	if maximo > 0.0:
		energia_max = maximo
	energia = clampf(atual, 0.0, energia_max)


func get_energia() -> float:
	_sync_energia_externa()
	return energia


func get_cd(slot: String, hero_class: String = "") -> float:
	var sk := get_skill(_classe(hero_class), slot)
	if sk.is_empty():
		return 0.0
	return maxf(0.0, float(cooldowns.get(str(sk.get("id", "")), 0.0)))


func pode_usar(slot: String, hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	var s := slot.to_lower()
	var sk := get_skill(c, s)
	if sk.is_empty():
		return {"ok": false, "motivo": "invalida"}
	if s == "passiva":
		return {"ok": false, "motivo": "passiva"}
	if get_nivel(s, c) <= 0:
		return {"ok": false, "motivo": "nivel"}
	if get_cd(s, c) > 0.0:
		return {"ok": false, "motivo": "cd", "cd": get_cd(s, c)}
	_sync_energia_externa()
	var custo := float(sk.get("energia", 0))
	if energia + 0.0001 < custo:
		return {"ok": false, "motivo": "energia", "custo": custo, "atual": energia}
	return {"ok": true, "custo": custo}


## Ativa o slot. Não aplica dano no mundo: devolve o efeito para o combate.
func usar(slot: String, hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	var s := slot.to_lower()
	var sk := get_skill(c, s)
	var check := pode_usar(s, c)
	if not bool(check.get("ok", false)):
		if str(check.get("motivo", "")) == "energia":
			sem_energia.emit(str(sk.get("id", s)), float(check.get("custo", 0)), float(check.get("atual", 0)))
		return check
	var custo := float(check.get("custo", 0))
	if not _gastar_energia(custo):
		sem_energia.emit(str(sk.get("id", s)), custo, energia)
		return {"ok": false, "motivo": "energia", "custo": custo, "atual": energia}
	var efeito := efeito_para_combate(c, s)
	var cd := float(sk.get("cd", 0))
	var sid := str(sk.get("id", s))
	if cd > 0.0:
		cooldowns[sid] = cd
		cd_iniciado.emit(sid, cd)
	if s == "defensiva":
		reducao_valor = float(efeito.get("reducao", 0.0))
		reducao_restante = float(efeito.get("duracao", 0.0))
	if s == "mobilidade" and bool(efeito.get("invulneravel", false)):
		invuln_restante = float(efeito.get("invulneravel_s", 1.0))
	skill_usada.emit(sid, efeito)
	return {"ok": true, "efeito": efeito, "energia": energia, "cd": cd}


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	var acabaram: Array[String] = []
	for sid in cooldowns.keys():
		var antes := float(cooldowns[sid])
		if antes <= 0.0:
			continue
		var depois := maxf(0.0, antes - delta)
		cooldowns[sid] = depois
		if depois <= 0.0:
			acabaram.append(str(sid))
	for sid in acabaram:
		cooldowns.erase(sid)
		cd_terminado.emit(sid)
	if reducao_restante > 0.0:
		reducao_restante = maxf(0.0, reducao_restante - delta)
		if reducao_restante <= 0.0:
			reducao_valor = 0.0
	if invuln_restante > 0.0:
		invuln_restante = maxf(0.0, invuln_restante - delta)
	if meta_restante > 0.0:
		meta_restante = maxf(0.0, meta_restante - delta)
		if meta_restante <= 0.0:
			meta_forma = {}
			metamorfose_terminada.emit()
	# Regeneração local só quando nenhum pool externo está mandando.
	if not _pool_externo_ativo():
		var regen := float(data.get("mana_por_classe", {}).get(classe, {}).get("regen", 5.0))
		energia = minf(energia_max, energia + regen * delta)


func reducao_ativa() -> float:
	return reducao_valor if reducao_restante > 0.0 else 0.0


func invulneravel_ativo() -> bool:
	return invuln_restante > 0.0


# ---------------------------------------------------------------- efeitos

## Pacote que o CombatSys / SkillSystem podem consumir depois.
## Campos estáveis: id, mana, tipo, mult, alcance, area, duracao, reducao,
## distancia, from_skill, is_aoe, kind, pipeline.
func efeito_para_combate(hero_class: String, slot: String) -> Dictionary:
	var c := _classe(hero_class)
	var s := slot.to_lower()
	var sk := get_skill(c, s)
	var nivel := get_nivel(s, c)
	var ef := _efeito_no_nivel(c, s, maxi(nivel, 1))
	var tipo := str(sk.get("tipo", ""))
	var pacote := {
		"ok": nivel > 0,
		"id": str(sk.get("id", "")),
		"nome": str(sk.get("nome", "")),
		"classe": c,
		"slot": s,
		"tipo": tipo,
		"nivel": nivel,
		"energia": float(sk.get("energia", 0)),
		"mana": float(sk.get("energia", 0)),
		"cd": float(sk.get("cd", 0)),
		"from_skill": true,
		"kind": "hit",
		"is_aoe": tipo == "dano_area",
		"mult": float(ef.get("mult", 0.0)),
		"alcance": float(ef.get("alcance", 0.0)),
		"area": float(ef.get("area", ef.get("alcance", 0.0))),
		"duracao": float(ef.get("duracao", 0.0)),
		"reducao": float(ef.get("reducao", 0.0)),
		"distancia": float(ef.get("distancia", 0.0)),
		"direcao": str(sk.get("direcao", "avanco")),
		"explosao_elemental": bool(ef.get("explosao_elemental", false)),
		"invulneravel": bool(ef.get("invulneravel", false)),
		"invulneravel_s": float(ef.get("invulneravel_s", 0.0)),
		"unidade": "v99",
		"mods": ef.get("mods", {}),
		"pipeline": {
			"kind": "hit",
			"from_skill": true,
			"is_aoe": tipo == "dano_area",
			"mult": float(ef.get("mult", 0.0)),
		},
	}
	return pacote


func passivas_agregadas(hero_class: String = "") -> Dictionary:
	var c := _classe(hero_class)
	var nivel := get_nivel("passiva", c)
	var out := {
		"classe": c,
		"nivel": nivel,
		"vida": 0.0,
		"atk": 0.0,
		"ataque_pct": 0.0,
		"crit": 0.0,
		"critico_pct": 0.0,
		"vel": 0.0,
		"velocidade": 0.0,
		"def": 0.0,
	}
	if nivel <= 0:
		return out
	var sk: Dictionary = data.get("classes", {}).get(c, {}).get("skills", {}).get("passiva", {})
	var valores: Array = sk.get("valores", [])
	var idx := clampi(nivel, 1, 3) - 1
	if idx >= valores.size():
		return out
	var valor := float(valores[idx])
	var attr := str(sk.get("atributo", ""))
	out["atributo"] = attr
	out["nome"] = str(sk.get("nome", ""))
	out["valor"] = valor
	match attr:
		"vida":
			out["vida"] = valor
		"ataque_pct":
			out["ataque_pct"] = valor
			out["atk"] = valor
		"critico_pct":
			out["critico_pct"] = valor
			out["crit"] = valor
		"velocidade":
			out["velocidade"] = valor
			out["vel"] = valor
		"defesa":
			out["def"] = valor
	return out


## Soma a passiva em cima de um dicionário de stats (EquipSys / combate).
func aplicar_passivas(stats: Dictionary, hero_class: String = "") -> Dictionary:
	var out := stats.duplicate(true)
	var p := passivas_agregadas(hero_class)
	if float(p.get("vida", 0.0)) != 0.0:
		out["vida"] = float(out.get("vida", 0.0)) + float(p["vida"])
		if out.has("max_health"):
			out["max_health"] = float(out["max_health"]) + float(p["vida"])
	if float(p.get("ataque_pct", 0.0)) != 0.0:
		var base_atk := float(out.get("atk", 0.0))
		out["atk"] = base_atk * (1.0 + float(p["ataque_pct"]))
		out["ataque_pct"] = float(out.get("ataque_pct", 0.0)) + float(p["ataque_pct"])
	if float(p.get("critico_pct", 0.0)) != 0.0:
		out["crit"] = float(out.get("crit", 0.0)) + float(p["critico_pct"])
	if float(p.get("velocidade", 0.0)) != 0.0:
		out["vel"] = float(out.get("vel", 0.0)) + float(p["velocidade"])
		out["velocidade"] = float(out.get("velocidade", 0.0)) + float(p["velocidade"])
	if float(p.get("def", 0.0)) != 0.0:
		out["def"] = float(out.get("def", 0.0)) + float(p["def"])
	out["passiva_habilidade"] = p
	return out


## Lê EquipSys.get_total_stats / get_character_stats quando o autoload existe.
func stats_com_equipamento() -> Dictionary:
	var stats := {}
	var eq := _no("/root/EquipSys")
	if eq != null and eq.has_method("get_character_stats"):
		stats = eq.get_character_stats()
	elif eq != null and eq.has_method("get_total_stats"):
		stats = eq.get_total_stats()
	return aplicar_passivas(stats)


# ---------------------------------------------------------------- metamorfose

func registrar_kill(qtd: int = 1) -> void:
	if qtd <= 0:
		return
	var ganho := float(data.get("metamorfose", {}).get("ganho_furia_por_kill", 5))
	furia = minf(furia_max, furia + ganho * float(qtd))
	furia_changed.emit(furia, furia_max)


func set_furia(valor: float) -> void:
	furia = clampf(valor, 0.0, furia_max)
	furia_changed.emit(furia, furia_max)


func evo_arma_equipada() -> int:
	var eq := _no("/root/EquipSys")
	if eq == null:
		return 0
	var arma: Variant = null
	if "equipped" in eq and eq.equipped is Dictionary:
		arma = eq.equipped.get("arma", {})
	if arma is Dictionary:
		if arma.has("evo"):
			return clampi(int(arma.get("evo", 0)), 0, 3)
		if arma.has("evolucao"):
			return clampi(int(arma.get("evolucao", 0)), 0, 3)
	return 0


func forma_metamorfose(evo: int = -1) -> Dictionary:
	var nivel_evo := evo if evo >= 0 else evo_arma_equipada()
	nivel_evo = clampi(nivel_evo, 0, 3)
	var formas: Array = data.get("metamorfose", {}).get("formas", [])
	for f in formas:
		if f is Dictionary and int(f.get("evo", -1)) == nivel_evo:
			return (f as Dictionary).duplicate(true)
	return {}


func pode_metamorfose() -> bool:
	var precisa := float(data.get("metamorfose", {}).get("furia_para_ativar", 100))
	return furia + 0.0001 >= precisa and meta_restante <= 0.0


func ativar_metamorfose(evo: int = -1) -> Dictionary:
	if not pode_metamorfose():
		return {"ok": false, "motivo": "furia", "furia": furia}
	var forma := forma_metamorfose(evo)
	if forma.is_empty():
		return {"ok": false, "motivo": "forma"}
	var meta: Dictionary = data.get("metamorfose", {})
	furia = 0.0
	furia_changed.emit(furia, furia_max)
	meta_restante = float(meta.get("duracao_s", 10))
	meta_forma = forma
	var efeito := {
		"ok": true,
		"tipo": "metamorfose",
		"id": "metamorfose",
		"nome": str(forma.get("nome", "")),
		"evo": int(forma.get("evo", 0)),
		"cor": str(forma.get("cor", "")),
		"mult_dano": float(forma.get("mult_dano", 1.0)),
		"mult_vel": float(forma.get("mult_vel", 1.0)),
		"duracao": meta_restante,
		"cura_vida_max": float(meta.get("cura_vida_max", 0.30)),
		"from_skill": true,
	}
	metamorfose_ativada.emit(efeito)
	_ligar_metamorfose_manager(evo)
	return efeito


func _ligar_metamorfose_manager(_evo: int = -1) -> void:
	# Liga a 4ª skill (seção 1.3) ao MetamorfoseManager já presente na base.
	if not ResourceLoader.exists("res://scripts/systems/MetamorfoseManager.gd"):
		return
	var meta_mgr: Node = load("res://scripts/systems/MetamorfoseManager.gd").obter()
	if meta_mgr == null:
		return
	if meta_mgr.has_method("configurar"):
		meta_mgr.configurar(_save())
	if bool(meta_mgr.get("ativa")):
		return
	if meta_mgr.has_method("pode_ativar") and not bool(meta_mgr.pode_ativar()):
		if meta_mgr.has_method("adicionar_furia"):
			meta_mgr.adicionar_furia(100.0)
	if meta_mgr.has_method("ativar"):
		meta_mgr.ativar(_save())


func metamorfose_ativa() -> Dictionary:
	if meta_restante <= 0.0:
		return {}
	var out := meta_forma.duplicate(true)
	out["restante"] = meta_restante
	return out


# ---------------------------------------------------------------- SkillSystem

## Consulta o SkillSystem legado sem alterá-lo. Índices 0..2 continuam válidos.
func skills_legado(hero_class: String = "") -> Array:
	var sys := _no("/root/SkillSystem")
	if sys != null and sys.has_method("get_skills"):
		return sys.get_skills(_classe(hero_class))
	return []


func usar_legado(index: int, player: Node) -> bool:
	var sys := _no("/root/SkillSystem")
	if sys != null and sys.has_method("use_skill"):
		return bool(sys.use_skill(index, player))
	return false


# ---------------------------------------------------------------- persistência

func serialize() -> Dictionary:
	var bloco := {"classe": classe, "niveis": {}, "furia": furia}
	for c in CLASSES:
		bloco["niveis"][c] = get_niveis(c)
	return bloco


func deserialize(bloco: Dictionary) -> void:
	_garantir_niveis()
	var salvos: Variant = bloco.get("niveis", {})
	if salvos is Dictionary:
		for c in CLASSES:
			var row: Variant = salvos.get(c, {})
			if not (row is Dictionary):
				continue
			for slot in SLOTS:
				niveis[c][slot] = clampi(int(row.get(slot, 0)), 0, int(data.get("nivel_max", 3)))
	if bloco.has("classe"):
		var c := _canon_classe(str(bloco.get("classe", classe)))
		if c != "":
			classe = c
	if bloco.has("furia"):
		furia = clampf(float(bloco.get("furia", 0.0)), 0.0, furia_max)
	_aplicar_pool_da_classe()


func persistir() -> void:
	var save := _save()
	if save == null:
		return
	save.save_data[SAVE_KEY] = serialize()
	if save.has_method("store"):
		save.store()


func carregar() -> void:
	_garantir_niveis()
	var save := _save()
	if save == null:
		_sync_classe_do_save()
		return
	_sync_classe_do_save()
	var bloco: Variant = save.save_data.get(SAVE_KEY, {})
	if bloco is Dictionary and not (bloco as Dictionary).is_empty():
		deserialize(bloco)
	_sync_classe_do_save()


# ---------------------------------------------------------------- internos

func _efeito_no_nivel(hero_class: String, slot: String, nivel: int) -> Dictionary:
	var n := clampi(nivel, 1, 3)
	var i := n - 1
	var tipo: Dictionary = data.get("tipos", {}).get(slot, {})
	var ef := {
		"nivel": n,
		"energia": float(tipo.get("energia", 0)),
		"cd": float(tipo.get("cd", 0)),
	}
	match slot:
		"ofensiva":
			var danos: Array = tipo.get("dano", [3, 4.5, 6])
			var alc: Array = tipo.get("alcance", [100, 135, 180])
			ef["mult"] = float(danos[i]) if i < danos.size() else 0.0
			ef["alcance"] = float(alc[i]) if i < alc.size() else 0.0
			ef["area"] = ef["alcance"]
			ef["duracao"] = 0.0
			var nv_exp := int(tipo.get("explosao_elemental_no_nivel", 3))
			ef["explosao_elemental"] = n >= nv_exp
		"defensiva":
			var reds: Array = tipo.get("reducao", [0.6, 0.7, 0.8])
			var durs: Array = tipo.get("duracao", [3, 4, 5])
			ef["reducao"] = float(reds[i]) if i < reds.size() else 0.0
			ef["duracao"] = float(durs[i]) if i < durs.size() else 0.0
		"mobilidade":
			var av: Array = tipo.get("avanco", [90, 130, 180])
			ef["distancia"] = float(av[i]) if i < av.size() else 0.0
			ef["duracao"] = 0.0
			var nv_inv := int(tipo.get("invulneravel_s_no_nivel", 3))
			ef["invulneravel"] = n >= nv_inv
			ef["invulneravel_s"] = float(tipo.get("invulneravel_s", 1)) if n >= nv_inv else 0.0
		"passiva":
			var sk: Dictionary = data.get("classes", {}).get(hero_class, {}).get("skills", {}).get("passiva", {})
			var valores: Array = sk.get("valores", [])
			ef["atributo"] = str(sk.get("atributo", ""))
			ef["valor"] = float(valores[i]) if i < valores.size() else 0.0
			ef["mods"] = {str(sk.get("atributo", "valor")): ef["valor"]}
	return ef


func _garantir_niveis() -> void:
	for c in CLASSES:
		if not niveis.has(c) or not (niveis[c] is Dictionary):
			niveis[c] = _niveis_zerados()
		else:
			for slot in SLOTS:
				if not niveis[c].has(slot):
					niveis[c][slot] = 0


func _niveis_zerados() -> Dictionary:
	return {"ofensiva": 0, "defensiva": 0, "mobilidade": 0, "passiva": 0}


func _classe(hero_class: String) -> String:
	if hero_class.strip_edges() == "":
		return classe
	var c := _canon_classe(hero_class)
	return c if c != "" else classe


func _canon_classe(hero_class: String) -> String:
	var c := hero_class.strip_edges().to_lower()
	var alias := {
		"guerreiro": "warrior", "troiano": "trojan", "arqueiro": "archer",
		"taoista": "taoist", "taoísta": "taoist",
	}
	c = str(alias.get(c, c))
	return c if CLASSES.has(c) else ""


func _aplicar_pool_da_classe() -> void:
	var row: Dictionary = data.get("mana_por_classe", {}).get(classe, {})
	energia_max = float(row.get("max", 100.0))
	if energia > energia_max or energia <= 0.0:
		energia = energia_max


func _pool_externo_ativo() -> bool:
	if not _usar_pool_externo:
		return false
	if _combat_mana() != null:
		return true
	var sys := _no("/root/SkillSystem")
	return sys != null and "mana" in sys


func _combat_mana() -> Object:
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null:
		return null
	var nos := arvore.get_nodes_in_group("combat_sys")
	if nos.is_empty():
		return null
	var cs: Node = nos[0]
	if cs != null and "mana" in cs and cs.mana != null:
		return cs.mana
	return null


func _sync_energia_externa() -> void:
	if not _usar_pool_externo:
		return
	var mana_sys := _combat_mana()
	if mana_sys != null and "mana" in mana_sys:
		energia = float(mana_sys.mana)
		if "max_mana" in mana_sys:
			energia_max = float(mana_sys.max_mana)
		return
	var sys := _no("/root/SkillSystem")
	if sys != null and "mana" in sys:
		energia = float(sys.mana)
		if "max_mana" in sys:
			energia_max = float(sys.max_mana)


func _gastar_energia(custo: float) -> bool:
	_sync_energia_externa()
	if energia + 0.0001 < custo:
		return false
	var mana_sys := _combat_mana() if _usar_pool_externo else null
	if mana_sys != null and mana_sys.has_method("gastar"):
		if not bool(mana_sys.gastar(custo)):
			return false
		energia = float(mana_sys.mana)
		return true
	var sys := _no("/root/SkillSystem") if _usar_pool_externo else null
	if sys != null and "mana" in sys:
		if float(sys.mana) + 0.0001 < custo:
			return false
		sys.mana = float(sys.mana) - custo
		energia = float(sys.mana)
		if sys.has_signal("mana_changed"):
			sys.mana_changed.emit(sys.mana, sys.max_mana)
		return true
	energia = maxf(0.0, energia - custo)
	return true


func _espelhar_desbloqueio(hero_class: String, slot: String, nivel: int) -> void:
	if nivel <= 0 or slot == "passiva":
		return
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("skills_desbloqueadas", null) is Dictionary):
		save.save_data["skills_desbloqueadas"] = {}
	var saved: Dictionary = save.save_data["skills_desbloqueadas"]
	var lst: Array = saved.get(hero_class, []) if saved.get(hero_class, []) is Array else []
	var idx := int(SLOT_INDEX.get(slot, -1))
	if idx >= 0 and idx <= 2 and not lst.has(idx):
		lst.append(idx)
		saved[hero_class] = lst


func _persistir_se_preciso() -> void:
	if _auto_persist:
		persistir()


func _sync_classe_do_save() -> void:
	var save := _save()
	if save == null:
		return
	var c := _canon_classe(str(save.save_data.get("classe", classe)))
	if c != "":
		classe = c


func _save() -> Node:
	if _save_override != null:
		return _save_override
	return _no("/root/SaveManager")


func _no(path: String) -> Node:
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null:
		return null
	return arvore.root.get_node_or_null(path.trim_prefix("/root/"))
