extends RefCounted
## Fachada de UI dos sistemas avançados de item.
## Lê data/*.json e chama ForgeSys / InventorySys / SaveManager / EvolutionSystem
## quando o método existe. Se a API ainda não existe, devolve um preview e um TODO
## claro — sem gravar mudanças permanentes no save.

const BLESSING_PATH := "res://data/blessing.json"
const MATERIALS_PATH := "res://data/materials.json"
const GEMS_PATH := "res://data/gems.json"
const GEM_VARIANTS_PATH := "res://data/gem_variants.json"
const STATS_PATH := "res://data/stats_reference.json"
const ITEMS_PATH := "res://data/items.json"
const ADVANCED_PATH := "res://data/itens_avancados.json"
const EVOLUTION_SCRIPT := "res://scripts/systems/EvolutionSystem.gd"

const GEM_IDS: Array[String] = ["dragao", "fenix", "tartaruga", "furia"]
const SPIRIT_ATTRS: Array[String] = ["atk", "def", "vida", "vel"]

## Referência v99 usada só quando data/itens_avancados.json ainda não está no branch.
## Quando o arquivo existir, ele substitui esta tabela.
const PD_FALLBACK := {
	"campo": "pd",
	"max": 5,
	"material": "pedra_encaixada",
	"bonus_por_nivel": 0.04,
	"niveis": {
		"1": {"chance": 0.90, "pedras": 1, "ouro": 80},
		"2": {"chance": 0.75, "pedras": 2, "ouro": 160},
		"3": {"chance": 0.60, "pedras": 3, "ouro": 240},
		"4": {"chance": 0.45, "pedras": 4, "ouro": 320},
		"5": {"chance": 0.30, "pedras": 5, "ouro": 400},
	},
}

var host: Node = null


func bind(node: Node) -> void:
	host = node


func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func advanced_tables() -> Dictionary:
	return load_json(ADVANCED_PATH)


func blessing_table() -> Dictionary:
	return load_json(BLESSING_PATH)


func materials_table() -> Dictionary:
	var gd := _autoload("GameData")
	if gd != null and gd.get("materials") is Dictionary and not (gd.materials as Dictionary).is_empty():
		return gd.materials
	return load_json(MATERIALS_PATH)


func gems_table() -> Dictionary:
	var inv := _autoload("InventorySys")
	if inv != null and inv.has_method("gem_catalog"):
		var cat: Variant = inv.gem_catalog()
		if cat is Dictionary and not (cat as Dictionary).is_empty():
			return cat
	return load_json(GEMS_PATH)


func gem_variants() -> Dictionary:
	return load_json(GEM_VARIANTS_PATH)


func stats_table() -> Dictionary:
	return load_json(STATS_PATH)


func items_table() -> Dictionary:
	var gd := _autoload("GameData")
	if gd != null and gd.get("items") is Dictionary and not (gd.items as Dictionary).is_empty():
		return gd.items
	return load_json(ITEMS_PATH)


func save_data() -> Dictionary:
	var save := _autoload("SaveManager")
	if save == null:
		return {}
	var sd: Variant = save.get("save_data")
	return sd if sd is Dictionary else {}


func gold() -> int:
	return int(save_data().get("ouro", 0))


func jade() -> int:
	var sd := save_data()
	if sd.has("jade"):
		return maxi(0, int(sd.get("jade", 0)))
	return mat_count("jade")


func mat_count(key: String) -> int:
	var forge := _autoload("ForgeSys")
	if forge != null and forge.has_method("get_mat_count"):
		return int(forge.get_mat_count(key))
	if forge != null and forge.has_method("get_material_count"):
		return int(forge.get_material_count(key))
	var mats: Variant = save_data().get("mat", {})
	if not (mats is Dictionary):
		return 0
	if key == "pedra" or key == "pedra_1":
		if (mats as Dictionary).has("pedra"):
			return maxi(0, int(mats.get("pedra", 0)))
		return maxi(0, int(mats.get("pedra_1", 0)))
	return maxi(0, int((mats as Dictionary).get(key, 0)))


func gem_count(gem_id: String) -> int:
	var forge := _autoload("ForgeSys")
	if forge != null and forge.has_method("gem_count"):
		return int(forge.gem_count(gem_id))
	if forge != null and forge.has_method("get_gem_count"):
		return int(forge.get_gem_count(gem_id))
	var bag: Variant = save_data().get("gem", {})
	if bag is Dictionary:
		return maxi(0, int((bag as Dictionary).get(gem_id, 0)))
	return 0


func inventory() -> Array:
	# Lê o save direto para não reescrever raridades como "divino" via ItemData.
	var bag: Variant = save_data().get("inv", [])
	return bag if bag is Array else []


func item_at(index: int) -> Dictionary:
	var inv := inventory()
	if index < 0 or index >= inv.size() or not (inv[index] is Dictionary):
		return {}
	return inv[index]


func selected_index() -> int:
	var inv := _autoload("InventorySys")
	if inv != null:
		return int(inv.get("selected_index"))
	return -1


func select_item(index: int) -> void:
	var inv := _autoload("InventorySys")
	if inv != null and inv.has_method("select"):
		inv.select(index)


func is_equipment(item: Dictionary) -> bool:
	return str(item.get("slot", "")) != ""


func quality_level(item: Dictionary) -> int:
	var q: Variant = item.get("qualidade", 0)
	if q is int or q is float:
		return maxi(0, int(q))
	return maxi(0, int(item.get("qualidade_nivel", 0)))


func spirit_level(item: Dictionary, attr: String) -> int:
	var spirit: Variant = item.get("espiritual", {})
	var from_dict := 0
	if spirit is Dictionary:
		from_dict = int((spirit as Dictionary).get(attr, 0))
	var from_legacy := int(item.get("esp_" + attr, 0))
	var from_refino := 0
	if item.get("refino", null) is Dictionary:
		from_refino = int((item["refino"] as Dictionary).get(attr, 0))
	return maxi(from_dict, maxi(from_legacy, from_refino))


func material_name(key: String) -> String:
	var mats := materials_table()
	if mats.get("outros", null) is Dictionary and (mats["outros"] as Dictionary).get(key, null) is Dictionary:
		return str((mats["outros"][key] as Dictionary).get("nome", key))
	if mats.get("materiais", null) is Dictionary and (mats["materiais"] as Dictionary).get(key, null) is Dictionary:
		return str((mats["materiais"][key] as Dictionary).get("nome", key))
	var forge := _autoload("ForgeSys")
	if forge != null and forge.get("MAT_NAMES") is Dictionary:
		return str((forge.MAT_NAMES as Dictionary).get(key, key))
	if key == "pedra_encaixada":
		return "Pedra Encaixada"
	return key


func gem_name(gem_id: String) -> String:
	var cat := gems_table()
	if cat.get(gem_id, null) is Dictionary:
		return str((cat[gem_id] as Dictionary).get("nome", gem_id))
	var variants := gem_variants()
	if variants.get(gem_id, null) is Dictionary:
		return str((variants[gem_id] as Dictionary).get("nome", gem_id))
	var forge := _autoload("ForgeSys")
	if forge != null and forge.has_method("gem_display_name"):
		return str(forge.gem_display_name(gem_id))
	return gem_id


func gem_bonus_text(gem_id: String) -> String:
	var cat := gems_table()
	if cat.get(gem_id, null) is Dictionary:
		var g: Dictionary = cat[gem_id]
		return "%s +%.0f%%" % [str(g.get("descricao", g.get("tipo", "bônus"))), float(g.get("bonus", 0.0)) * 100.0]
	var variants := gem_variants()
	if variants.get(gem_id, null) is Dictionary:
		return "bônus %.0f%%" % (float((variants[gem_id] as Dictionary).get("bonus", 0.0)) * 100.0)
	return ""


func header_text() -> String:
	return "Ouro: %d   Jade: %d   Selo: %d   Frag: %d   Essência: %d   Pérola: %d   Pedra Encaixada: %d" % [
		gold(), jade(), mat_count("selo"), mat_count("frag"), mat_count("essencia"), mat_count("perola"), mat_count("pedra_encaixada")
	]


func preview_pd(item: Dictionary) -> Dictionary:
	var current := maxi(0, int(item.get("pd", 0)))
	var tables := advanced_tables()
	var sec: Dictionary = tables.get("pedra_encaixada", {}) if tables.get("pedra_encaixada", {}) is Dictionary else {}
	var used_fallback := false
	if sec.is_empty():
		sec = PD_FALLBACK.duplicate(true)
		used_fallback = true
	var forge := _autoload("ForgeSys")
	var live := forge != null and forge.has_method("upgrade_pd")
	var pmax := int(sec.get("max", 5))
	var bonus := float(sec.get("bonus_por_nivel", 0.04))
	var mat_id := str(sec.get("material", "pedra_encaixada"))
	var at_max := current >= pmax
	var nxt := current if at_max else current + 1
	var row: Dictionary = {}
	if sec.get("niveis", null) is Dictionary:
		var raw_row: Variant = (sec["niveis"] as Dictionary).get(str(nxt), {})
		if raw_row is Dictionary:
			row = raw_row
	var chance := float(row.get("chance", 0.0))
	if forge != null and forge.has_method("pd_chance_for") and not item.is_empty():
		chance = float(forge.pd_chance_for(item))
	var need_stones := int(row.get("pedras", 0))
	var need_gold := int(row.get("ouro", 0))
	var costs := [
		_cost_line(material_name(mat_id), need_stones, mat_count(mat_id)),
		_cost_line("Ouro", need_gold, gold()),
	]
	var can := live and not item.is_empty() and is_equipment(item) and not at_max and mat_count(mat_id) >= need_stones and gold() >= need_gold
	var reason := "Pronto para encaixar."
	if item.is_empty() or not is_equipment(item):
		reason = "Selecione um equipamento."
		can = false
	elif at_max:
		reason = "Pedra Encaixada máxima (%d)." % pmax
		can = false
	elif not live:
		reason = "Preview: ForgeSys.upgrade_pd ainda não existe neste branch."
		can = false
	elif mat_count(mat_id) < need_stones or gold() < need_gold:
		reason = "Recursos insuficientes."
		can = false
	return {
		"id": "pd",
		"atual": "Pedra Encaixada %d / %d" % [current, pmax],
		"previsto": "Pedra Encaixada %d  ·  todos os stats × %.2f" % [nxt, 1.0 + bonus * float(nxt)],
		"efeito": "Cada nível multiplica todos os stats em +%.0f%%. Falha consome recursos e não reduz o nível." % (bonus * 100.0),
		"custos": costs,
		"chance": chance,
		"tem_chance": not at_max and chance > 0.0,
		"pode": can,
		"motivo": reason,
		"executa": live,
		"todo": "" if live else "TODO: implementar ForgeSys.upgrade_pd(item_index).",
		"fonte": "referência v99 (data/itens_avancados.json ausente neste branch)" if used_fallback else "data/itens_avancados.json",
		"maximo": at_max,
	}


func preview_bless(item: Dictionary) -> Dictionary:
	var bless := blessing_table()
	var tables := advanced_tables()
	var sec: Dictionary = tables.get("bencao", {}) if tables.get("bencao", {}) is Dictionary else {}
	var current := maxi(0, int(item.get("bencao", item.get("bless", 0))))
	var bmax := int(sec.get("max", bless.get("max_nivel", 10)))
	var per := float(sec.get("bonus_def_vida_por_nivel", bless.get("reducao_por_nivel", 0.02)))
	var forge := _autoload("ForgeSys")
	var live := forge != null and (forge.has_method("bless_item") or forge.has_method("bless"))
	var at_max := current >= bmax
	var nxt := current if at_max else current + 1
	var need_selo := 1
	var need_gold := 200
	if bless.get("custo", null) is Dictionary:
		need_selo = int((bless["custo"] as Dictionary).get("selo", need_selo))
		need_gold = int((bless["custo"] as Dictionary).get("ouro", need_gold))
	if sec.get("niveis", null) is Dictionary and not at_max:
		var row: Variant = (sec["niveis"] as Dictionary).get(str(nxt), {})
		if row is Dictionary:
			need_selo = int((row as Dictionary).get("selo", need_selo))
			need_gold = int((row as Dictionary).get("ouro", need_gold))
	var costs := [
		_cost_line(material_name("selo"), need_selo, mat_count("selo")),
		_cost_line("Ouro", need_gold, gold()),
	]
	var can := live and not item.is_empty() and is_equipment(item) and not at_max and mat_count("selo") >= need_selo and gold() >= need_gold
	var reason := "Pronto para abençoar."
	if item.is_empty() or not is_equipment(item):
		reason = "Selecione um equipamento."
		can = false
	elif at_max:
		reason = "Bênção máxima (%d)." % bmax
		can = false
	elif not live:
		reason = "Preview: ForgeSys.bless_item ainda não existe neste branch."
		can = false
	elif mat_count("selo") < need_selo or gold() < need_gold:
		reason = "Recursos insuficientes."
		can = false
	var fonte := "data/blessing.json"
	if not sec.is_empty():
		fonte = "data/blessing.json + data/itens_avancados.json"
	return {
		"id": "bencao",
		"atual": "Bênção %d / %d" % [current, bmax],
		"previsto": "Bênção %d  ·  DEF e Vida +%.0f%%" % [nxt, per * float(nxt) * 100.0],
		"efeito": "Cada nível aplica %.0f%% em DEF e Vida (data/blessing.json: reducao_por_nivel)." % (per * 100.0),
		"custos": costs,
		"chance": 1.0,
		"tem_chance": false,
		"pode": can,
		"motivo": reason,
		"executa": live,
		"todo": "" if live else "TODO: implementar ForgeSys.bless_item(item_index).",
		"fonte": fonte,
		"maximo": at_max,
	}


func preview_polish(item: Dictionary) -> Dictionary:
	var tables := advanced_tables()
	var sec: Dictionary = tables.get("polimento", {}) if tables.get("polimento", {}) is Dictionary else {}
	var stats := stats_table()
	var current := quality_level(item)
	var qmax := int(sec.get("max", 5))
	var bonus := float(sec.get("bonus_por_nivel", stats.get("qualidade_bonus", 0.05)))
	var forge := _autoload("ForgeSys")
	var live := forge != null and (forge.has_method("polish_item") or forge.has_method("upgrade_quality"))
	var at_max := current >= qmax
	var nxt := current if at_max else current + 1
	var need_frag := 2
	var need_jade := 0
	var need_gold := 0
	var mats := materials_table()
	if mats.has("custo_qualidade_frag"):
		need_frag = int(mats.get("custo_qualidade_frag", 2))
	if mats.get("materiais", null) is Dictionary and (mats["materiais"] as Dictionary).get("frag", null) is Dictionary:
		need_frag = int((mats["materiais"]["frag"] as Dictionary).get("custo_qualidade", need_frag))
	if sec.get("niveis", null) is Dictionary and not at_max:
		var row: Variant = (sec["niveis"] as Dictionary).get(str(nxt), {})
		if row is Dictionary:
			need_frag = int((row as Dictionary).get("frag", need_frag))
			need_jade = int((row as Dictionary).get("jade", 0))
			need_gold = int((row as Dictionary).get("ouro", 0))
	elif live and forge.has_method("upgrade_quality") and not forge.has_method("polish_item"):
		# API atual do branch: 2 Fragmentos, sem Jade/Ouro.
		need_frag = 2
		need_jade = 0
		need_gold = 0
	var costs: Array = [_cost_line(material_name("frag"), need_frag, mat_count("frag"))]
	if need_jade > 0:
		costs.append(_cost_line("Jade", need_jade, jade()))
	if need_gold > 0:
		costs.append(_cost_line("Ouro", need_gold, gold()))
	var can := live and not item.is_empty() and is_equipment(item) and not at_max and mat_count("frag") >= need_frag and jade() >= need_jade and gold() >= need_gold
	var reason := "Pronto para polir."
	if item.is_empty() or not is_equipment(item):
		reason = "Selecione um equipamento."
		can = false
	elif at_max:
		reason = "Qualidade máxima (%d)." % qmax
		can = false
	elif not live:
		reason = "Preview: ForgeSys.upgrade_quality ainda não existe."
		can = false
	elif mat_count("frag") < need_frag or jade() < need_jade or gold() < need_gold:
		reason = "Recursos insuficientes."
		can = false
	var fonte := "ForgeSys.upgrade_quality + data/stats_reference.json"
	if not sec.is_empty():
		fonte = "data/itens_avancados.json"
	return {
		"id": "polimento",
		"atual": "Qualidade %d / %d" % [current, qmax],
		"previsto": "Qualidade %d  ·  stats × %.2f" % [nxt, 1.0 + bonus * float(nxt)],
		"efeito": "Bônus de qualidade: +%.0f%% por nível (%s)." % [bonus * 100.0, "itens_avancados" if not sec.is_empty() else "stats_reference.qualidade_bonus"],
		"custos": costs,
		"chance": 1.0,
		"tem_chance": false,
		"pode": can,
		"motivo": reason,
		"executa": live,
		"todo": "" if live else "TODO: implementar ForgeSys.upgrade_quality / polish_item.",
		"fonte": fonte,
		"maximo": at_max,
	}


func preview_spirit(item: Dictionary, attr: String) -> Dictionary:
	var tables := advanced_tables()
	var sec: Dictionary = tables.get("espiritual", {}) if tables.get("espiritual", {}) is Dictionary else {}
	var mats := materials_table()
	if sec.is_empty() and mats.get("espiritual", null) is Dictionary:
		sec = mats["espiritual"]
	var forge := _autoload("ForgeSys")
	var live := forge != null and forge.has_method("forge_spiritual")
	var smax := int(sec.get("max", 10))
	if live and sec.is_empty():
		# ForgeSys deste branch recusa a partir de +10.
		smax = 10
	var current := spirit_level(item, attr)
	var at_max := current >= smax
	var nxt := current if at_max else current + 1
	var need_ess := int(sec.get("custo_essencia", 1))
	var gold_base := int(sec.get("ouro_base", 50))
	var gold_step := int(sec.get("ouro_por_nivel", 30))
	var need_gold := gold_base + gold_step * current
	var flat := int(sec.get("flat_por_nivel", 1))
	var costs := [
		_cost_line(material_name("essencia"), need_ess, mat_count("essencia")),
		_cost_line("Ouro", need_gold, gold()),
	]
	var can := live and not item.is_empty() and is_equipment(item) and not at_max and mat_count("essencia") >= need_ess and gold() >= need_gold
	var reason := "Pronto para refinar %s." % attr.to_upper()
	if item.is_empty() or not is_equipment(item):
		reason = "Selecione um equipamento."
		can = false
	elif at_max:
		reason = "Refino espiritual máximo (%d)." % smax
		can = false
	elif not live:
		reason = "Preview: ForgeSys.forge_spiritual indisponível."
		can = false
	elif mat_count("essencia") < need_ess or gold() < need_gold:
		reason = "Recursos insuficientes."
		can = false
	return {
		"id": "espiritual",
		"atual": "%s espiritual %d / %d" % [attr.to_upper(), current, smax],
		"previsto": "%s espiritual %d  ·  +%d flat" % [attr.to_upper(), nxt, flat],
		"efeito": "Custo: %d Essência + ouro (%d + nível×%d). Atributos: %s." % [need_ess, gold_base, gold_step, ", ".join(SPIRIT_ATTRS)],
		"custos": costs,
		"chance": 1.0,
		"tem_chance": false,
		"pode": can,
		"motivo": reason,
		"executa": live,
		"todo": "" if live else "TODO: implementar ForgeSys.forge_spiritual(item_index, attribute).",
		"fonte": "ForgeSys.forge_spiritual" if sec.is_empty() else "data/itens_avancados.json + ForgeSys.forge_spiritual",
		"maximo": at_max,
		"attr": attr,
	}


func preview_compose(item: Dictionary) -> Dictionary:
	var mats := materials_table()
	var stats := stats_table()
	var current := maxi(0, int(item.get("forge", 0)))
	var compose_bonus := float(stats.get("compose_bonus", 0.01))
	var perola_uso := "Forja avançada / +13+"
	if mats.get("outros", null) is Dictionary and (mats["outros"] as Dictionary).get("perola", null) is Dictionary:
		perola_uso = str((mats["outros"]["perola"] as Dictionary).get("uso", perola_uso))
	var forge := _autoload("ForgeSys")
	var live := forge != null and (forge.has_method("compose") or forge.has_method("compose_item") or forge.has_method("forge_compose"))
	var at_max := current >= 20
	var nxt := current if at_max else mini(current + 1, 20)
	var ready_base := current >= 12
	var costs := [
		_cost_line(material_name("perola"), 0, mat_count("perola")),
	]
	var reason := "Preview: não há API de Compose +13 a +20."
	if item.is_empty() or not is_equipment(item):
		reason = "Selecione um equipamento."
	elif current < 12:
		reason = "Compose começa depois do +12. Este item está +%d." % current
	elif at_max:
		reason = "Compose máximo +20."
	elif live:
		reason = "Pronto para compose."
	var can := live and ready_base and not at_max and not item.is_empty() and is_equipment(item)
	return {
		"id": "compose",
		"atual": "Refino +%d" % current,
		"previsto": "Refino +%d" % nxt if ready_base or current >= 12 else "Disponível a partir de +12",
		"efeito": "Pérola do Dragão: %s. Bônus de compose do equipamento: %.0f%% por ponto de plus (data/stats_reference.json). A forja atual para em +12." % [perola_uso, compose_bonus * 100.0],
		"custos": costs,
		"chance": 0.0,
		"tem_chance": false,
		"pode": can,
		"motivo": reason,
		"executa": live,
		"todo": "" if live else "TODO: implementar ForgeSys.compose / compose_item para +13..+20. A tabela de custo por nível não está em data/*.json deste branch.",
		"fonte": "data/materials.json + data/stats_reference.json + ForgeSys.MAX_FORGE",
		"maximo": at_max,
		"custo_indefinido": true,
	}


func rarity_chain() -> Array[Dictionary]:
	var items := items_table()
	var out: Array[Dictionary] = []
	if items.get("raridades", null) is Dictionary:
		var rar: Dictionary = items["raridades"]
		var keys: Array = rar.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
		for k in keys:
			if rar[k] is Dictionary:
				out.append(rar[k])
	return out


func next_rarity(current: String) -> Dictionary:
	var chain := rarity_chain()
	var key := current.strip_edges().to_lower()
	for i in chain.size():
		var row: Dictionary = chain[i]
		var aliases: Array = row.get("aliases", [])
		var rid := str(row.get("id", "")).to_lower()
		if key == rid or aliases.has(key) or aliases.has(current):
			if i + 1 < chain.size():
				return chain[i + 1]
			return {}
	return {}


func preview_evolve(item: Dictionary) -> Dictionary:
	var current := str(item.get("raridade", item.get("qualidade", "comum")))
	if current.is_valid_int():
		current = "comum"
	var forge_lv := int(item.get("forge", 0))
	var evo := _evolution_node()
	var live := evo != null and evo.has_method("evolve_item")
	var can_rule := false
	if evo != null and evo.has_method("can_evolve") and not item.is_empty():
		can_rule = bool(evo.can_evolve(item))
	else:
		can_rule = current.to_lower() == "divino" and forge_lv >= 12
	var nxt := next_rarity(current)
	var predicted := "Transcendente" if can_rule else "Sem evolução para este item"
	var mult_now := ""
	var mult_next := ""
	if can_rule and not nxt.is_empty():
		predicted = str(nxt.get("nome", nxt.get("id", predicted)))
		mult_next = "mult_evo %.2f" % float(nxt.get("mult_evo", 0.0))
	elif can_rule:
		predicted = "Transcendente"
	for row in rarity_chain():
		if str(row.get("id", "")).to_lower() == current.to_lower():
			mult_now = "mult_evo %.2f" % float(row.get("mult_evo", 0.0))
	var need_ess := 1
	var costs := [_cost_line(material_name("essencia"), need_ess, mat_count("essencia"))]
	var can := live and can_rule and mat_count("essencia") >= need_ess
	var reason := "Pronto para evoluir."
	if item.is_empty() or not is_equipment(item):
		reason = "Selecione um equipamento."
		can = false
	elif not can_rule:
		reason = "EvolutionSystem exige raridade divino e refino +12."
		can = false
	elif mat_count("essencia") < need_ess:
		reason = "Essência Celestial insuficiente."
		can = false
	elif not live:
		reason = "Preview: EvolutionSystem.evolve_item indisponível."
		can = false
	var efeito := "Regra atual: item divino com +12 consome 1 Essência Celestial e vira transcendente."
	if not rarity_chain().is_empty():
		efeito += " Cadeia de raridade lida de data/items.json."
	return {
		"id": "evolucao",
		"atual": "Raridade %s%s  ·  +%d" % [current.capitalize(), ("  ·  " + mult_now) if mult_now != "" else "", forge_lv],
		"previsto": "%s%s" % [predicted, ("  ·  " + mult_next) if mult_next != "" else ""],
		"efeito": efeito,
		"custos": costs,
		"chance": 1.0,
		"tem_chance": false,
		"pode": can,
		"motivo": reason,
		"executa": live,
		"todo": "" if live else "TODO: expor EvolutionSystem.evolve_item.",
		"fonte": "scripts/systems/EvolutionSystem.gd + data/materials.json",
		"maximo": current.to_lower() == "transcendente" or bool(item.get("evoluido", false)),
	}


func gem_fuse_need() -> int:
	var gems := load_json(GEMS_PATH)
	if gems.get("fusao", null) is Dictionary:
		return maxi(1, int((gems["fusao"] as Dictionary).get("quantidade", 3)))
	var tables := advanced_tables()
	if tables.get("gemas", null) is Dictionary:
		return maxi(1, int((tables["gemas"] as Dictionary).get("fusao_quantidade", 3)))
	return 0


func gem_grade_max() -> int:
	var gems := load_json(GEMS_PATH)
	if gems.get("fusao", null) is Dictionary:
		return maxi(1, int((gems["fusao"] as Dictionary).get("grau_max", 5)))
	var tables := advanced_tables()
	if tables.get("gemas", null) is Dictionary:
		return maxi(1, int((tables["gemas"] as Dictionary).get("grau_max", 5)))
	if not gem_variants().is_empty():
		return 2
	return 1


func parse_gem(raw: String) -> Dictionary:
	var key := raw.strip_edges().to_lower()
	for gid in GEM_IDS:
		if key == gid or key == gid + "_1":
			return {"id": gid, "grau": 1, "key": gid}
		if key == gid + "_maior" or key == gid + "_2":
			return {"id": gid, "grau": 2, "key": gid + "_maior"}
		for g in range(3, 6):
			if key == "%s_%d" % [gid, g]:
				return {"id": gid, "grau": g, "key": "%s_%d" % [gid, g]}
	return {}


func gem_storage_key(gem_id: String, grau: int) -> String:
	var parsed := parse_gem(gem_id)
	var gid := str(parsed.get("id", gem_id))
	if grau <= 1:
		return gid
	if grau == 2:
		return gid + "_maior"
	return "%s_%d" % [gid, grau]


func owned_gem_keys() -> Array[String]:
	var out: Array[String] = []
	var bag: Variant = save_data().get("gem", {})
	if bag is Dictionary:
		for k in (bag as Dictionary).keys():
			if int((bag as Dictionary)[k]) > 0:
				out.append(str(k))
	for gid in GEM_IDS:
		if not out.has(gid):
			out.append(gid)
		var maior := gid + "_maior"
		if gem_count(maior) > 0 and not out.has(maior):
			out.append(maior)
	return out


func preview_gem_fuse(gem_key: String) -> Dictionary:
	var parsed := parse_gem(gem_key)
	var forge := _autoload("ForgeSys")
	var live := forge != null and forge.has_method("fuse_gems")
	var need := gem_fuse_need()
	var gmax := gem_grade_max()
	if parsed.is_empty():
		return _preview_base("gemas", {}, 0, 0, live, "Selecione uma gema.", "ForgeSys.fuse_gems")
	var grau := int(parsed.get("grau", 1))
	var from_key := str(parsed.get("key", gem_key))
	var have := gem_count(from_key)
	var at_max := grau >= gmax
	var to_key := gem_storage_key(str(parsed.get("id", "")), grau + 1)
	var costs := [_cost_line(gem_name(from_key), need, have)]
	var can := live and not at_max and need > 0 and have >= need
	var reason := "Pronto para fundir."
	if at_max:
		reason = "Gema já está no grau máximo (%d)." % gmax
		can = false
	elif need <= 0:
		reason = "Preview: a quantidade de fusão não está em data/gems.json deste branch."
		can = false
	elif have < need:
		reason = "Precisa de %d× %s (possui %d)." % [need, gem_name(from_key), have]
		can = false
	elif not live:
		reason = "Preview: ForgeSys.fuse_gems ainda não existe neste branch."
		can = false
	var bonus_now := gem_bonus_text(from_key)
	var bonus_next := gem_bonus_text(to_key)
	var fonte := "data/gems.json + data/gem_variants.json"
	if load_json(GEMS_PATH).has("fusao") or not advanced_tables().is_empty():
		fonte = "data/gems.json / data/itens_avancados.json"
	return {
		"id": "gemas",
		"atual": "%s  ·  grau %d  ·  possui %d%s" % [gem_name(from_key), grau, have, ("  ·  " + bonus_now) if bonus_now != "" else ""],
		"previsto": "%s  ·  grau %d%s" % [gem_name(to_key), mini(grau + 1, gmax), ("  ·  " + bonus_next) if bonus_next != "" else ""],
		"efeito": "Fusão de gemas iguais do mesmo grau. Grau 2 usa o sufixo _maior de data/gem_variants.json.",
		"custos": costs,
		"chance": 1.0,
		"tem_chance": false,
		"pode": can,
		"motivo": reason,
		"executa": live,
		"todo": "" if live else "TODO: implementar ForgeSys.fuse_gems(gem_id, quantity).",
		"fonte": fonte,
		"maximo": at_max,
		"gem_key": from_key,
	}


func act_pd(item_index: int) -> Dictionary:
	return _call_forge_or_todo(["upgrade_pd"], [item_index], preview_pd(item_at(item_index)))


func act_bless(item_index: int) -> Dictionary:
	return _call_forge_or_todo(["bless_item", "bless"], [item_index], preview_bless(item_at(item_index)))


func act_polish(item_index: int) -> Dictionary:
	return _call_forge_or_todo(["polish_item", "upgrade_quality"], [item_index], preview_polish(item_at(item_index)))


func act_spirit(item_index: int, attr: String) -> Dictionary:
	return _call_forge_or_todo(["forge_spiritual"], [item_index, attr], preview_spirit(item_at(item_index), attr))


func act_compose(item_index: int) -> Dictionary:
	return _call_forge_or_todo(["compose_item", "compose", "forge_compose"], [item_index], preview_compose(item_at(item_index)))


func act_evolve(item_index: int) -> Dictionary:
	var preview := preview_evolve(item_at(item_index))
	var forge := _autoload("ForgeSys")
	if forge != null and forge.has_method("evolve_item"):
		return _normalize_result(forge.call("evolve_item", item_index), true)
	var evo := _evolution_node()
	if evo != null and evo.has_method("evolve_item"):
		var before := item_at(item_index).duplicate(true)
		var result: Variant = evo.call("evolve_item", item_index)
		var normalized := _normalize_result(result, true)
		if not bool(normalized.get("success", false)):
			# EvolutionSystem grava só depois das validações; se falhou, o save não deve ter mudado o item.
			pass
		normalized["before"] = before
		return normalized
	return _todo_result(preview)


func act_gem_fuse(gem_key: String) -> Dictionary:
	return _call_forge_or_todo(["fuse_gems"], [gem_key, 1], preview_gem_fuse(gem_key))


func _call_forge_or_todo(methods: Array, args: Array, preview: Dictionary) -> Dictionary:
	var forge := _autoload("ForgeSys")
	if forge != null:
		for m in methods:
			if forge.has_method(str(m)):
				return _normalize_result(forge.callv(str(m), args), true)
	return _todo_result(preview)


func _todo_result(preview: Dictionary) -> Dictionary:
	var todo := str(preview.get("todo", "TODO: API de sistema ausente."))
	return {
		"success": false,
		"preview": true,
		"msg": "%s %s" % [str(preview.get("motivo", "Ação indisponível.")), todo],
		"todo": todo,
	}


func _normalize_result(result: Variant, executed: bool) -> Dictionary:
	if result is Dictionary:
		var d: Dictionary = (result as Dictionary).duplicate(true)
		d["executed"] = executed
		if not d.has("msg"):
			d["msg"] = "Concluído." if bool(d.get("success", false)) else "A ação falhou."
		return d
	return {"success": false, "executed": executed, "msg": "Resposta inválida do sistema."}


func _preview_base(id: String, _item: Dictionary, current: int, nxt: int, live: bool, reason: String, api: String) -> Dictionary:
	return {
		"id": id,
		"atual": str(current),
		"previsto": str(nxt),
		"efeito": reason,
		"custos": [],
		"chance": 0.0,
		"tem_chance": false,
		"pode": false,
		"motivo": reason,
		"executa": live,
		"todo": "TODO: %s." % api,
		"fonte": "indisponível",
		"maximo": false,
	}


func _cost_line(nome: String, precisa: int, possui: int) -> Dictionary:
	return {"nome": nome, "precisa": precisa, "possui": possui, "ok": possui >= precisa or precisa <= 0}


func _autoload(node_name: String) -> Node:
	if host != null and host.is_inside_tree():
		return host.get_node_or_null("/root/" + node_name)
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null(node_name)
	return null


func _evolution_node() -> Node:
	var tree: SceneTree = null
	if host != null and host.is_inside_tree():
		tree = host.get_tree()
	else:
		var loop := Engine.get_main_loop()
		if loop is SceneTree:
			tree = loop
	if tree == null:
		return null
	var existing := tree.root.get_node_or_null("AdvancedEvolutionBridge")
	if existing != null:
		return existing
	if not ResourceLoader.exists(EVOLUTION_SCRIPT):
		return null
	var script: Script = load(EVOLUTION_SCRIPT)
	if script == null:
		return null
	var node: Node = script.new()
	node.name = "AdvancedEvolutionBridge"
	tree.root.add_child(node)
	return node
