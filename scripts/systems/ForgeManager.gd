extends Node
class_name ForgeManager
# ForgeSys (autoload) — forja do Último Refúgio v99.
# Refino +0..+12 sem falha: PEDRA_CUSTO[n] pedras +(n+1) e ouro (n+1)*60.
# Fusão: PEDRA_FUSAO = [10,3,3,3,3,3,3,3,3,3,3].
# Soquetes: Broca, máximo 2. Gemas: Dragão, Fênix, Tartaruga, Fúria.
# Stats do item: (base + 8% * base * plus + flat * plus) * mult_evo.
# Compose continua o plus de +13 a +20. Evolução: Divino → Celestial → Ancestral → Primordial.
# Quebra reusa o desmonte de fragmentos e devolve gemas.

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")
const _ItemAdvanced := preload("res://scripts/systems/ItemAdvanced.gd")
const _ItemCompose := preload("res://scripts/systems/ItemCompose.gd")

signal forged(item: Dictionary, success: bool)
signal item_refined(item: Dictionary, new_plus: int)
signal stones_fused(from_level: int, to_level: int, amount: int)
signal socket_opened(item: Dictionary, sockets: int)
signal gem_inserted(item: Dictionary, gem_id: String)
signal gem_removed(item: Dictionary, gem_id: String)
signal quality_upgraded(item: Dictionary, quality: int)
signal forge_failed(reason: String, msg: String)
signal materials_changed
signal pd_upgraded(item: Dictionary, pd: int)
signal pd_failed(item: Dictionary, pd: int)
signal item_blessed(item: Dictionary, bencao: int)
signal spiritual_refined(item: Dictionary, attribute: String, level: int)
signal grau_upgraded(item: Dictionary, grau: int)
signal item_dismantled(item: Dictionary, yielded: Dictionary)
signal fragments_fused(from_id: String, to_id: String, amount: int)
signal gems_fused(gem_id: String, from_grade: int, to_grade: int, amount: int)
signal operation_failed(op: String, reason: String, msg: String)
signal item_composed(item: Dictionary, new_plus: int)
signal compose_failed(item: Dictionary, plus: int)
signal rarity_evolved(item: Dictionary, rarity_level: int)
signal item_broken(item: Dictionary, yielded: Dictionary)

const DATA_PATH := "res://data/materials.json"
const MAX_PLUS := 20
const MAX_REFINE := 12
const MAX_SOCKETS := 2
const GOLD_PER_LEVEL := 60
const FALLBACK_PEDRA_CUSTO: Array[int] = [2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
const FALLBACK_PEDRA_FUSAO: Array[int] = [10, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
const GEM_IDS: Array[String] = ["dragao", "fenix", "tartaruga", "furia"]
const STONE_KEY_PLUS_1 := "pedra"
const STONE_ALIAS_PLUS_1 := "pedra_1"
const TOP_LEVEL_CURRENCIES: Array[String] = ["jade", "cristais", "pb"]
const QUALITY_MAX := 5
const QUALITY_FRAG_COST := 2
const REFINE_BONUS := 0.08
const SPIRIT_MAX := 20
const PD_MAX := 5
const BLESS_MAX := 4
const GRAU_MAX := 5
const GEM_GRADE_MAX := 5

const MAT_NAMES := {
	"pedra": "Pedra +1",
	"pedra_1": "Pedra +1",
	"pedra_2": "Pedra +2",
	"pedra_3": "Pedra +3",
	"pedra_4": "Pedra +4",
	"pedra_5": "Pedra +5",
	"pedra_6": "Pedra +6",
	"pedra_7": "Pedra +7",
	"pedra_8": "Pedra +8",
	"pedra_9": "Pedra +9",
	"pedra_10": "Pedra +10",
	"pedra_11": "Pedra +11",
	"pedra_12": "Pedra +12",
	"frag": "Fragmento",
	"perola": "Pérola",
	"selo": "Selo",
	"broca": "Broca",
	"essencia": "Essência",
	"jade": "Jade",
	"cristais": "Cristais",
	"pb": "Pontos de Batalha",
	"dragao": "Gema do Dragão",
	"fenix": "Gema da Fênix",
	"tartaruga": "Gema da Tartaruga",
	"furia": "Gema da Fúria",
	"pedra_encaixada": "Pedra Encaixada",
	"frag_menor": "Fragmento de Item Menor",
	"frag_medio": "Fragmento de Item Médio",
	"frag_maior": "Fragmento de Item Maior",
}

var data: Dictionary = {}
var pedra_custo: Array[int] = FALLBACK_PEDRA_CUSTO.duplicate()
var pedra_fusao: Array[int] = FALLBACK_PEDRA_FUSAO.duplicate()
var gem_defs: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _forced_roll: float = -1.0
var slot_ids: Array[String] = [
	"arma", "secundaria", "capacete", "armadura", "botas", "colar", "anel",
	"pulseira", "cinto", "luvas", "asas", "montaria", "reliquia", "mascote", "acessorio",
]


func _ready() -> void:
	rng.randomize()
	load_data()
	_ensure_save_state()


func set_rng_seed(seed_value: int) -> void:
	rng.seed = seed_value
	_forced_roll = -1.0


func set_forced_roll(value: float) -> void:
	_forced_roll = value


func clear_forced_roll() -> void:
	_forced_roll = -1.0


func _roll() -> float:
	if _forced_roll >= 0.0:
		return _forced_roll
	return rng.randf()


func load_data() -> void:
	data = {}
	pedra_custo = FALLBACK_PEDRA_CUSTO.duplicate()
	pedra_fusao = FALLBACK_PEDRA_FUSAO.duplicate()
	gem_defs = {}
	_ItemStats.ensure_loaded()
	_ItemAdvanced.reload()
	_ItemCompose.reload()
	slot_ids = _ItemStats.slot_ids()
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("ForgeSys: %s ausente; usando tabelas v99 embutidas" % DATA_PATH)
		_load_fallback_gems()
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_warning("ForgeSys: não foi possível abrir %s" % DATA_PATH)
		_load_fallback_gems()
		return
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("ForgeSys: JSON inválido em %s" % DATA_PATH)
		_load_fallback_gems()
		return
	data = json.data
	pedra_custo = _int_array(data.get("PEDRA_CUSTO", FALLBACK_PEDRA_CUSTO), FALLBACK_PEDRA_CUSTO)
	pedra_fusao = _int_array(data.get("PEDRA_FUSAO", FALLBACK_PEDRA_FUSAO), FALLBACK_PEDRA_FUSAO)
	if data.get("gemas", null) is Dictionary:
		gem_defs = data["gemas"]
	elif data.get("gems", null) is Dictionary:
		gem_defs = data["gems"]
	else:
		_load_fallback_gems()
	_expand_gem_grades()
	_ItemStats.ensure_loaded()
	_ItemAdvanced.reload()
	_ItemCompose.reload()
	slot_ids = _ItemStats.slot_ids()
	if data.get("slots_equipamento", null) is Array:
		for s in data["slots_equipamento"]:
			var canon := _ItemStats.canonical_slot(str(s))
			if canon != "" and not slot_ids.has(canon):
				slot_ids.append(canon)
	_assert_tables()


func _load_fallback_gems() -> void:
	gem_defs = {
		"dragao": {"nome": "Gema do Dragão", "bonus": 0.08, "stat": "atk"},
		"fenix": {"nome": "Gema da Fênix", "bonus": 0.10, "stat": "atk"},
		"tartaruga": {"nome": "Gema da Tartaruga", "bonus": 0.06, "stat": "def"},
		"furia": {"nome": "Gema da Fúria", "bonus": 0.05, "stat": "crit"},
	}
	_expand_gem_grades()


func _expand_gem_grades() -> void:
	_ItemAdvanced.ensure_loaded()
	for key in _ItemAdvanced.all_gem_storage_keys():
		var info: Dictionary = _ItemAdvanced.gem_bonus(key)
		if info.is_empty():
			continue
		var gid := str(info.get("id", ""))
		var base: Dictionary = gem_defs.get(gid, {})
		gem_defs[key] = {
			"nome": str(base.get("nome", gid)),
			"bonus": float(info.get("bonus", 0.0)),
			"stat": str(info.get("stat", base.get("stat", "atk"))),
			"grau": int(info.get("grau", 1)),
			"id": gid,
		}


func _assert_tables() -> void:
	if pedra_custo.size() != 12:
		push_warning("ForgeSys: PEDRA_CUSTO deve ter 12 entradas")
		pedra_custo = FALLBACK_PEDRA_CUSTO.duplicate()
	if pedra_fusao.size() != 11:
		push_warning("ForgeSys: PEDRA_FUSAO deve ter 11 entradas")
		pedra_fusao = FALLBACK_PEDRA_FUSAO.duplicate()
	for i in 12:
		if pedra_custo[i] != FALLBACK_PEDRA_CUSTO[i]:
			push_warning("ForgeSys: PEDRA_CUSTO[%d]=%d diverge da regra v99 (%d)" % [i, pedra_custo[i], FALLBACK_PEDRA_CUSTO[i]])
	for i in 11:
		if pedra_fusao[i] != FALLBACK_PEDRA_FUSAO[i]:
			push_warning("ForgeSys: PEDRA_FUSAO[%d]=%d diverge da regra v99 (%d)" % [i, pedra_fusao[i], FALLBACK_PEDRA_FUSAO[i]])


func _int_array(raw: Variant, fallback: Array[int]) -> Array[int]:
	var out: Array[int] = []
	if raw is Array:
		for v in raw:
			out.append(int(v))
	if out.is_empty():
		return fallback.duplicate()
	return out


func stone_key(level: int) -> String:
	if level <= 1:
		return STONE_KEY_PLUS_1
	return "pedra_%d" % level


func stone_name(level: int) -> String:
	return str(MAT_NAMES.get(stone_key(level), "Pedra +%d" % level))


func is_equipment(item: Variant) -> bool:
	if not (item is Dictionary):
		return false
	var slot := str(item.get("slot", "")).strip_edges()
	if slot == "":
		return false
	# Slots canônicos e aliases (elmo, escudo) são forjáveis.
	# Slot desconhecido com nome preenchido continua aceito para saves antigos.
	return true


func normalize_item(item: Dictionary) -> Dictionary:
	if str(item.get("slot", "")).strip_edges() == "":
		return item
	if item.has("plus") and not item.has("forge"):
		item["forge"] = int(item.get("plus", 0))
	# plus_of recupera +13..+20 mesmo se o SaveManager tiver limitado forge a 12.
	var plus_now := _ItemStats.plus_of(item)
	item["forge"] = clampi(plus_now, 0, MAX_PLUS)
	item["plus"] = int(item["forge"])
	item["compose"] = maxi(0, int(item["forge"]) - MAX_REFINE)
	item["sockets"] = clampi(int(item.get("sockets", 0)), 0, MAX_SOCKETS)
	var gems: Array = []
	var raw_gems: Variant = item.get("gems", [])
	if raw_gems is Array:
		for g in raw_gems:
			var gid := str(g)
			var parsed: Dictionary = _ItemAdvanced.parse_gem(gid)
			if not parsed.is_empty():
				gems.append(str(parsed["id"]) if int(parsed.get("grau", 1)) <= 1 else str(parsed["key"]))
			elif GEM_IDS.has(gid) or gem_defs.has(gid):
				gems.append(gid)
	while gems.size() > int(item["sockets"]):
		gems.pop_back()
	item["gems"] = gems
	if not (item.get("stats", null) is Dictionary):
		item["stats"] = {}
	_ItemStats.normalize_item(item)
	_ItemAdvanced.normalize_fields(item)
	item["qualidade_nivel"] = quality_level(item)
	return item


func quality_level(item: Dictionary) -> int:
	var q: Variant = item.get("qualidade", 0)
	if q is int or q is float:
		return clampi(int(q), 0, QUALITY_MAX)
	if item.has("qualidade_nivel"):
		return clampi(int(item.get("qualidade_nivel", 0)), 0, QUALITY_MAX)
	return 0


func make_item(nome: String, slot: String, stats: Dictionary, raridade: String = "comum") -> Dictionary:
	var item := {
		"nome": nome,
		"slot": slot,
		"stats": stats.duplicate(true),
		"stats_base": stats.duplicate(true),
		"forge": 0,
		"plus": 0,
		"sockets": 0,
		"gems": [],
		"qualidade": 0,
		"qualidade_nivel": 0,
		"raridade": raridade,
		"pd": 0,
		"bencao": 0,
		"grau": 0,
		"espiritual": {"atk": 0, "def": 0, "vida": 0, "vel": 0},
	}
	return normalize_item(item)


func _infer_base_stats(stats: Dictionary, forge: int) -> Dictionary:
	var dummy := {"stats": stats, "forge": forge, "slot": "arma", "raridade": "comum"}
	_ItemStats.normalize_item(dummy)
	return dummy.get("stats_base", stats)


func _recompute_stats(item: Dictionary) -> void:
	if not (item.get("stats_base", null) is Dictionary):
		return
	item["stats"] = _ItemStats.compute_item_stats(item, true)


func effective_stats(item: Dictionary) -> Dictionary:
	var stats: Dictionary = {}
	if is_equipment(item):
		stats = _ItemStats.compute_item_stats(item, true)
	elif item.get("stats", null) is Dictionary:
		stats = (item["stats"] as Dictionary).duplicate(true)
	# Bônus avançados depois da fórmula base. Com campos zerados o resultado não muda.
	stats = _ItemAdvanced.apply_bonuses(item, stats)
	var gems: Array = item.get("gems", []) if item.get("gems", []) is Array else []
	for g in gems:
		var def: Dictionary = gem_defs.get(str(g), {})
		if def.is_empty():
			var info: Dictionary = _ItemAdvanced.gem_bonus(str(g))
			if not info.is_empty():
				def = {"stat": str(info.get("stat", "")), "bonus": float(info.get("bonus", 0.0))}
		var stat := str(def.get("stat", ""))
		var bonus := float(def.get("bonus", 0.0))
		if stat == "" or bonus == 0.0:
			continue
		var cur := float(stats.get(stat, 0))
		stats[stat] = int(roundf(cur * (1.0 + bonus))) if cur >= 1.0 else cur + bonus
	return stats


func cost_for(item: Dictionary) -> int:
	var cur := int(item.get("forge", 0))
	if cur < 0 or cur >= MAX_REFINE:
		return 0
	return (cur + 1) * GOLD_PER_LEVEL


func stones_needed_for(item: Dictionary) -> int:
	var cur := int(item.get("forge", 0))
	if cur < 0 or cur >= MAX_REFINE:
		return 0
	if cur >= pedra_custo.size():
		return 1
	return int(pedra_custo[cur])


func stone_level_needed_for(item: Dictionary) -> int:
	var cur := int(item.get("forge", 0))
	if cur < 0 or cur >= MAX_REFINE:
		return 0
	return cur + 1


func materials_for(item: Dictionary) -> Dictionary:
	var need := stones_needed_for(item)
	var lv := stone_level_needed_for(item)
	if need <= 0 or lv <= 0:
		return {}
	return {stone_key(lv): need}


func chance_for(_item: Dictionary) -> float:
	# v99: refino sem chance de falha.
	return 1.0


func format_materials(req: Dictionary) -> String:
	var parts: Array[String] = []
	for k in req:
		parts.append("%dx %s" % [int(req[k]), str(MAT_NAMES.get(str(k), k))])
	return ", ".join(parts)


func fusion_cost(from_level: int) -> int:
	if from_level < 1 or from_level >= MAX_REFINE:
		return 0
	var idx := from_level - 1
	if idx < 0 or idx >= pedra_fusao.size():
		return 0
	return int(pedra_fusao[idx])


func get_stone_count(level: int) -> int:
	var save := _save()
	if save == null:
		return 0
	_ensure_save_state()
	return _stone_count(save.save_data, level)


func get_material_count(mat_id: String) -> int:
	var save := _save()
	if save == null:
		return 0
	_ensure_save_state()
	return _mat_count(save.save_data, mat_id)


func get_gem_count(gem_id: String) -> int:
	var save := _save()
	if save == null:
		return 0
	_ensure_save_state()
	var parsed: Dictionary = _ItemAdvanced.parse_gem(gem_id)
	var key := str(parsed.get("key", gem_id)) if not parsed.is_empty() else gem_id
	var gems: Dictionary = save.save_data.get("gem", {})
	return maxi(0, int(gems.get(key, 0)))


func has_materials(item: Dictionary) -> bool:
	var save := _save()
	if save == null:
		return false
	_ensure_save_state()
	var req := materials_for(item)
	for k in req:
		if _mat_count(save.save_data, str(k)) < int(req[k]):
			return false
	return int(save.save_data.get("ouro", 0)) >= cost_for(item)


func can_refine(item_index: int) -> Dictionary:
	return _validate_refine(item_index)


func forge(item_index: int) -> Dictionary:
	return refine(item_index)


func refine(item_index: int) -> Dictionary:
	var check := _validate_refine(item_index)
	if not bool(check.get("ok", false)):
		return _fail(str(check.get("reason", "erro")), str(check.get("msg", "Falha")))
	var save := _save()
	var inv: Array = save.save_data["inv"]
	var item: Dictionary = inv[item_index]
	normalize_item(item)
	var current := int(item.get("forge", 0))
	var gold_cost := cost_for(item)
	var req := materials_for(item)
	# Consome de forma atômica: ouro + pedras, depois aplica o +1.
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - gold_cost
	for k in req:
		_add_mat(save.save_data, str(k), -int(req[k]))
	item["forge"] = current + 1
	_recompute_stats(item)
	inv[item_index] = item
	if save.has_method("add_stat"):
		save.add_stat("forges_total", 1)
	save.store()
	forged.emit(item, true)
	item_refined.emit(item, int(item["forge"]))
	materials_changed.emit()
	var ach := get_node_or_null("/root/Achievements")
	if ach and ach.has_method("check_all"):
		ach.check_all()
	return {
		"success": true,
		"msg": "Sucesso! %s +%d" % [item.get("nome", "Item"), int(item["forge"])],
		"item": item,
		"forge": int(item["forge"]),
	}


func fuse_stones(from_level: int, quantity: int = 1) -> Dictionary:
	if from_level < 1 or from_level >= MAX_REFINE:
		return _fail("nivel", "Só é possível fundir pedras +1 a +11")
	if quantity <= 0:
		return _fail("quantidade", "Quantidade inválida")
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var need_each := fusion_cost(from_level)
	if need_each <= 0:
		return _fail("nivel", "Pedra +%d não pode ser fundida" % from_level)
	var have := _stone_count(save.save_data, from_level)
	var max_qty := int(have / need_each)
	if quantity > max_qty:
		return _fail("recursos", "Material insuficiente: precisa de %dx %s" % [need_each * quantity, stone_name(from_level)])
	_set_stone_count(save.save_data, from_level, have - need_each * quantity)
	_set_stone_count(save.save_data, from_level + 1, _stone_count(save.save_data, from_level + 1) + quantity)
	save.store()
	stones_fused.emit(from_level, from_level + 1, quantity)
	materials_changed.emit()
	return {
		"success": true,
		"msg": "Fundiu %d× %s → %d× %s" % [need_each * quantity, stone_name(from_level), quantity, stone_name(from_level + 1)],
		"produzidas": quantity,
		"consumidas": need_each * quantity,
	}


func fuse_stones_max(from_level: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var need_each := fusion_cost(from_level)
	if need_each <= 0:
		return _fail("nivel", "Só é possível fundir pedras +1 a +11")
	var qty := int(_stone_count(save.save_data, from_level) / need_each)
	if qty <= 0:
		return _fail("recursos", "Material insuficiente: precisa de %dx %s" % [need_each, stone_name(from_level)])
	return fuse_stones(from_level, qty)


func open_socket(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var sockets := int(item.get("sockets", 0))
	if sockets >= MAX_SOCKETS:
		return _fail("max_soquete", "Máximo de soquetes (2)")
	if _mat_count(save.save_data, "broca") < 1:
		return _fail("recursos", "Material insuficiente: Broca Estelar")
	_add_mat(save.save_data, "broca", -1)
	item["sockets"] = sockets + 1
	save.save_data["inv"][item_index] = item
	save.store()
	socket_opened.emit(item, int(item["sockets"]))
	materials_changed.emit()
	return {"success": true, "msg": "Soquete aberto!", "sockets": int(item["sockets"]), "item": item}


func insert_gem(item_index: int, gem_id: String) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var parsed: Dictionary = _ItemAdvanced.parse_gem(gem_id)
	if parsed.is_empty():
		return _fail("gema", "Gema inválida")
	var gid := str(parsed["id"]) if int(parsed.get("grau", 1)) <= 1 else str(parsed["key"])
	var store_key := str(parsed["key"])
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var sockets := int(item.get("sockets", 0))
	var gems: Array = item.get("gems", [])
	if gems.size() >= sockets:
		return _fail("soquete", "Sem soquete livre")
	if get_gem_count(store_key) < 1:
		return _fail("recursos", "Material insuficiente: %s" % gem_display_name(store_key))
	var bag: Dictionary = save.save_data["gem"]
	bag[store_key] = int(bag.get(store_key, 0)) - 1
	gems.append(gid)
	item["gems"] = gems
	save.save_data["inv"][item_index] = item
	save.store()
	gem_inserted.emit(item, gid)
	materials_changed.emit()
	return {"success": true, "msg": "Gema encaixada!", "item": item, "gem": gid}


func remove_gem(item_index: int, socket_index: int = -1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var gems: Array = item.get("gems", [])
	if gems.is_empty():
		return _fail("gema", "Nenhuma gema encaixada")
	var idx := socket_index if socket_index >= 0 else gems.size() - 1
	if idx < 0 or idx >= gems.size():
		return _fail("gema", "Soquete inválido")
	var gid := str(gems[idx])
	var parsed_rm: Dictionary = _ItemAdvanced.parse_gem(gid)
	var store_key := str(parsed_rm.get("key", gid)) if not parsed_rm.is_empty() else gid
	gems.remove_at(idx)
	item["gems"] = gems
	var bag: Dictionary = save.save_data["gem"]
	bag[store_key] = int(bag.get(store_key, 0)) + 1
	save.save_data["inv"][item_index] = item
	save.store()
	gem_removed.emit(item, gid)
	materials_changed.emit()
	return {"success": true, "msg": "Gema removida!", "item": item, "gem": gid}


func upgrade_quality(item_index: int) -> Dictionary:
	return polish_item(item_index)


func polish_item(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("polimento", "save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail_op("polimento", "item", "Item inválido")
	normalize_item(item)
	var qual := quality_level(item)
	var qmax := _ItemAdvanced.quality_max()
	if qual >= qmax:
		return _fail_op("polimento", "max_qualidade", "Qualidade máxima")
	var row: Dictionary = _ItemAdvanced.polish_level_row(qual + 1)
	var need_frag := int(row.get("frag", QUALITY_FRAG_COST))
	var need_jade := int(row.get("jade", 0))
	var need_gold := int(row.get("ouro", 0))
	if _mat_count(save.save_data, "frag") < need_frag:
		return _fail_op("polimento", "recursos", "Material insuficiente: Fragmentos")
	if _mat_count(save.save_data, "jade") < need_jade:
		return _fail_op("polimento", "recursos", "Material insuficiente: Jade")
	if int(save.save_data.get("ouro", 0)) < need_gold:
		return _fail_op("polimento", "recursos", "Ouro insuficiente (%d)" % need_gold)
	_add_mat(save.save_data, "frag", -need_frag)
	_add_mat(save.save_data, "jade", -need_jade)
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - need_gold
	item["qualidade"] = qual + 1
	item["qualidade_nivel"] = qual + 1
	save.save_data["inv"][item_index] = item
	save.store()
	quality_upgraded.emit(item, qual + 1)
	materials_changed.emit()
	return {"success": true, "msg": "Qualidade aumentada!", "item": item, "qualidade": qual + 1}


func forge_spiritual(item_index: int, attribute: String) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("espiritual", "save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail_op("espiritual", "item", "Item inválido")
	normalize_item(item)
	var attr := _ItemAdvanced.canonical_spirit_attr(attribute)
	if attr == "":
		return _fail_op("espiritual", "atributo", "Atributo espiritual inválido")
	var spirit: Dictionary = item.get("espiritual", {})
	var current := int(spirit.get(attr, 0))
	var smax := _ItemAdvanced.spirit_max()
	if current >= smax:
		return _fail_op("espiritual", "max_espiritual", "Máximo atingido")
	var cost := _ItemAdvanced.spirit_gold_cost(current)
	var need_ess := _ItemAdvanced.spirit_essence_cost()
	if _mat_count(save.save_data, "essencia") < need_ess:
		return _fail_op("espiritual", "recursos", "Material insuficiente: Essência")
	if int(save.save_data.get("ouro", 0)) < cost:
		return _fail_op("espiritual", "recursos", "Ouro insuficiente")
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - cost
	_add_mat(save.save_data, "essencia", -need_ess)
	spirit[attr] = current + 1
	item["espiritual"] = spirit
	item["esp_" + attr] = current + 1
	if not (item.get("refino", null) is Dictionary):
		item["refino"] = {}
	item["refino"][attr] = current + 1
	save.save_data["inv"][item_index] = item
	save.store()
	spiritual_refined.emit(item, attr, current + 1)
	materials_changed.emit()
	return {"success": true, "msg": "%s espiritual +1" % attr.capitalize(), "item": item, "atributo": attr, "nivel": current + 1}


func upgrade_pd(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("pd", "save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail_op("pd", "item", "Item inválido")
	normalize_item(item)
	var current := int(item.get("pd", 0))
	var pmax := _ItemAdvanced.pd_max()
	if current >= pmax:
		return _fail_op("pd", "max_pd", "Pedra Encaixada máxima (5)")
	var row: Dictionary = _ItemAdvanced.pd_level_row(current + 1)
	var need_stones := int(row.get("pedras", 1))
	var need_gold := int(row.get("ouro", 0))
	var chance := float(row.get("chance", 1.0))
	var mat_id := str(_ItemAdvanced.section("pedra_encaixada").get("material", "pedra_encaixada"))
	if _mat_count(save.save_data, mat_id) < need_stones:
		return _fail_op("pd", "recursos", "Material insuficiente: Pedra Encaixada")
	if int(save.save_data.get("ouro", 0)) < need_gold:
		return _fail_op("pd", "recursos", "Ouro insuficiente (%d)" % need_gold)
	_add_mat(save.save_data, mat_id, -need_stones)
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - need_gold
	var roll := _roll()
	if roll >= chance:
		save.save_data["inv"][item_index] = item
		save.store()
		pd_failed.emit(item, current)
		materials_changed.emit()
		forge_failed.emit("falha", "A Pedra Encaixada falhou")
		operation_failed.emit("pd", "falha", "A Pedra Encaixada falhou")
		return {
			"success": false,
			"reason": "falha",
			"msg": "A Pedra Encaixada falhou",
			"item": item,
			"pd": current,
			"chance": chance,
			"roll": roll,
		}
	item["pd"] = current + 1
	save.save_data["inv"][item_index] = item
	save.store()
	pd_upgraded.emit(item, int(item["pd"]))
	materials_changed.emit()
	return {
		"success": true,
		"msg": "Pedra Encaixada %d" % int(item["pd"]),
		"item": item,
		"pd": int(item["pd"]),
		"chance": chance,
		"roll": roll,
	}


func bless_item(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("bencao", "save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail_op("bencao", "item", "Item inválido")
	normalize_item(item)
	var current := int(item.get("bencao", 0))
	var bmax := _ItemAdvanced.bless_max()
	if current >= bmax:
		return _fail_op("bencao", "max_bencao", "Bênção máxima (4)")
	var row: Dictionary = _ItemAdvanced.bless_level_row(current + 1)
	var need_selo := int(row.get("selo", 1))
	var need_gold := int(row.get("ouro", 200))
	if _mat_count(save.save_data, "selo") < need_selo:
		return _fail_op("bencao", "recursos", "Material insuficiente: Selo Sagrado")
	if int(save.save_data.get("ouro", 0)) < need_gold:
		return _fail_op("bencao", "recursos", "Ouro insuficiente (%d)" % need_gold)
	_add_mat(save.save_data, "selo", -need_selo)
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - need_gold
	item["bencao"] = current + 1
	save.save_data["inv"][item_index] = item
	save.store()
	item_blessed.emit(item, int(item["bencao"]))
	materials_changed.emit()
	return {"success": true, "msg": "Bênção %d" % int(item["bencao"]), "item": item, "bencao": int(item["bencao"])}


func upgrade_grau(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("grau", "save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail_op("grau", "item", "Item inválido")
	normalize_item(item)
	var current := int(item.get("grau", 0))
	var gmax := _ItemAdvanced.grau_max()
	if current >= gmax:
		return _fail_op("grau", "max_grau", "Grau máximo")
	var row: Dictionary = _ItemAdvanced.grau_level_row(current + 1)
	var need_gold := int(row.get("ouro", 0))
	for frag_id in _ItemAdvanced.FRAG_IDS:
		var need := int(row.get(frag_id, 0))
		if need > 0 and _mat_count(save.save_data, frag_id) < need:
			return _fail_op("grau", "recursos", "Material insuficiente: %s" % str(MAT_NAMES.get(frag_id, frag_id)))
	if int(save.save_data.get("ouro", 0)) < need_gold:
		return _fail_op("grau", "recursos", "Ouro insuficiente (%d)" % need_gold)
	for frag_id in _ItemAdvanced.FRAG_IDS:
		var need := int(row.get(frag_id, 0))
		if need > 0:
			_add_mat(save.save_data, frag_id, -need)
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - need_gold
	item["grau"] = current + 1
	save.save_data["inv"][item_index] = item
	save.store()
	grau_upgraded.emit(item, int(item["grau"]))
	materials_changed.emit()
	return {"success": true, "msg": "Grau %d" % int(item["grau"]), "item": item, "grau": int(item["grau"])}


func dismantle_item(item_index: int) -> Dictionary:
	return _break_inventory_item(item_index, "desmonte")


func break_item(item_index: int) -> Dictionary:
	return _break_inventory_item(item_index, "quebra")


func _break_inventory_item(item_index: int, op: String) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op(op, "save", "Sem save")
	_ensure_save_state()
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return _fail_op(op, "item", "Item inválido")
	var item: Variant = inv[item_index]
	if not is_equipment(item):
		return _fail_op(op, "item", "Só equipamentos podem ser desmontados")
	normalize_item(item)
	var rarity := _ItemStats.rarity_level(item)
	var grau := int(item.get("grau", 0))
	var plus := _ItemStats.plus_of(item)
	var yielded: Dictionary = _ItemAdvanced.dismantle_yield(rarity, grau)
	var extras: Dictionary = _ItemCompose.break_extra(rarity, plus)
	var returned_gems: Array = []
	if _ItemCompose.break_returns_gems():
		var gems: Array = item.get("gems", []) if item.get("gems", []) is Array else []
		for g in gems:
			var parsed: Dictionary = _ItemAdvanced.parse_gem(str(g))
			var key := str(parsed.get("key", g)) if not parsed.is_empty() else str(g)
			if key == "":
				continue
			if not (save.save_data.get("gem", null) is Dictionary):
				save.save_data["gem"] = {}
			save.save_data["gem"][key] = int(save.save_data["gem"].get(key, 0)) + 1
			returned_gems.append(key)
	inv.remove_at(item_index)
	save.save_data["inv"] = inv
	for frag_id in _ItemAdvanced.FRAG_IDS:
		var amt := int(yielded.get(frag_id, 0))
		if amt > 0:
			_add_mat(save.save_data, frag_id, amt)
	for mat_id in extras:
		var extra_amt := int(extras[mat_id])
		if extra_amt > 0:
			_add_mat(save.save_data, str(mat_id), extra_amt)
	save.store()
	item_dismantled.emit(item, yielded)
	item_broken.emit(item, {"fragmentos": yielded, "materiais": extras, "gemas": returned_gems})
	materials_changed.emit()
	var msg := "Item desmontado" if op == "desmonte" else "Item quebrado"
	return {
		"success": true,
		"msg": msg,
		"fragmentos": yielded,
		"materiais": extras,
		"gemas": returned_gems,
		"item": item,
	}


func compose_requirements(item: Dictionary) -> Dictionary:
	_ItemCompose.ensure_loaded()
	var plus := _ItemStats.plus_of(item)
	if plus < MAX_REFINE or plus >= MAX_PLUS:
		return {}
	var row: Dictionary = _ItemCompose.compose_row(plus + 1)
	if row.is_empty():
		return {}
	return {
		"de": plus,
		"para": plus + 1,
		"perola": int(row.get("perola", 0)),
		"frag_maior": int(row.get("frag_maior", 0)),
		"ouro": int(row.get("ouro", 0)),
		"chance": float(row.get("chance", 1.0)),
	}


func can_compose(item_index: int) -> Dictionary:
	return _validate_compose(item_index)


func compose_item(item_index: int) -> Dictionary:
	var check := _validate_compose(item_index)
	if not bool(check.get("ok", false)):
		return _fail_op("compose", str(check.get("reason", "erro")), str(check.get("msg", "Falha")))
	var save := _save()
	var inv: Array = save.save_data["inv"]
	var item: Dictionary = inv[item_index]
	normalize_item(item)
	var req: Dictionary = check.get("req", {})
	var need_pearl := int(req.get("perola", 0))
	var need_frag := int(req.get("frag_maior", 0))
	var need_gold := int(req.get("ouro", 0))
	var chance := float(req.get("chance", 1.0))
	_add_mat(save.save_data, "perola", -need_pearl)
	_add_mat(save.save_data, "frag_maior", -need_frag)
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - need_gold
	var roll := _roll()
	if roll >= chance:
		save.save_data["inv"][item_index] = item
		save.store()
		compose_failed.emit(item, int(item.get("forge", 0)))
		materials_changed.emit()
		operation_failed.emit("compose", "falha", "O compose falhou")
		return {
			"success": false,
			"reason": "falha",
			"msg": "O compose falhou",
			"item": item,
			"forge": int(item.get("forge", 0)),
			"chance": chance,
			"roll": roll,
		}
	item["forge"] = int(req.get("para", int(item.get("forge", 0)) + 1))
	item["plus"] = int(item["forge"])
	item["compose"] = maxi(0, int(item["forge"]) - MAX_REFINE)
	normalize_item(item)
	inv[item_index] = item
	save.store()
	item_composed.emit(item, int(item["forge"]))
	materials_changed.emit()
	return {
		"success": true,
		"msg": "Compose! %s +%d" % [item.get("nome", "Item"), int(item["forge"])],
		"item": item,
		"forge": int(item["forge"]),
		"compose": int(item.get("compose", 0)),
		"chance": chance,
		"roll": roll,
	}


func _validate_compose(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return {"ok": false, "reason": "save", "msg": "Sem save"}
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return {"ok": false, "reason": "item", "msg": "Item inválido"}
	normalize_item(item)
	save.save_data["inv"][item_index] = item
	var plus := int(item.get("forge", 0))
	if plus < MAX_REFINE:
		return {"ok": false, "reason": "plus", "msg": "Compose exige item +12"}
	if plus >= MAX_PLUS:
		return {"ok": false, "reason": "max", "msg": "Máximo +20 atingido"}
	var req := compose_requirements(item)
	if req.is_empty():
		return {"ok": false, "reason": "tabela", "msg": "Sem custo de compose para este nível"}
	if _mat_count(save.save_data, "perola") < int(req.get("perola", 0)):
		return {"ok": false, "reason": "recursos", "msg": "Material insuficiente: Pérola do Dragão"}
	if _mat_count(save.save_data, "frag_maior") < int(req.get("frag_maior", 0)):
		return {"ok": false, "reason": "recursos", "msg": "Material insuficiente: Fragmento de Item Maior"}
	if int(save.save_data.get("ouro", 0)) < int(req.get("ouro", 0)):
		return {"ok": false, "reason": "recursos", "msg": "Ouro insuficiente (%d)" % int(req.get("ouro", 0))}
	return {"ok": true, "item": item, "req": req}


func evolve_rarity(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("evolucao", "save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail_op("evolucao", "item", "Item inválido")
	normalize_item(item)
	var nivel := _ItemStats.rarity_level(item)
	var nxt := _ItemCompose.next_evolution_level(nivel)
	if nxt <= 0:
		return _fail_op("evolucao", "raridade", "Item não pode evoluir")
	var row: Dictionary = _ItemCompose.evolution_row(nxt)
	var plus_min := int(row.get("plus_min", 12))
	if _ItemStats.plus_of(item) < plus_min:
		return _fail_op("evolucao", "plus", "Evolução exige item +%d" % plus_min)
	var need_ess := int(row.get("essencia", 0))
	var need_frag := int(row.get("frag_maior", 0))
	var need_pearl := int(row.get("perola", 0))
	var need_gold := int(row.get("ouro", 0))
	if _mat_count(save.save_data, "essencia") < need_ess:
		return _fail_op("evolucao", "recursos", "Material insuficiente: Essência Celestial")
	if _mat_count(save.save_data, "frag_maior") < need_frag:
		return _fail_op("evolucao", "recursos", "Material insuficiente: Fragmento de Item Maior")
	if _mat_count(save.save_data, "perola") < need_pearl:
		return _fail_op("evolucao", "recursos", "Material insuficiente: Pérola do Dragão")
	if int(save.save_data.get("ouro", 0)) < need_gold:
		return _fail_op("evolucao", "recursos", "Ouro insuficiente (%d)" % need_gold)
	_add_mat(save.save_data, "essencia", -need_ess)
	_add_mat(save.save_data, "frag_maior", -need_frag)
	_add_mat(save.save_data, "perola", -need_pearl)
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - need_gold
	item["raridade_nivel"] = nxt
	item["raridade"] = _ItemStats.rarity_id(nxt)
	item["evoluido"] = true
	normalize_item(item)
	save.save_data["inv"][item_index] = item
	save.store()
	rarity_evolved.emit(item, nxt)
	materials_changed.emit()
	return {
		"success": true,
		"msg": "Item evoluído para %s!" % _ItemStats.rarity_name(nxt),
		"item": item,
		"raridade": str(item.get("raridade", "")),
		"raridade_nivel": nxt,
		"mult_evo": float(item.get("mult_evo", 1.0)),
	}


func fuse_fragments(frag_id: String, quantity: int = 1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("fragmentos", "save", "Sem save")
	_ensure_save_state()
	if quantity <= 0:
		return _fail_op("fragmentos", "quantidade", "Quantidade inválida")
	var row: Dictionary = _ItemAdvanced.fragment_convert_row(frag_id)
	if row.is_empty():
		return _fail_op("fragmentos", "fragmento", "Fragmento não pode ser convertido")
	var need_each := int(row.get("precisa", 3))
	var produce := str(row.get("produz", ""))
	var have := _mat_count(save.save_data, frag_id)
	if have < need_each * quantity:
		return _fail_op("fragmentos", "recursos", "Material insuficiente: %s" % str(MAT_NAMES.get(frag_id, frag_id)))
	_add_mat(save.save_data, frag_id, -need_each * quantity)
	_add_mat(save.save_data, produce, quantity)
	save.store()
	fragments_fused.emit(frag_id, produce, quantity)
	materials_changed.emit()
	return {
		"success": true,
		"msg": "Converteu %d× %s → %d× %s" % [need_each * quantity, frag_id, quantity, produce],
		"produzidas": quantity,
		"consumidas": need_each * quantity,
	}


func fuse_gems(gem_id: String, quantity: int = 1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail_op("fusao_gema", "save", "Sem save")
	_ensure_save_state()
	if quantity <= 0:
		return _fail_op("fusao_gema", "quantidade", "Quantidade inválida")
	var parsed: Dictionary = _ItemAdvanced.parse_gem(gem_id)
	if parsed.is_empty():
		return _fail_op("fusao_gema", "gema", "Gema inválida")
	var grau := int(parsed.get("grau", 1))
	var gmax := _ItemAdvanced.gem_grade_max()
	if grau >= gmax:
		return _fail_op("fusao_gema", "max_grau", "Gema já está no grau máximo")
	var need_each := _ItemAdvanced.gem_fuse_need()
	var from_key := str(parsed["key"])
	var to_key := _ItemAdvanced.gem_storage_key(str(parsed["id"]), grau + 1)
	var have := get_gem_count(from_key)
	if have < need_each * quantity:
		return _fail_op("fusao_gema", "recursos", "Material insuficiente: precisa de %d× %s" % [need_each * quantity, gem_display_name(from_key)])
	var bag: Dictionary = save.save_data["gem"]
	bag[from_key] = have - need_each * quantity
	bag[to_key] = int(bag.get(to_key, 0)) + quantity
	save.store()
	gems_fused.emit(str(parsed["id"]), grau, grau + 1, quantity)
	materials_changed.emit()
	return {
		"success": true,
		"msg": "Fundiu %d× %s → %d× %s" % [need_each * quantity, gem_display_name(from_key), quantity, gem_display_name(to_key)],
		"produzidas": quantity,
		"consumidas": need_each * quantity,
		"de": from_key,
		"para": to_key,
	}


func gem_display_name(gem_key: String) -> String:
	var parsed: Dictionary = _ItemAdvanced.parse_gem(gem_key)
	if parsed.is_empty():
		return str(MAT_NAMES.get(gem_key, gem_key))
	var base := str(MAT_NAMES.get(str(parsed["id"]), parsed["id"]))
	var grau := int(parsed.get("grau", 1))
	if grau <= 1:
		return base
	if grau == 2:
		return base + " Maior"
	return "%s Grau %d" % [base, grau]


func pd_chance_for(item: Dictionary) -> float:
	var current := clampi(int(item.get("pd", 0)), 0, _ItemAdvanced.pd_max())
	if current >= _ItemAdvanced.pd_max():
		return 0.0
	return float(_ItemAdvanced.pd_level_row(current + 1).get("chance", 0.0))


func add_stones(level: int, amount: int) -> void:
	var save := _save()
	if save == null or amount == 0:
		return
	_ensure_save_state()
	_set_stone_count(save.save_data, level, _stone_count(save.save_data, level) + amount)
	save.store()
	materials_changed.emit()


func add_gems(gem_id: String, amount: int) -> void:
	var save := _save()
	if save == null or amount == 0:
		return
	_ensure_save_state()
	var parsed: Dictionary = _ItemAdvanced.parse_gem(gem_id)
	var key := str(parsed.get("key", gem_id)) if not parsed.is_empty() else gem_id
	var bag: Dictionary = save.save_data["gem"]
	bag[key] = maxi(0, int(bag.get(key, 0)) + amount)
	save.store()
	materials_changed.emit()


func _validate_refine(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return {"ok": false, "reason": "save", "msg": "Sem save"}
	_ensure_save_state()
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"ok": false, "reason": "item", "msg": "Item inválido"}
	var item: Variant = inv[item_index]
	if not is_equipment(item):
		return {"ok": false, "reason": "item", "msg": "Só equipamentos podem ser forjados"}
	normalize_item(item)
	inv[item_index] = item
	var current := int(item.get("forge", 0))
	if current >= MAX_REFINE:
		return {"ok": false, "reason": "max", "msg": "Máximo +12 atingido"}
	var gold_cost := cost_for(item)
	if int(save.save_data.get("ouro", 0)) < gold_cost:
		return {"ok": false, "reason": "recursos", "msg": "Ouro insuficiente (%d)" % gold_cost}
	var req := materials_for(item)
	for k in req:
		if _mat_count(save.save_data, str(k)) < int(req[k]):
			return {"ok": false, "reason": "recursos", "msg": "Material insuficiente: precisa de %s" % format_materials(req)}
	return {"ok": true, "item": item, "cost": gold_cost, "req": req}


func _equipment_at(save: Node, item_index: int) -> Dictionary:
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {}
	var item: Variant = inv[item_index]
	if not is_equipment(item):
		return {}
	return item


func _save() -> Node:
	return get_node_or_null("/root/SaveManager")


func _ensure_save_state() -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	var mats: Dictionary = save.save_data["mat"]
	_sync_plus1(mats)
	for lv in range(1, MAX_REFINE + 1):
		var key := stone_key(lv)
		if not mats.has(key):
			mats[key] = 0
		else:
			mats[key] = maxi(0, int(mats[key]))
	if not mats.has(STONE_ALIAS_PLUS_1):
		mats[STONE_ALIAS_PLUS_1] = int(mats.get(STONE_KEY_PLUS_1, 0))
	for extra in ["frag", "perola", "selo", "broca", "essencia", "pedra_encaixada", "frag_menor", "frag_medio", "frag_maior"]:
		if not mats.has(extra):
			mats[extra] = 0
		else:
			mats[extra] = maxi(0, int(mats[extra]))
	var gems: Dictionary = save.save_data["gem"]
	for gid in GEM_IDS:
		if not gems.has(gid):
			gems[gid] = 0
		else:
			gems[gid] = maxi(0, int(gems[gid]))
	for gkey in _ItemAdvanced.all_gem_storage_keys():
		if not gems.has(gkey):
			gems[gkey] = 0
		else:
			gems[gkey] = maxi(0, int(gems[gkey]))
	for i in save.save_data["inv"].size():
		var it: Variant = save.save_data["inv"][i]
		if it is Dictionary and is_equipment(it):
			normalize_item(it)
			save.save_data["inv"][i] = it
	if save.save_data.get("eq", null) is Dictionary:
		for slot in save.save_data["eq"]:
			var eq_it: Variant = save.save_data["eq"][slot]
			if eq_it is Dictionary and is_equipment(eq_it):
				normalize_item(eq_it)
				save.save_data["eq"][slot] = eq_it


func _sync_plus1(mats: Dictionary) -> void:
	# `pedra` é a chave canônica de Pedra +1 (loot, loja, testes, saves antigos).
	if mats.has(STONE_KEY_PLUS_1):
		mats[STONE_KEY_PLUS_1] = maxi(0, int(mats[STONE_KEY_PLUS_1]))
		mats[STONE_ALIAS_PLUS_1] = int(mats[STONE_KEY_PLUS_1])
	elif mats.has(STONE_ALIAS_PLUS_1):
		mats[STONE_ALIAS_PLUS_1] = maxi(0, int(mats[STONE_ALIAS_PLUS_1]))
		mats[STONE_KEY_PLUS_1] = int(mats[STONE_ALIAS_PLUS_1])
	else:
		mats[STONE_KEY_PLUS_1] = 0
		mats[STONE_ALIAS_PLUS_1] = 0


func _stone_count(sd: Dictionary, level: int) -> int:
	var mats: Dictionary = sd.get("mat", {})
	_sync_plus1(mats)
	return maxi(0, int(mats.get(stone_key(level), 0)))


func _set_stone_count(sd: Dictionary, level: int, value: int) -> void:
	var mats: Dictionary = sd["mat"]
	var v := maxi(0, value)
	mats[stone_key(level)] = v
	if level == 1:
		mats[STONE_ALIAS_PLUS_1] = v
		mats[STONE_KEY_PLUS_1] = v


func _mat_count(sd: Dictionary, mat_id: String) -> int:
	if mat_id == STONE_ALIAS_PLUS_1 or mat_id == STONE_KEY_PLUS_1:
		return _stone_count(sd, 1)
	if _is_stone_level_key(mat_id):
		return _stone_count(sd, int(mat_id.substr(6)))
	if TOP_LEVEL_CURRENCIES.has(mat_id):
		var top := int(sd.get(mat_id, 0))
		var in_mat := int(sd.get("mat", {}).get(mat_id, 0))
		return maxi(0, maxi(top, in_mat))
	if GEM_IDS.has(mat_id) or not _ItemAdvanced.parse_gem(mat_id).is_empty():
		var parsed: Dictionary = _ItemAdvanced.parse_gem(mat_id)
		var gkey := str(parsed.get("key", mat_id)) if not parsed.is_empty() else mat_id
		return maxi(0, int(sd.get("gem", {}).get(gkey, 0)))
	return maxi(0, int(sd.get("mat", {}).get(mat_id, 0)))


func _add_mat(sd: Dictionary, mat_id: String, delta: int) -> void:
	if mat_id == STONE_ALIAS_PLUS_1 or mat_id == STONE_KEY_PLUS_1:
		_set_stone_count(sd, 1, _stone_count(sd, 1) + delta)
		return
	if _is_stone_level_key(mat_id):
		var lv := int(mat_id.substr(6))
		_set_stone_count(sd, lv, _stone_count(sd, lv) + delta)
		return
	if TOP_LEVEL_CURRENCIES.has(mat_id):
		sd[mat_id] = maxi(0, int(sd.get(mat_id, 0)) + delta)
		if sd.get("mat", null) is Dictionary:
			sd["mat"][mat_id] = int(sd[mat_id])
		return
	if GEM_IDS.has(mat_id) or not _ItemAdvanced.parse_gem(mat_id).is_empty():
		if not (sd.get("gem", null) is Dictionary):
			sd["gem"] = {}
		var parsed: Dictionary = _ItemAdvanced.parse_gem(mat_id)
		var gkey := str(parsed.get("key", mat_id)) if not parsed.is_empty() else mat_id
		sd["gem"][gkey] = maxi(0, int(sd["gem"].get(gkey, 0)) + delta)
		return
	if not (sd.get("mat", null) is Dictionary):
		sd["mat"] = {}
	sd["mat"][mat_id] = maxi(0, int(sd["mat"].get(mat_id, 0)) + delta)


func _is_stone_level_key(mat_id: String) -> bool:
	if not mat_id.begins_with("pedra_"):
		return false
	var suffix := mat_id.substr(6)
	return suffix.is_valid_int()


func _fail(reason: String, msg: String) -> Dictionary:
	forge_failed.emit(reason, msg)
	return {"success": false, "msg": msg, "reason": reason}


func _fail_op(op: String, reason: String, msg: String) -> Dictionary:
	operation_failed.emit(op, reason, msg)
	return _fail(reason, msg)
