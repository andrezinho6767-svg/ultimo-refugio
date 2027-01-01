extends Node
# ConsumivelManager — sistema completo de consumíveis v99 (poções, HoT, buffs, antídotos).
# Não é autoload: project.godot está fora da área permitida. Use:
#   ConsumivelManager.instancia()           — singleton em memória
#   ConsumivelManager.garantir(host)        — cria o nó e coloca na árvore
#   ConsumivelManager.atual()               — nó já presente no grupo consumivel_sys
# O combate lê modificadores com get_modificadores(). A UI da hotbar é só lógica (slots).
# Persistência: chave extra save_data["consumiveis"] via API pública do SaveManager
# (save_data + store). SaveManager.gd não é alterado.
# Adaptadores (has_node / has_method / ResourceLoader.exists): CombatSys, ManaSys,
# SkillSystem, EconomyManager, ModeManager, Buffs, jogador (HP/heal/escudo).

signal consumivel_usado(id: String, resultado: Dictionary)
signal buff_aplicado(id: String, buff: Dictionary)
signal buff_expirado(id: String)
signal cooldown_iniciado(id: String, grupo: String, duracao: float)
signal sem_estoque(id: String)
signal uso_negado(id: String, motivo: String)
signal hotbar_alterada
signal estoque_alterado(id: String, quantidade: int)
signal auto_uso_disparado(id: String)

const DATA_PATH := "res://data/consumiveis.json"
const SAVE_KEY := "consumiveis"
const GROUP := "consumivel_sys"

static var _singleton: Node = null

var catalogo: Dictionary = {}
var itens: Dictionary = {}
var estoque: Dictionary = {}
var hotbar: Array = []
var auto_uso: Dictionary = {}
var buffs: Dictionary = {}
var hots: Dictionary = {}
var debuffs: Dictionary = {}
var cd_item: Dictionary = {}
var cd_grupo: Dictionary = {}
var usos_fase: Dictionary = {}
var usos_fase_total: int = 0

var tempo_manual: bool = false
var persistir_no_save: bool = true
var usar_inventario_save: bool = true
var espelhar_buffs_autoload: bool = true
var _carregando: bool = false
var modo_forcado: String = ""
var em_combate_forcado: int = -1  # -1 = detectar, 0 = fora, 1 = em combate
var jogador: Node = null
var contexto: Dictionary = {}
var _auto_uso_acum: float = 0.0
var _pronto: bool = false


static func instancia() -> Node:
	if _singleton != null and is_instance_valid(_singleton):
		return _singleton
	var no: Node = new()
	no.name = "ConsumivelManager"
	_singleton = no
	no.preparar()
	return _singleton


static func garantir(host: Node = null) -> Node:
	var inst: Node = instancia()
	if inst.is_inside_tree():
		return inst
	var arvore: SceneTree = null
	if host != null and host.is_inside_tree():
		arvore = host.get_tree()
	elif Engine.get_main_loop() is SceneTree:
		arvore = Engine.get_main_loop() as SceneTree
	if arvore == null:
		return inst
	var pai: Node = arvore.current_scene
	if pai == null:
		pai = arvore.root
	if inst.get_parent() == null:
		pai.add_child(inst)
	return inst


static func atual() -> Node:
	if _singleton != null and is_instance_valid(_singleton):
		return _singleton
	if Engine.get_main_loop() is SceneTree:
		var nos := (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUP)
		if not nos.is_empty() and is_instance_valid(nos[0]):
			return nos[0]
	return null


func _ready() -> void:
	add_to_group(GROUP)
	preparar()
	if persistir_no_save:
		carregar_do_save()


func _process(delta: float) -> void:
	if tempo_manual:
		return
	tick(delta)


func preparar() -> void:
	if _pronto:
		return
	_pronto = true
	carregar_catalogo()
	reset_estado(false)


func carregar_catalogo(caminho: String = DATA_PATH) -> bool:
	catalogo = _ler_json(caminho)
	itens = {}
	var bruto: Variant = catalogo.get("itens", {})
	if bruto is Dictionary:
		for id in bruto:
			if bruto[id] is Dictionary:
				itens[str(id)] = (bruto[id] as Dictionary).duplicate(true)
	_aplicar_padroes_hotbar_e_auto()
	return not itens.is_empty()


func definir_catalogo(dados: Dictionary) -> void:
	catalogo = dados.duplicate(true)
	itens = {}
	var bruto: Variant = catalogo.get("itens", {})
	if bruto is Dictionary:
		for id in bruto:
			if bruto[id] is Dictionary:
				itens[str(id)] = (bruto[id] as Dictionary).duplicate(true)
	_aplicar_padroes_hotbar_e_auto()


func reset_estado(limpar_catalogo_flags: bool = true) -> void:
	estoque.clear()
	buffs.clear()
	hots.clear()
	debuffs.clear()
	cd_item.clear()
	cd_grupo.clear()
	usos_fase.clear()
	usos_fase_total = 0
	_auto_uso_acum = 0.0
	hotbar.clear()
	auto_uso.clear()
	contexto = {
		"vivo": true,
		"em_combate": true,
		"vida": 100.0,
		"vida_max": 100.0,
		"mana": 100.0,
		"mana_max": 100.0,
		"escudo": 0.0,
		"modo": "campanha",
	}
	_aplicar_padroes_hotbar_e_auto()
	if limpar_catalogo_flags:
		modo_forcado = ""
		em_combate_forcado = -1
		jogador = null


func _aplicar_padroes_hotbar_e_auto() -> void:
	var n := int(catalogo.get("hotbar_slots", 4))
	if hotbar.size() != n:
		hotbar.clear()
		var padrao: Variant = catalogo.get("hotbar_padrao", [])
		for i in n:
			if padrao is Array and i < padrao.size():
				hotbar.append(str(padrao[i]))
			else:
				hotbar.append("")
	if auto_uso.is_empty():
		var au: Variant = catalogo.get("auto_uso_padrao", {})
		auto_uso = (au as Dictionary).duplicate(true) if au is Dictionary else {"ativo": false}
		if not auto_uso.has("ativo"):
			auto_uso["ativo"] = false


# ---------------------------------------------------------------- consultas

func ids() -> Array:
	var out: Array = itens.keys()
	out.sort()
	return out


func item(id: String) -> Dictionary:
	var cid := resolver_id(id)
	if itens.has(cid):
		return (itens[cid] as Dictionary).duplicate(true)
	return {}


## Preço de referência: EconomyManager.shop_item se o PR de economia estiver ativo;
## senão o campo preco_ouro do catálogo local.
func preco_referencia(id: String) -> Dictionary:
	var cid := resolver_id(id)
	var eco := _no_autoload("EconomyManager")
	if eco != null and eco.has_method("shop_item"):
		var row: Variant = eco.shop_item(cid)
		if row is Dictionary and not (row as Dictionary).is_empty():
			return (row as Dictionary).duplicate(true)
	var def := item(cid)
	if def.is_empty():
		return {}
	return {"id": cid, "nome": str(def.get("nome", cid)), "preco_ouro": int(def.get("preco_ouro", 0)), "fonte": "consumiveis.json"}


func resolver_id(bruto: String) -> String:
	var s := bruto.strip_edges()
	if itens.has(s):
		return s
	var aliases: Variant = catalogo.get("aliases_inventario", {})
	if aliases is Dictionary and aliases.has(s):
		return str(aliases[s])
	var low := s.to_lower()
	if itens.has(low):
		return low
	if aliases is Dictionary and aliases.has(low):
		return str(aliases[low])
	return s


func contar(id: String) -> int:
	var cid := resolver_id(id)
	var n := int(estoque.get(cid, 0))
	if usar_inventario_save:
		n += _contar_inventario(cid)
	return n


func estoque_total() -> Dictionary:
	var out: Dictionary = {}
	for id in itens:
		var c := contar(str(id))
		if c > 0:
			out[str(id)] = c
	return out


func cooldown_restante(id: String) -> float:
	var cid := resolver_id(id)
	var item_cd := float(cd_item.get(cid, 0.0))
	var def := item(cid)
	var grupo := str(def.get("grupo_cooldown", ""))
	var grupo_cd := float(cd_grupo.get(grupo, 0.0)) if grupo != "" else 0.0
	return maxf(item_cd, grupo_cd)


func buffs_ativos() -> Array:
	var out: Array = []
	for id in buffs:
		out.append((buffs[id] as Dictionary).duplicate(true))
	return out


func tem_buff(id: String) -> bool:
	return buffs.has(id)


func buff_restante(id: String) -> float:
	if not buffs.has(id):
		return 0.0
	return float(buffs[id].get("restante", 0.0))


func get_modificadores() -> Dictionary:
	var acc: Dictionary = {}
	for id in buffs:
		var b: Dictionary = buffs[id]
		var stacks := maxi(1, int(b.get("stacks", 1)))
		var mods: Variant = b.get("mods", {})
		if mods is Dictionary:
			for stat in mods:
				acc[str(stat)] = float(acc.get(str(stat), 0.0)) + float(mods[stat]) * float(stacks)
	for h in hots.values():
		if str(h.get("tipo", "")) == "vida":
			acc["regen_vida"] = float(acc.get("regen_vida", 0.0)) + float(h.get("por_segundo", 0.0))
		elif str(h.get("tipo", "")) == "mana":
			acc["regen_mana"] = float(acc.get("regen_mana", 0.0)) + float(h.get("por_segundo", 0.0))
	var tetos: Variant = catalogo.get("tetos_modificadores", {})
	if tetos is Dictionary:
		for stat in acc:
			if tetos.has(stat):
				acc[stat] = minf(float(acc[stat]), float(tetos[stat]))
	return acc


func get_modificador(stat: String) -> float:
	return float(get_modificadores().get(stat, 0.0))


func hots_ativos() -> Array:
	var out: Array = []
	for id in hots:
		out.append((hots[id] as Dictionary).duplicate(true))
	return out


func debuffs_ativos() -> Dictionary:
	return debuffs.duplicate(true)


func hotbar_slots() -> Array:
	return hotbar.duplicate()


func usos_na_fase() -> Dictionary:
	return {"total": usos_fase_total, "por_grupo": usos_fase.duplicate(true)}


# ---------------------------------------------------------------- configuração

func definir_tempo_manual(ativo: bool) -> void:
	tempo_manual = ativo


func definir_persistencia(ativa: bool) -> void:
	persistir_no_save = ativa


func definir_uso_inventario(ativo: bool) -> void:
	usar_inventario_save = ativo


func vincular_jogador(no: Node) -> void:
	jogador = no


func vincular_contexto(dados: Dictionary) -> void:
	for k in dados:
		contexto[k] = dados[k]


func definir_modo(modo: String) -> void:
	modo_forcado = modo.strip_edges()
	if modo_forcado != "":
		contexto["modo"] = modo_forcado


func definir_em_combate(ativo: bool) -> void:
	em_combate_forcado = 1 if ativo else 0
	contexto["em_combate"] = ativo


func definir_vivo(vivo: bool) -> void:
	contexto["vivo"] = vivo
	if jogador != null and "is_dead" in jogador:
		jogador.is_dead = not vivo


func adicionar_debuff(id: String, duracao: float = 8.0) -> void:
	debuffs[id] = {"id": id, "restante": duracao}


func limpar_debuffs() -> void:
	debuffs.clear()


func iniciar_fase() -> void:
	usos_fase.clear()
	usos_fase_total = 0


func configurar_hotbar(slots: Array) -> void:
	var n := int(catalogo.get("hotbar_slots", 4))
	hotbar.clear()
	for i in n:
		if i < slots.size():
			var cid := resolver_id(str(slots[i]))
			hotbar.append(cid if itens.has(cid) or str(slots[i]) == "" else str(slots[i]))
		else:
			hotbar.append("")
	hotbar_alterada.emit()
	_persistir_se_preciso()


func configurar_slot(indice: int, id: String) -> bool:
	if indice < 0 or indice >= hotbar.size():
		return false
	hotbar[indice] = "" if id.strip_edges() == "" else resolver_id(id)
	hotbar_alterada.emit()
	_persistir_se_preciso()
	return true


func configurar_auto_uso(cfg: Dictionary) -> void:
	for k in cfg:
		auto_uso[k] = cfg[k]
	if not auto_uso.has("ativo"):
		auto_uso["ativo"] = false
	_persistir_se_preciso()


func auto_uso_ativo() -> bool:
	return bool(auto_uso.get("ativo", false))


# ---------------------------------------------------------------- estoque

func adicionar(id: String, quantidade: int = 1, espelhar_inventario: bool = true) -> int:
	var cid := resolver_id(id)
	if quantidade <= 0 or not itens.has(cid):
		return contar(cid)
	if espelhar_inventario and usar_inventario_save and _eh_pocao_legada(cid) and _save() != null:
		for _i in quantidade:
			_anexar_inventario_legado(cid)
	else:
		estoque[cid] = int(estoque.get(cid, 0)) + quantidade
	estoque_alterado.emit(cid, contar(cid))
	_persistir_se_preciso()
	return contar(cid)


func definir_estoque(id: String, quantidade: int) -> void:
	var cid := resolver_id(id)
	estoque[cid] = maxi(0, quantidade)
	estoque_alterado.emit(cid, contar(cid))


func adicionar_do_inventario_item(entrada: Dictionary) -> String:
	var cid := _id_de_item_inventario(entrada)
	if cid == "":
		return ""
	estoque[cid] = int(estoque.get(cid, 0)) + 1
	estoque_alterado.emit(cid, contar(cid))
	return cid


# ---------------------------------------------------------------- uso

func usar(id: String, opts: Dictionary = {}) -> Dictionary:
	preparar()
	var cid := resolver_id(id)
	var recusa := _validar_uso(cid, opts)
	if recusa != "":
		if recusa == "sem_estoque":
			sem_estoque.emit(cid)
		uso_negado.emit(cid, recusa)
		return {"ok": false, "id": cid, "motivo": recusa}

	var def: Dictionary = itens[cid]
	var valor_override := _consumir_unidade(cid)
	var aplicado := _aplicar_efeitos(cid, def, valor_override)
	_iniciar_cooldowns(cid, def)
	_registrar_uso_fase(def)
	_feedback_uso(cid, aplicado)
	var resultado := {
		"ok": true,
		"id": cid,
		"nome": str(def.get("nome", cid)),
		"aplicado": aplicado,
		"estoque": contar(cid),
		"cooldown": cooldown_restante(cid),
		"modificadores": get_modificadores(),
	}
	consumivel_usado.emit(cid, resultado)
	_persistir_se_preciso()
	return resultado


func usar_atalho(indice: int, opts: Dictionary = {}) -> Dictionary:
	if indice < 0 or indice >= hotbar.size():
		uso_negado.emit("", "slot_invalido")
		return {"ok": false, "id": "", "motivo": "slot_invalido"}
	var cid := str(hotbar[indice])
	if cid == "":
		uso_negado.emit("", "slot_vazio")
		return {"ok": false, "id": "", "motivo": "slot_vazio"}
	return usar(cid, opts)


func usar_vida() -> Dictionary:
	return usar("pocao_vida")


func usar_mana() -> Dictionary:
	return usar("pocao_mana")


func pode_usar(id: String, opts: Dictionary = {}) -> Dictionary:
	var cid := resolver_id(id)
	var motivo := _validar_uso(cid, opts)
	return {"ok": motivo == "", "id": cid, "motivo": motivo}


# ---------------------------------------------------------------- buffs / tick

func aplicar_buff(id: String, mods: Dictionary, duracao: float, regra: String = "refresh", stacks_max: int = 1) -> Dictionary:
	var regra_n := regra if regra in ["refresh", "stack", "maior"] else "refresh"
	var stacks_cap := maxi(1, stacks_max)
	if buffs.has(id):
		var atual_b: Dictionary = buffs[id]
		match regra_n:
			"stack":
				atual_b["stacks"] = mini(stacks_cap, int(atual_b.get("stacks", 1)) + 1)
				atual_b["restante"] = duracao
				atual_b["duracao"] = duracao
				atual_b["mods"] = mods.duplicate(true)
			"maior":
				var novo_peso := _peso_mods(mods)
				var velho_peso := _peso_mods(atual_b.get("mods", {}))
				if novo_peso > velho_peso + 0.0001:
					atual_b["mods"] = mods.duplicate(true)
					atual_b["restante"] = duracao
					atual_b["duracao"] = duracao
				elif is_equal_approx(novo_peso, velho_peso):
					atual_b["restante"] = maxf(float(atual_b.get("restante", 0.0)), duracao)
				else:
					atual_b["restante"] = maxf(float(atual_b.get("restante", 0.0)), 0.0)
			_:
				atual_b["mods"] = mods.duplicate(true)
				atual_b["restante"] = duracao
				atual_b["duracao"] = duracao
				atual_b["stacks"] = 1
		atual_b["regra"] = regra_n
		buffs[id] = atual_b
	else:
		buffs[id] = {
			"id": id,
			"mods": mods.duplicate(true),
			"duracao": duracao,
			"restante": duracao,
			"regra": regra_n,
			"stacks": 1,
			"stacks_max": stacks_cap,
		}
	_espelhar_buff(id)
	_aplicar_defesa_jogador(id)
	buff_aplicado.emit(id, (buffs[id] as Dictionary).duplicate(true))
	return (buffs[id] as Dictionary).duplicate(true)


func remover_buff(id: String) -> bool:
	if not buffs.has(id):
		return false
	buffs.erase(id)
	_remover_espelho_buff(id)
	buff_expirado.emit(id)
	return true


func limpar_buffs() -> void:
	var ids_b: Array = buffs.keys()
	for id in ids_b:
		remover_buff(str(id))
	var ids_h: Array = hots.keys()
	hots.clear()
	for id in ids_h:
		buff_expirado.emit(str(id))


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	_tick_cooldowns(delta)
	_tick_buffs(delta)
	_tick_hots(delta)
	_tick_debuffs(delta)
	_tick_regen_buff(delta)
	_tick_auto_uso(delta)


func _tick_cooldowns(delta: float) -> void:
	for id in cd_item.keys():
		cd_item[id] = maxf(0.0, float(cd_item[id]) - delta)
		if float(cd_item[id]) <= 0.0:
			cd_item.erase(id)
	for g in cd_grupo.keys():
		cd_grupo[g] = maxf(0.0, float(cd_grupo[g]) - delta)
		if float(cd_grupo[g]) <= 0.0:
			cd_grupo.erase(g)


func _tick_buffs(delta: float) -> void:
	var expirados: Array = []
	for id in buffs:
		buffs[id]["restante"] = float(buffs[id].get("restante", 0.0)) - delta
		if float(buffs[id]["restante"]) <= 0.0:
			expirados.append(id)
	for id in expirados:
		remover_buff(str(id))


func _tick_hots(delta: float) -> void:
	var expirados: Array = []
	for id in hots:
		var h: Dictionary = hots[id]
		var fatia := minf(delta, float(h.get("restante", 0.0)))
		var qtd := float(h.get("por_segundo", 0.0)) * fatia
		if str(h.get("tipo", "")) == "vida":
			_aplicar_cura(qtd, false)
		elif str(h.get("tipo", "")) == "mana":
			_aplicar_mana(qtd, false)
		h["restante"] = float(h.get("restante", 0.0)) - delta
		if float(h["restante"]) <= 0.0:
			expirados.append(id)
	for id in expirados:
		hots.erase(id)
		buff_expirado.emit(str(id))


func _tick_debuffs(delta: float) -> void:
	var expirados: Array = []
	for id in debuffs:
		debuffs[id]["restante"] = float(debuffs[id].get("restante", 0.0)) - delta
		if float(debuffs[id]["restante"]) <= 0.0:
			expirados.append(id)
	for id in expirados:
		debuffs.erase(id)


func _tick_regen_buff(delta: float) -> void:
	var mods := get_modificadores()
	var rv := float(mods.get("regen_vida", 0.0))
	var rm := float(mods.get("regen_mana", 0.0))
	# HoT já aplica a própria cura; aqui só a parcela vinda de buffs (elixir_regen etc.).
	for h in hots.values():
		if str(h.get("tipo", "")) == "vida":
			rv -= float(h.get("por_segundo", 0.0))
		elif str(h.get("tipo", "")) == "mana":
			rm -= float(h.get("por_segundo", 0.0))
	if rv > 0.0:
		_aplicar_cura(rv * delta, false)
	if rm > 0.0:
		_aplicar_mana(rm * delta, false)


func _tick_auto_uso(delta: float) -> void:
	if not bool(auto_uso.get("ativo", false)):
		return
	if not _esta_vivo() or not _esta_em_combate():
		return
	_auto_uso_acum += delta
	var intervalo := float(auto_uso.get("intervalo", 0.5))
	if _auto_uso_acum + 0.0001 < intervalo:
		return
	_auto_uso_acum = 0.0
	var vida_pct := _vida_atual() / maxf(1.0, _vida_max())
	var mana_pct := _mana_atual() / maxf(1.0, _mana_max())
	if vida_pct <= float(auto_uso.get("hp_pct", 0.35)):
		var idv := str(auto_uso.get("id_vida", "pocao_vida"))
		var r: Dictionary = usar(idv, {"auto": true})
		if bool(r.get("ok", false)):
			auto_uso_disparado.emit(idv)
			return
	if mana_pct <= float(auto_uso.get("mana_pct", 0.2)):
		var idm := str(auto_uso.get("id_mana", "pocao_mana"))
		var r2: Dictionary = usar(idm, {"auto": true})
		if bool(r2.get("ok", false)):
			auto_uso_disparado.emit(idm)


# ---------------------------------------------------------------- persistência

func serialize() -> Dictionary:
	return {
		"versao": 1,
		"estoque": estoque.duplicate(true),
		"hotbar": hotbar.duplicate(),
		"auto_uso": auto_uso.duplicate(true),
		"buffs": buffs.duplicate(true),
		"hots": hots.duplicate(true),
		"debuffs": debuffs.duplicate(true),
		"cd_item": cd_item.duplicate(true),
		"cd_grupo": cd_grupo.duplicate(true),
		"usos_fase": usos_fase.duplicate(true),
		"usos_fase_total": usos_fase_total,
		"contexto": contexto.duplicate(true),
	}


func deserialize(dados: Dictionary) -> void:
	preparar()
	_carregando = true
	if dados.has("estoque") and dados["estoque"] is Dictionary:
		estoque = (dados["estoque"] as Dictionary).duplicate(true)
	if dados.has("hotbar") and dados["hotbar"] is Array:
		configurar_hotbar(dados["hotbar"])
	if dados.has("auto_uso") and dados["auto_uso"] is Dictionary:
		auto_uso = (dados["auto_uso"] as Dictionary).duplicate(true)
	if dados.has("buffs") and dados["buffs"] is Dictionary:
		buffs = (dados["buffs"] as Dictionary).duplicate(true)
	if dados.has("hots") and dados["hots"] is Dictionary:
		hots = (dados["hots"] as Dictionary).duplicate(true)
	if dados.has("debuffs") and dados["debuffs"] is Dictionary:
		debuffs = (dados["debuffs"] as Dictionary).duplicate(true)
	if dados.has("cd_item") and dados["cd_item"] is Dictionary:
		cd_item = (dados["cd_item"] as Dictionary).duplicate(true)
	if dados.has("cd_grupo") and dados["cd_grupo"] is Dictionary:
		cd_grupo = (dados["cd_grupo"] as Dictionary).duplicate(true)
	if dados.has("usos_fase") and dados["usos_fase"] is Dictionary:
		usos_fase = (dados["usos_fase"] as Dictionary).duplicate(true)
	usos_fase_total = int(dados.get("usos_fase_total", 0))
	if dados.has("contexto") and dados["contexto"] is Dictionary:
		vincular_contexto(dados["contexto"])
	_carregando = false


func persistir_no_save_agora() -> bool:
	var save := _save()
	if save == null:
		return false
	save.save_data[SAVE_KEY] = serialize()
	if save.has_method("store"):
		save.store()
	return true


func carregar_do_save() -> bool:
	var save := _save()
	if save == null:
		return false
	var bloco: Variant = save.save_data.get(SAVE_KEY, null)
	if bloco is Dictionary:
		deserialize(bloco)
		return true
	return false


# ---------------------------------------------------------------- validação

func _validar_uso(cid: String, opts: Dictionary) -> String:
	if not itens.has(cid):
		return "inexistente"
	if bool(catalogo.get("exige_vivo", true)) and not _esta_vivo():
		return "morto"
	var def: Dictionary = itens[cid]
	var exige_combate := bool(def.get("exige_combate", catalogo.get("exige_combate_padrao", true)))
	var livres: Variant = catalogo.get("permite_fora_de_combate", [])
	if livres is Array and livres.has(cid):
		exige_combate = false
	if bool(opts.get("ignorar_combate", false)):
		exige_combate = false
	if exige_combate and not _esta_em_combate():
		return "fora_de_combate"
	var modo := _modo_atual()
	var restr := _restricao_modo(modo)
	var proibidos: Variant = restr.get("proibidos", [])
	if proibidos is Array and proibidos.has(cid):
		return "modo_proibido"
	var cats: Variant = restr.get("proibidos_categorias", [])
	if cats is Array and cats.has(str(def.get("categoria", ""))):
		return "modo_proibido"
	if contar(cid) <= 0:
		return "sem_estoque"
	if cooldown_restante(cid) > 0.0:
		return "recarga"
	var grupo_lim := str(def.get("grupo_limite", def.get("categoria", "")))
	var lim_global := _limite_fase_global(restr)
	if lim_global >= 0 and usos_fase_total >= lim_global:
		return "limite_fase"
	var lim_grupo := _limite_fase_grupo(grupo_lim, restr)
	if lim_grupo >= 0 and int(usos_fase.get(grupo_lim, 0)) >= lim_grupo:
		return "limite_fase"
	var efeitos: Array = def.get("efeitos", [])
	if _efeitos_sao_cura_cheia(efeitos):
		return "vida_cheia"
	if _efeitos_sao_mana_cheia(efeitos):
		return "mana_cheia"
	if _efeitos_limpeza_sem_alvo(efeitos):
		return "sem_debuff"
	return ""


func _efeitos_sao_cura_cheia(efeitos: Array) -> bool:
	var tem_cura := false
	var tem_outro := false
	for e in efeitos:
		if not (e is Dictionary):
			continue
		var t := str(e.get("tipo", ""))
		if t == "cura" or t == "cura_pct":
			tem_cura = true
		elif t != "cura" and t != "cura_pct":
			tem_outro = true
	if tem_cura and not tem_outro and _vida_atual() >= _vida_max() - 0.001:
		return true
	return false


func _efeitos_sao_mana_cheia(efeitos: Array) -> bool:
	var tem := false
	var outro := false
	for e in efeitos:
		if not (e is Dictionary):
			continue
		var t := str(e.get("tipo", ""))
		if t == "mana":
			tem = true
		else:
			outro = true
	return tem and not outro and _mana_atual() >= _mana_max() - 0.001


func _efeitos_limpeza_sem_alvo(efeitos: Array) -> bool:
	if efeitos.is_empty():
		return false
	for e in efeitos:
		if not (e is Dictionary) or str(e.get("tipo", "")) != "limpar":
			return false
	return _debuffs_atuais().is_empty()


# ---------------------------------------------------------------- aplicação

func _aplicar_efeitos(cid: String, def: Dictionary, valor_override: float) -> Dictionary:
	var aplicado := {"cura": 0.0, "mana": 0.0, "escudo": 0.0, "buffs": [], "hots": [], "limpos": []}
	var efeitos: Array = def.get("efeitos", [])
	for e in efeitos:
		if not (e is Dictionary):
			continue
		var tipo := str(e.get("tipo", ""))
		match tipo:
			"cura":
				var v := valor_override if valor_override > 0.0 and efeitos.size() == 1 else float(e.get("valor", 0.0))
				aplicado["cura"] = float(aplicado["cura"]) + _aplicar_cura(v, true)
			"cura_pct":
				var pct := float(e.get("valor", 0.0))
				aplicado["cura"] = float(aplicado["cura"]) + _aplicar_cura(_vida_max() * pct, true)
			"mana":
				var vm := valor_override if valor_override > 0.0 and efeitos.size() == 1 else float(e.get("valor", 0.0))
				aplicado["mana"] = float(aplicado["mana"]) + _aplicar_mana(vm, true)
			"hot_vida":
				_aplicar_hot("%s_hot_vida" % cid, "vida", float(e.get("por_segundo", 0.0)), float(e.get("duracao", 0.0)), str(e.get("regra", "refresh")))
				aplicado["hots"].append("%s_hot_vida" % cid)
			"hot_mana":
				_aplicar_hot("%s_hot_mana" % cid, "mana", float(e.get("por_segundo", 0.0)), float(e.get("duracao", 0.0)), str(e.get("regra", "refresh")))
				aplicado["hots"].append("%s_hot_mana" % cid)
			"buff":
				var bid := str(e.get("id", cid))
				var mods: Dictionary = e.get("mods", {}) if e.get("mods", {}) is Dictionary else {}
				aplicar_buff(bid, mods, float(e.get("duracao", 0.0)), str(e.get("regra", "refresh")), int(e.get("stacks_max", 1)))
				aplicado["buffs"].append(bid)
			"escudo":
				aplicado["escudo"] = float(aplicado["escudo"]) + _aplicar_escudo(float(e.get("valor", 0.0)), float(e.get("duracao", 0.0)))
			"limpar":
				var lista: Array = e.get("status", [])
				aplicado["limpos"] = _limpar_status(lista)
	return aplicado


func _aplicar_hot(hid: String, tipo: String, por_segundo: float, duracao: float, regra: String) -> void:
	if hots.has(hid) and regra == "refresh":
		hots[hid]["restante"] = duracao
		hots[hid]["por_segundo"] = por_segundo
		hots[hid]["duracao"] = duracao
	elif hots.has(hid) and regra == "maior":
		hots[hid]["por_segundo"] = maxf(float(hots[hid].get("por_segundo", 0.0)), por_segundo)
		hots[hid]["restante"] = maxf(float(hots[hid].get("restante", 0.0)), duracao)
	elif hots.has(hid) and regra == "stack":
		hots[hid]["por_segundo"] = float(hots[hid].get("por_segundo", 0.0)) + por_segundo
		hots[hid]["restante"] = duracao
	else:
		hots[hid] = {"id": hid, "tipo": tipo, "por_segundo": por_segundo, "duracao": duracao, "restante": duracao}
	buff_aplicado.emit(hid, (hots[hid] as Dictionary).duplicate(true))


func _aplicar_cura(valor: float, _feedback: bool) -> float:
	if valor <= 0.0 or not _esta_vivo():
		return 0.0
	var antes := _vida_atual()
	var maximo := _vida_max()
	var p := _jogador()
	if p != null and p.has_method("heal"):
		p.heal(valor)
	elif p != null and "health" in p and "max_health" in p:
		p.health = minf(float(p.max_health), float(p.health) + valor)
	contexto["vida"] = minf(maximo, antes + valor)
	if p != null and "health" in p:
		contexto["vida"] = float(p.health)
		if "max_health" in p:
			contexto["vida_max"] = float(p.max_health)
	return maxf(0.0, _vida_atual() - antes)


func _aplicar_mana(valor: float, _feedback: bool) -> float:
	if valor <= 0.0:
		return 0.0
	var antes := _mana_atual()
	if _usar_adaptadores_mundo():
		var combat := _combat_sys()
		if combat != null and combat.has_method("restaurar_mana"):
			combat.restaurar_mana(valor)
		var mana_sys := _mana_sys(combat)
		if mana_sys != null and mana_sys.has_method("restaurar") and combat == null:
			mana_sys.restaurar(valor)
		var skill := _skill_system()
		if skill != null and skill.has_method("restore_mana"):
			skill.restore_mana(valor)
		elif skill != null and "mana" in skill and "max_mana" in skill:
			skill.mana = minf(float(skill.max_mana), float(skill.mana) + valor)
		if skill != null and "mana" in skill:
			contexto["mana"] = float(skill.mana)
			if "max_mana" in skill:
				contexto["mana_max"] = float(skill.max_mana)
		elif mana_sys != null and "mana" in mana_sys:
			contexto["mana"] = float(mana_sys.mana)
			if "max_mana" in mana_sys:
				contexto["mana_max"] = float(mana_sys.max_mana)
		else:
			contexto["mana"] = minf(_mana_max(), antes + valor)
	else:
		contexto["mana"] = minf(_mana_max(), antes + valor)
	return maxf(0.0, _mana_atual() - antes)


func _aplicar_escudo(valor: float, duracao: float) -> float:
	var p := _jogador()
	if p != null and p.has_method("add_shield"):
		p.add_shield(valor, duracao)
	contexto["escudo"] = maxf(float(contexto.get("escudo", 0.0)), valor)
	return valor


func _limpar_status(lista: Array) -> Array:
	var atuais := _debuffs_atuais()
	var limpos: Array = []
	var todos := lista.has("*")
	for id in atuais.keys():
		if todos or lista.has(str(id)):
			limpos.append(str(id))
			debuffs.erase(id)
	var p := _jogador()
	if p != null:
		if p.has_method("limpar_debuffs") and todos:
			p.limpar_debuffs()
		elif p.has_method("limpar_debuff"):
			for sid in limpos:
				p.limpar_debuff(sid)
		if "debuffs" in p and p.debuffs is Dictionary:
			for sid in limpos:
				p.debuffs.erase(sid)
	var combat := _combat_sys()
	if combat != null and combat.has_method("limpar_debuffs") and todos:
		combat.limpar_debuffs()
	return limpos


func _iniciar_cooldowns(cid: String, def: Dictionary) -> void:
	var grupo := str(def.get("grupo_cooldown", ""))
	var grupos: Variant = catalogo.get("grupos_cooldown", {})
	var dur_grupo := 0.0
	if grupo != "" and grupos is Dictionary:
		dur_grupo = float(grupos.get(grupo, 0.0))
	var dur_item := float(def.get("cooldown", dur_grupo))
	if dur_item > 0.0:
		cd_item[cid] = dur_item
		cooldown_iniciado.emit(cid, grupo, dur_item)
	if grupo != "" and dur_grupo > 0.0:
		cd_grupo[grupo] = dur_grupo
		if dur_item <= 0.0:
			cooldown_iniciado.emit(cid, grupo, dur_grupo)


func _registrar_uso_fase(def: Dictionary) -> void:
	usos_fase_total += 1
	var g := str(def.get("grupo_limite", def.get("categoria", "")))
	if g != "":
		usos_fase[g] = int(usos_fase.get(g, 0)) + 1


# ---------------------------------------------------------------- estoque interno

func _consumir_unidade(cid: String) -> float:
	var valor_override := -1.0
	if int(estoque.get(cid, 0)) > 0:
		estoque[cid] = int(estoque[cid]) - 1
		if int(estoque[cid]) <= 0:
			estoque.erase(cid)
		estoque_alterado.emit(cid, contar(cid))
		return valor_override
	if usar_inventario_save:
		valor_override = _remover_do_inventario(cid)
	estoque_alterado.emit(cid, contar(cid))
	return valor_override


func _contar_inventario(cid: String) -> int:
	var inv := _inv()
	var n := 0
	for it in inv:
		if it is Dictionary and _id_de_item_inventario(it) == cid:
			n += 1
	return n


func _remover_do_inventario(cid: String) -> float:
	var save := _save()
	if save == null:
		return -1.0
	var inv := _inv()
	for i in inv.size():
		if inv[i] is Dictionary and _id_de_item_inventario(inv[i]) == cid:
			var valor := float(inv[i].get("valor", -1.0))
			inv.remove_at(i)
			save.save_data["inv"] = inv
			return valor
	return -1.0


func _id_de_item_inventario(entrada: Dictionary) -> String:
	if entrada.has("id"):
		var cid := resolver_id(str(entrada.get("id")))
		if itens.has(cid):
			return cid
	var efeito := str(entrada.get("efeito", ""))
	if efeito != "":
		var cid2 := resolver_id(efeito)
		if itens.has(cid2):
			return cid2
	var nome := str(entrada.get("nome", ""))
	if nome != "":
		var cid3 := resolver_id(nome)
		if itens.has(cid3):
			return cid3
	return ""


func _eh_pocao_legada(cid: String) -> bool:
	return cid == "pocao_vida" or cid == "pocao_mana"


func _anexar_inventario_legado(cid: String) -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	var def: Dictionary = itens.get(cid, {})
	var efeito := "cura" if cid == "pocao_vida" else "energia"
	var valor := 50 if cid == "pocao_vida" else 30
	var efeitos: Array = def.get("efeitos", [])
	if not efeitos.is_empty() and efeitos[0] is Dictionary:
		valor = int(efeitos[0].get("valor", valor))
	save.save_data.inv.append({
		"nome": str(def.get("nome", cid)),
		"tipo": "consumivel",
		"efeito": efeito,
		"valor": valor,
		"forge": 0,
		"id": cid,
	})


# ---------------------------------------------------------------- estado / adaptadores

func _esta_vivo() -> bool:
	var p := _jogador()
	if p != null and "is_dead" in p:
		return not bool(p.is_dead)
	return bool(contexto.get("vivo", true))


func _esta_em_combate() -> bool:
	if em_combate_forcado == 0:
		return false
	if em_combate_forcado == 1:
		return true
	if _jogador() != null:
		return true
	return bool(contexto.get("em_combate", false))


func _vida_atual() -> float:
	var p := _jogador()
	if p != null and "health" in p:
		return float(p.health)
	return float(contexto.get("vida", 0.0))


func _vida_max() -> float:
	var p := _jogador()
	if p != null and "max_health" in p:
		return float(p.max_health)
	return float(contexto.get("vida_max", 100.0))


func _mana_atual() -> float:
	if _usar_adaptadores_mundo():
		var skill := _skill_system()
		if skill != null and "mana" in skill:
			return float(skill.mana)
		var combat := _combat_sys()
		var mana_sys := _mana_sys(combat)
		if mana_sys != null and "mana" in mana_sys:
			return float(mana_sys.mana)
	return float(contexto.get("mana", 0.0))


func _mana_max() -> float:
	if _usar_adaptadores_mundo():
		var skill := _skill_system()
		if skill != null and "max_mana" in skill:
			return float(skill.max_mana)
		var combat := _combat_sys()
		var mana_sys := _mana_sys(combat)
		if mana_sys != null and "max_mana" in mana_sys:
			return float(mana_sys.max_mana)
	return float(contexto.get("mana_max", 100.0))


func _usar_adaptadores_mundo() -> bool:
	return _jogador() != null


func _modo_atual() -> String:
	if modo_forcado != "":
		return _alias_modo(modo_forcado)
	var mm := _no_autoload("ModeManager")
	if mm != null:
		if mm.has_method("modo_atual"):
			return _alias_modo(str(mm.modo_atual()))
		if "modo_atual" in mm:
			return _alias_modo(str(mm.modo_atual))
		if mm.has_method("get_current_mode"):
			return _alias_modo(str(mm.get_current_mode()))
	var flow := _no_autoload("GameFlow")
	if flow != null and "endless_mode" in flow and bool(flow.endless_mode):
		return "sobrevivencia"
	return _alias_modo(str(contexto.get("modo", "campanha")))


func _alias_modo(modo: String) -> String:
	var restr: Variant = catalogo.get("restricoes_modo", {})
	if restr is Dictionary and restr.has(modo) and restr[modo] is Dictionary and restr[modo].has("alias_de"):
		return str(restr[modo]["alias_de"])
	return modo


func _restricao_modo(modo: String) -> Dictionary:
	var restr: Variant = catalogo.get("restricoes_modo", {})
	if restr is Dictionary and restr.has(modo) and restr[modo] is Dictionary:
		return restr[modo]
	return {}


func _limite_fase_global(restr: Dictionary) -> int:
	if restr.has("limite_fase_global"):
		return int(restr["limite_fase_global"])
	var lim: Variant = catalogo.get("limites_fase", {})
	if lim is Dictionary and lim.has("global"):
		return int(lim["global"])
	return -1


func _limite_fase_grupo(grupo: String, restr: Dictionary) -> int:
	if grupo == "":
		return -1
	var loc: Variant = restr.get("limites_fase", {})
	if loc is Dictionary and loc.has(grupo):
		return int(loc[grupo])
	var lim: Variant = catalogo.get("limites_fase", {})
	if lim is Dictionary and lim.has(grupo):
		return int(lim[grupo])
	return -1


func _debuffs_atuais() -> Dictionary:
	var out := debuffs.duplicate(true)
	var p := _jogador()
	if p != null and "debuffs" in p and p.debuffs is Dictionary:
		for k in p.debuffs:
			out[str(k)] = p.debuffs[k]
	return out


func _jogador() -> Node:
	if jogador != null and is_instance_valid(jogador):
		return jogador
	if is_inside_tree():
		var ps := get_tree().get_nodes_in_group("player")
		if not ps.is_empty():
			return ps[0]
	return null


func _skill_system() -> Node:
	return _no_autoload("SkillSystem")


func _combat_sys() -> Node:
	var p := _jogador()
	if p != null and ResourceLoader.exists("res://scripts/systems/CombatSys.gd"):
		var scr: Variant = load("res://scripts/systems/CombatSys.gd")
		if scr != null and scr.has_method("atual"):
			var c: Variant = scr.atual(p)
			if c is Node:
				return c
	if is_inside_tree():
		var nos := get_tree().get_nodes_in_group("combat_sys")
		if not nos.is_empty():
			return nos[0]
	return _no_autoload("CombatSys")


func _mana_sys(combat: Node) -> Node:
	if combat != null and "mana" in combat and combat.mana != null:
		return combat.mana
	return _no_autoload("ManaSys")


func _no_autoload(nome: String) -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/%s" % nome)
	if Engine.get_main_loop() is SceneTree:
		return (Engine.get_main_loop() as SceneTree).root.get_node_or_null(nome)
	return null


func _save() -> Node:
	return _no_autoload("SaveManager")


func _inv() -> Array:
	var save := _save()
	if save == null:
		return []
	var inv: Variant = save.save_data.get("inv", [])
	return inv if inv is Array else []


func _espelhar_buff(id: String) -> void:
	if not espelhar_buffs_autoload:
		return
	var bmgr := _no_autoload("Buffs")
	if bmgr == null or not buffs.has(id):
		return
	var b: Dictionary = buffs[id]
	var mods: Dictionary = b.get("mods", {})
	var restante := float(b.get("restante", 0.0))
	var stacks := maxi(1, int(b.get("stacks", 1)))
	if bmgr.has_method("add_buff"):
		var mapped := {}
		for stat in mods:
			mapped[_stat_buffs(str(stat))] = float(mods[stat]) * float(stacks)
		bmgr.add_buff("consumivel:%s" % id, restante, mapped)
	elif bmgr.has_method("apply"):
		for stat in mods:
			bmgr.apply("consumivel:%s:%s" % [id, str(stat)], _stat_buffs(str(stat)), float(mods[stat]) * float(stacks), restante)


func _remover_espelho_buff(id: String) -> void:
	var bmgr := _no_autoload("Buffs")
	if bmgr == null:
		return
	if bmgr.has_method("remove"):
		bmgr.remove("consumivel:%s" % id)
		bmgr.remove("consumivel:%s:atk" % id)


func _aplicar_defesa_jogador(id: String) -> void:
	if not buffs.has(id):
		return
	var mods: Dictionary = buffs[id].get("mods", {})
	if not mods.has("def"):
		return
	var p := _jogador()
	if p != null and p.has_method("add_defense_buff"):
		p.add_defense_buff(float(mods["def"]) * float(buffs[id].get("stacks", 1)), float(buffs[id].get("restante", 0.0)))


func _stat_buffs(stat: String) -> String:
	if stat == "vel":
		return "speed"
	return stat


func _peso_mods(mods: Variant) -> float:
	if not (mods is Dictionary):
		return 0.0
	var s := 0.0
	for k in mods:
		s += absf(float(mods[k]))
	return s


func _feedback_uso(cid: String, aplicado: Dictionary) -> void:
	var p := _jogador()
	var fb := _no_autoload("FeedbackService")
	if fb != null and p is Node3D:
		if float(aplicado.get("cura", 0.0)) >= 1.0 and fb.has_method("show_heal"):
			fb.show_heal(p as Node3D, float(aplicado["cura"]))
		if float(aplicado.get("mana", 0.0)) >= 1.0 and fb.has_method("show_mana"):
			fb.show_mana(p as Node3D, float(aplicado["mana"]))
	var audio := _no_autoload("Audio")
	if audio != null and audio.has_method("play_sfx"):
		audio.play_sfx("potion")


func _persistir_se_preciso() -> void:
	if persistir_no_save and not _carregando:
		persistir_no_save_agora()


func _ler_json(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		push_warning("ConsumivelManager: arquivo não encontrado: " + caminho)
		return {}
	var file := FileAccess.open(caminho, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("ConsumivelManager: JSON inválido: " + caminho)
		return {}
	return json.data


func _exit_tree() -> void:
	if _singleton == self:
		_singleton = null
