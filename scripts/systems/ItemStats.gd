extends RefCounted
class_name ItemStats
# Cálculo canônico de atributos de equipamento (mapa v99).
# Fórmula: (base + 8% * base * plus + flat * plus) * mult_evo
# plus = nível de refino/compose (campo forge, alias plus; compose guarda o excedente de +12).
# 8% * plus = 8% do valor base por nível (não 8% composto).
# mult_evo = multiplicador da raridade/evolução (níveis 0..10).
# Nível 8 era Transcendente e passa a Celestial, com o mesmo mult_evo 2.70.

const ITEMS_PATH := "res://data/items.json"
const SLOTS_PATH := "res://data/slots.json"
const CLASSES_PATH := "res://data/classes.json"

const PERCENT_PER_PLUS := 0.08
const PLUS_MIN := 0
const PLUS_MAX := 20
const REFINE_MAX := 12
const RARITY_MIN := 0
const RARITY_MAX := 10

const CLASS_IDS: Array[String] = ["warrior", "trojan", "archer", "taoist", "ninja"]
const SLOT_IDS: Array[String] = [
	"capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira",
	"botas", "acessorio", "asas", "montaria", "reliquia", "mascote", "cinto", "luvas",
]
const BASE_SLOTS: Array[String] = [
	"capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira", "botas", "acessorio",
]
const EXTRA_SLOTS: Array[String] = ["asas", "montaria", "reliquia", "mascote", "cinto", "luvas"]

const STAT_ALIASES := {
	"hp": "vida",
	"health": "vida",
	"speed": "vel",
	"spd": "vel",
	"attack": "atk",
	"defense": "def",
}

const CLASS_ALIASES := {
	"guerreiro": "warrior",
	"troiano": "trojan",
	"arqueiro": "archer",
	"taoista": "taoist",
	"taoísta": "taoist",
	"monk": "warrior",
	"monge": "warrior",
}

const FALLBACK_RARITIES := {
	0: {"nivel": 0, "id": "comum", "nome": "Comum", "mult_evo": 1.0, "aliases": ["normal", "common"]},
	1: {"nivel": 1, "id": "incomum", "nome": "Incomum", "mult_evo": 1.12, "aliases": ["refinado", "uncommon"]},
	2: {"nivel": 2, "id": "raro", "nome": "Raro", "mult_evo": 1.25, "aliases": ["unico", "único", "rare"]},
	3: {"nivel": 3, "id": "elite", "nome": "Elite", "mult_evo": 1.4, "aliases": []},
	4: {"nivel": 4, "id": "super", "nome": "Super", "mult_evo": 1.55, "aliases": []},
	5: {"nivel": 5, "id": "epico", "nome": "Épico", "mult_evo": 1.75, "aliases": ["épico", "epic"]},
	6: {"nivel": 6, "id": "lendario", "nome": "Lendário", "mult_evo": 2.0, "aliases": ["lendário", "legendary"]},
	7: {"nivel": 7, "id": "divino", "nome": "Divino", "mult_evo": 2.3, "aliases": ["mitico", "mítico", "mythic"]},
	8: {"nivel": 8, "id": "celestial", "nome": "Celestial", "mult_evo": 2.7, "aliases": ["evoluido", "evoluído", "transcendente"]},
	9: {"nivel": 9, "id": "ancestral", "nome": "Ancestral", "mult_evo": 3.15, "aliases": []},
	10: {"nivel": 10, "id": "primordial", "nome": "Primordial", "mult_evo": 3.65, "aliases": []},
}

static var _loaded: bool = false
static var _rarities: Dictionary = {}
static var _rarity_by_key: Dictionary = {}
static var _slots: Dictionary = {}
static var _slot_aliases: Dictionary = {}
static var _classes: Dictionary = {}
static var _percent: float = PERCENT_PER_PLUS


static func ensure_loaded() -> void:
	if _loaded:
		return
	reload()


static func reload() -> void:
	_rarities = FALLBACK_RARITIES.duplicate(true)
	_rarity_by_key.clear()
	_slots = {}
	_slot_aliases = {}
	_classes = {}
	_percent = PERCENT_PER_PLUS
	var items := _read_json(ITEMS_PATH)
	if items.get("formula", null) is Dictionary:
		_percent = float(items["formula"].get("percent_por_plus", PERCENT_PER_PLUS))
		# plus_max do JSON pode subir até 20; o teto do código acompanha o compose.
	if items.get("raridades", null) is Dictionary:
		for k in items["raridades"]:
			var raw: Variant = items["raridades"][k]
			if raw is Dictionary:
				var nivel := clampi(int(raw.get("nivel", k)), RARITY_MIN, RARITY_MAX)
				_rarities[nivel] = (raw as Dictionary).duplicate(true)
				_rarities[nivel]["nivel"] = nivel
	_index_rarities()
	_slots = _read_json(SLOTS_PATH)
	_index_slots()
	_classes = _read_json(CLASSES_PATH)
	_loaded = true


static func _index_rarities() -> void:
	_rarity_by_key.clear()
	for nivel in _rarities:
		var def: Dictionary = _rarities[nivel]
		var nid := int(nivel)
		_rarity_by_key[str(nid)] = nid
		_rarity_by_key[str(def.get("id", "")).to_lower()] = nid
		_rarity_by_key[str(def.get("nome", "")).to_lower()] = nid
		var aliases: Variant = def.get("aliases", [])
		if aliases is Array:
			for a in aliases:
				_rarity_by_key[str(a).strip_edges().to_lower()] = nid


static func _index_slots() -> void:
	_slot_aliases.clear()
	for sid in SLOT_IDS:
		_slot_aliases[sid] = sid
	for sid in _slots:
		var key := str(sid).strip_edges().to_lower()
		if key == "":
			continue
		_slot_aliases[key] = key if SLOT_IDS.has(key) else key
		var def: Variant = _slots[sid]
		if def is Dictionary:
			var aliases: Variant = def.get("aliases", [])
			if aliases is Array:
				for a in aliases:
					_slot_aliases[str(a).strip_edges().to_lower()] = key


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


static func class_ids() -> Array[String]:
	ensure_loaded()
	return CLASS_IDS.duplicate()


static func slot_ids() -> Array[String]:
	ensure_loaded()
	return SLOT_IDS.duplicate()


static func is_valid_class(classe: String) -> bool:
	return CLASS_IDS.has(normalize_class(classe))


static func normalize_class(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	if CLASS_IDS.has(key):
		return key
	if CLASS_ALIASES.has(key):
		return str(CLASS_ALIASES[key])
	ensure_loaded()
	if _classes.has(key):
		return key
	return "warrior"


static func migrate_class(raw: String) -> Dictionary:
	var original := raw.strip_edges().to_lower()
	var migrated := original in ["monk", "monge"]
	var canon := normalize_class(original if original != "" else "warrior")
	return {"classe": canon, "migrated": migrated, "original": original}


static func canonical_slot(raw: String) -> String:
	ensure_loaded()
	var key := raw.strip_edges().to_lower()
	if key == "":
		return ""
	if _slot_aliases.has(key):
		return str(_slot_aliases[key])
	if SLOT_IDS.has(key):
		return key
	return key


static func is_valid_slot(raw: String) -> bool:
	var slot := canonical_slot(raw)
	return SLOT_IDS.has(slot)


static func slot_def(raw: String) -> Dictionary:
	ensure_loaded()
	var slot := canonical_slot(raw)
	var def: Variant = _slots.get(slot, {})
	return def if def is Dictionary else {}


static func canonical_stat(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	return str(STAT_ALIASES.get(key, key))


static func normalize_stats(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (raw is Dictionary):
		return out
	for k in raw:
		var ck := canonical_stat(str(k))
		out[ck] = raw[k]
	return out


static func rarity_level(item_or_raw: Variant) -> int:
	ensure_loaded()
	if item_or_raw is Dictionary:
		var item: Dictionary = item_or_raw
		var nivel := 0
		if item.has("raridade") and str(item.get("raridade", "")).strip_edges() != "":
			nivel = _rarity_from_value(item.get("raridade"))
		elif item.has("raridade_nivel"):
			nivel = clampi(int(item.get("raridade_nivel", 0)), RARITY_MIN, RARITY_MAX)
		else:
			nivel = _rarity_from_item_fields(item)
		if bool(item.get("evoluido", false)):
			return maxi(nivel, 8)
		return nivel
	return _rarity_from_value(item_or_raw)


static func _rarity_from_item_fields(item: Dictionary) -> int:
	if item.has("raridade"):
		return _rarity_from_value(item.get("raridade"))
	var q: Variant = item.get("qualidade", "comum")
	# qualidade numérica 0..5 é o upgrade da forja, não a raridade 0..8.
	if q is String:
		return _rarity_from_value(q)
	return 0


static func _rarity_from_value(raw: Variant) -> int:
	ensure_loaded()
	if raw is int or raw is float:
		return clampi(int(raw), RARITY_MIN, RARITY_MAX)
	var key := str(raw).strip_edges().to_lower()
	if key == "":
		return 0
	if key.is_valid_int():
		return clampi(int(key), RARITY_MIN, RARITY_MAX)
	if _rarity_by_key.has(key):
		return int(_rarity_by_key[key])
	return 0


static func rarity_id(level: int) -> String:
	ensure_loaded()
	var def: Dictionary = _rarities.get(clampi(level, RARITY_MIN, RARITY_MAX), FALLBACK_RARITIES[0])
	return str(def.get("id", "comum"))


static func rarity_name(level: int) -> String:
	ensure_loaded()
	var def: Dictionary = _rarities.get(clampi(level, RARITY_MIN, RARITY_MAX), FALLBACK_RARITIES[0])
	return str(def.get("nome", "Comum"))


static func mult_evo_for_level(level: int) -> float:
	ensure_loaded()
	var def: Dictionary = _rarities.get(clampi(level, RARITY_MIN, RARITY_MAX), FALLBACK_RARITIES[0])
	return float(def.get("mult_evo", 1.0))


static func mult_evo(item: Dictionary) -> float:
	return mult_evo_for_level(rarity_level(item))


static func plus_of(item: Dictionary) -> int:
	# SaveManager ainda limita forge a 12. plus e compose preservam +13..+20.
	var forge_v := int(item.get("forge", 0)) if item.has("forge") else 0
	var plus_v := int(item.get("plus", 0)) if item.has("plus") else 0
	var compose_v := int(item.get("compose", 0))
	var raw := maxi(forge_v, plus_v)
	if compose_v > 0:
		raw = maxi(raw, REFINE_MAX + compose_v)
	if not item.has("forge") and not item.has("plus") and compose_v <= 0:
		raw = 0
	return clampi(raw, PLUS_MIN, PLUS_MAX)


static func percent_per_plus() -> float:
	ensure_loaded()
	return _percent


static func compute_stat(base: float, plus: int, flat: float, evo: float) -> int:
	var p := clampi(plus, PLUS_MIN, PLUS_MAX)
	var raw := (base + percent_per_plus() * base * float(p) + flat * float(p)) * evo
	return int(roundf(raw))


static func base_stats_of(item: Dictionary) -> Dictionary:
	if item.get("stats_base", null) is Dictionary and not (item["stats_base"] as Dictionary).is_empty():
		return normalize_stats(item["stats_base"])
	if item.get("stats", null) is Dictionary:
		return normalize_stats(item["stats"])
	return {}


static func flat_stats_of(item: Dictionary) -> Dictionary:
	var slot := canonical_slot(str(item.get("slot", "")))
	var flat: Dictionary = {}
	var slot_flat: Variant = slot_def(slot).get("flat", {})
	if slot_flat is Dictionary:
		flat = normalize_stats(slot_flat)
	if item.get("flat", null) is Dictionary:
		var item_flat := normalize_stats(item["flat"])
		for k in item_flat:
			flat[k] = item_flat[k]
	elif item.get("stats_flat", null) is Dictionary:
		var item_flat2 := normalize_stats(item["stats_flat"])
		for k in item_flat2:
			flat[k] = item_flat2[k]
	return flat


static func compute_item_stats(item: Dictionary, include_evo: bool = true) -> Dictionary:
	var base := base_stats_of(item)
	var flat := flat_stats_of(item)
	var plus := plus_of(item)
	var evo := mult_evo(item) if include_evo else 1.0
	var keys: Dictionary = {}
	for k in base:
		keys[k] = true
	for k in flat:
		keys[k] = true
	var out: Dictionary = {}
	for k in keys:
		var b := float(base.get(k, 0))
		var f := float(flat.get(k, 0))
		out[k] = compute_stat(b, plus, f, evo)
	return out


static func infer_base_stat(current: float, plus: int, flat: float, evo: float) -> int:
	var p := clampi(plus, PLUS_MIN, PLUS_MAX)
	var m := evo if evo != 0.0 else 1.0
	var denom := 1.0 + percent_per_plus() * float(p)
	if denom == 0.0:
		return int(roundf(current))
	var inner := current / m - flat * float(p)
	return maxi(0, int(roundf(inner / denom)))


static func normalize_item(item: Dictionary) -> Dictionary:
	if str(item.get("slot", "")).strip_edges() == "":
		return item
	ensure_loaded()
	item["slot"] = canonical_slot(str(item.get("slot", "")))
	var plus := plus_of(item)
	item["forge"] = plus
	item["plus"] = plus
	item["compose"] = maxi(0, plus - REFINE_MAX)
	item["sockets"] = clampi(int(item.get("sockets", 0)), 0, 2)
	if not (item.get("gems", null) is Array):
		item["gems"] = []
	var nivel := rarity_level(item)
	if bool(item.get("evoluido", false)):
		nivel = maxi(nivel, 8)
	# Transcendente legado vira Celestial no mesmo nível, sem mudar mult_evo.
	item["raridade_nivel"] = nivel
	item["raridade"] = rarity_id(nivel)
	item["mult_evo"] = mult_evo_for_level(nivel)
	if nivel >= 8:
		item["evoluido"] = true
	if item.get("stats", null) is Dictionary:
		item["stats"] = normalize_stats(item["stats"])
	else:
		item["stats"] = {}
	if item.get("stats_base", null) is Dictionary and not (item["stats_base"] as Dictionary).is_empty():
		item["stats_base"] = normalize_stats(item["stats_base"])
	else:
		if plus <= 0:
			item["stats_base"] = (item["stats"] as Dictionary).duplicate(true)
		else:
			item["stats_base"] = _infer_base_dict(item)
	item["flat"] = flat_stats_of(item)
	item["stats"] = compute_item_stats(item, true)
	# Campos avançados: defaults para saves antigos. A fórmula base acima não muda.
	item["pd"] = clampi(int(item.get("pd", 0)), 0, 5)
	item["bencao"] = clampi(int(item.get("bencao", item.get("bless", 0))), 0, 4)
	item["grau"] = clampi(int(item.get("grau", 0)), 0, 5)
	if item.has("classe"):
		var cls := str(item.get("classe", "")).strip_edges()
		if cls != "":
			item["classe"] = normalize_class(cls)
	return item


static func _infer_base_dict(item: Dictionary) -> Dictionary:
	var current := normalize_stats(item.get("stats", {}))
	var flat := flat_stats_of(item)
	var plus := plus_of(item)
	var evo := mult_evo(item)
	var base: Dictionary = {}
	var keys: Dictionary = {}
	for k in current:
		keys[k] = true
	for k in flat:
		keys[k] = true
	for k in keys:
		base[k] = infer_base_stat(float(current.get(k, 0)), plus, float(flat.get(k, 0)), evo)
	return base


static func can_class_equip(item: Dictionary, classe: String) -> bool:
	var need := str(item.get("classe", "")).strip_edges()
	if need == "":
		return true
	return normalize_class(need) == normalize_class(classe)


static func catalog_items() -> Array:
	ensure_loaded()
	var items := _read_json(ITEMS_PATH)
	var out: Array = []
	for cat in ["weapons", "armor", "accessories", "special"]:
		var arr: Variant = items.get(cat, [])
		if arr is Array:
			for it in arr:
				if it is Dictionary:
					out.append((it as Dictionary).duplicate(true))
	return out


static func find_catalog_item(item_id: String) -> Dictionary:
	for it in catalog_items():
		if str(it.get("id", "")) == item_id:
			return it
	return {}
