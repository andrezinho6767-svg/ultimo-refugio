extends RefCounted
class_name CostumeSystem
# Trajes em camada própria. Não ocupam os 15 slots de equipamento.

const DATA_PATH := "res://data/trajes.json"
const GARMENTS_PATH := "res://data/garments.json"
const VARIANTS_PATH := "res://data/garment_variants.json"

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")

static var _loaded: bool = false
static var data: Dictionary = {}
static var catalog: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	reload()


static func reload() -> void:
	data = _read_json(DATA_PATH)
	catalog = {}
	var raw: Variant = data.get("catalogo", {})
	if raw is Dictionary:
		for cid in raw:
			if raw[cid] is Dictionary:
				catalog[str(cid)] = _normalize_def(str(cid), raw[cid])
	_merge_source(_read_json(GARMENTS_PATH), "garments.json")
	_merge_source(_read_json(VARIANTS_PATH), "garment_variants.json")
	_loaded = true


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func _merge_source(source: Dictionary, origem: String) -> void:
	for cid in source:
		var key := str(cid)
		if catalog.has(key):
			continue
		if source[cid] is Dictionary:
			catalog[key] = _from_legacy(key, source[cid], origem)


static func _normalize_def(cid: String, raw: Dictionary) -> Dictionary:
	var classes: Array[String] = []
	var raw_cls: Variant = raw.get("classe", [])
	if raw_cls is Array:
		for c in raw_cls:
			classes.append(_ItemStats.normalize_class(str(c)))
	elif str(raw_cls).strip_edges() != "":
		classes.append(_ItemStats.normalize_class(str(raw_cls)))
	return {
		"id": cid,
		"nome": str(raw.get("nome", cid)),
		"classe": classes,
		"condicao": str(raw.get("condicao", "")),
		"bonus_pct": _stat_map(raw.get("bonus_pct", {})),
		"bonus_flat": _stat_map(raw.get("bonus_flat", {})),
		"origem": str(raw.get("origem", "")),
	}


static func _from_legacy(cid: String, raw: Dictionary, origem: String) -> Dictionary:
	var pct: Dictionary = {}
	var flat: Dictionary = {}
	var bonus: Variant = raw.get("bonus", {})
	var threshold := float(data.get("bonus_percentual_se_abs_menor_que", 1.0))
	if bonus is Dictionary:
		for k in bonus:
			var stat := _ItemStats.canonical_stat(str(k))
			if stat == "atk_mag":
				stat = "atk"
			if stat == "mana":
				continue
			var value := float(bonus[k])
			if absf(value) < threshold:
				pct[stat] = value
			else:
				flat[stat] = value
	var def := {
		"nome": raw.get("nome", cid),
		"classe": raw.get("classe", []),
		"condicao": raw.get("condicao", ""),
		"bonus_pct": pct,
		"bonus_flat": flat,
		"origem": origem,
	}
	return _normalize_def(cid, def)


static func _stat_map(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for k in raw:
			out[_ItemStats.canonical_stat(str(k))] = float(raw[k])
	return out


static func ids() -> Array[String]:
	ensure_loaded()
	var out: Array[String] = []
	for cid in catalog:
		out.append(str(cid))
	out.sort()
	return out


static func def_of(costume_id: String) -> Dictionary:
	ensure_loaded()
	var raw: Variant = catalog.get(costume_id.strip_edges().to_lower(), {})
	return raw if raw is Dictionary else {}


static func is_valid(costume_id: String) -> bool:
	return not def_of(costume_id).is_empty()


static func class_allows(costume_id: String, classe: String) -> bool:
	var def := def_of(costume_id)
	if def.is_empty():
		return false
	var classes: Variant = def.get("classe", [])
	if not (classes is Array) or (classes as Array).is_empty():
		return true
	var canon := _ItemStats.normalize_class(classe)
	for c in classes:
		if str(c) == canon:
			return true
	return false


static func condition_met(costume_id: String, weapon: Dictionary) -> bool:
	var cond := str(def_of(costume_id).get("condicao", "")).strip_edges().to_lower()
	if cond == "":
		return true
	if cond.begins_with("arma+"):
		var need := int(cond.substr(5))
		if weapon.is_empty():
			return false
		return _ItemStats.plus_of(weapon) >= need
	return true


static func apply_bonus(totals: Dictionary, costume_id: String, classe: String, weapon: Dictionary) -> Dictionary:
	var out := totals.duplicate(true)
	if costume_id == "" or not is_valid(costume_id):
		return out
	if not class_allows(costume_id, classe):
		return out
	if not condition_met(costume_id, weapon):
		return out
	var def := def_of(costume_id)
	var flat: Dictionary = def.get("bonus_flat", {})
	var pct: Dictionary = def.get("bonus_pct", {})
	for k in flat:
		out[k] = int(out.get(k, 0)) + int(roundf(float(flat[k])))
	for k in pct:
		var cur := float(out.get(k, 0))
		out[k] = int(roundf(cur * (1.0 + float(pct[k]))))
	return out


static func save_keys() -> Dictionary:
	ensure_loaded()
	var raw: Variant = data.get("persistencia", {})
	if raw is Dictionary:
		return raw
	return {"equipado": "traje", "possuidos": "trajes"}
