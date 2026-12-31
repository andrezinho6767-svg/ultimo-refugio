extends RefCounted
class_name ItemAdvanced
# Tabelas e bônus dos sistemas avançados de item (mapa v99).
# A fórmula base de ItemStats permanece intacta; estes bônus entram depois.

const DATA_PATH := "res://data/itens_avancados.json"
const GEMS_PATH := "res://data/gems.json"
const GEM_VARIANTS_PATH := "res://data/gem_variants.json"
const BLESSING_PATH := "res://data/blessing.json"
const MATERIALS_PATH := "res://data/materials.json"

const GEM_IDS: Array[String] = ["dragao", "fenix", "tartaruga", "furia"]
const SPIRIT_ATTRS: Array[String] = ["atk", "def", "vida", "vel"]
const FRAG_IDS: Array[String] = ["frag_menor", "frag_medio", "frag_maior"]

static var _loaded: bool = false
static var data: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	reload()


static func reload() -> void:
	data = _read_json(DATA_PATH)
	_loaded = true


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func section(name: String) -> Dictionary:
	ensure_loaded()
	var raw: Variant = data.get(name, {})
	return raw if raw is Dictionary else {}


static func pd_max() -> int:
	return int(section("pedra_encaixada").get("max", 5))


static func bless_max() -> int:
	return int(section("bencao").get("max", 4))


static func quality_max() -> int:
	return int(section("polimento").get("max", 5))


static func spirit_max() -> int:
	return int(section("espiritual").get("max", 20))


static func grau_max() -> int:
	return int(section("grau").get("max", 5))


static func gem_grade_max() -> int:
	return int(section("gemas").get("grau_max", 5))


static func gem_fuse_need() -> int:
	return int(section("gemas").get("fusao_quantidade", 3))


static func spirit_attrs() -> Array[String]:
	var raw: Variant = section("espiritual").get("atributos", SPIRIT_ATTRS)
	var out: Array[String] = []
	if raw is Array:
		for a in raw:
			out.append(str(a))
	return out if not out.is_empty() else SPIRIT_ATTRS.duplicate()


static func canonical_spirit_attr(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	var aliases: Variant = section("espiritual").get("aliases", {})
	if aliases is Dictionary and aliases.has(key):
		key = str(aliases[key])
	return key if spirit_attrs().has(key) else ""


static func pd_level_row(next_level: int) -> Dictionary:
	var niveis: Variant = section("pedra_encaixada").get("niveis", {})
	if niveis is Dictionary:
		var row: Variant = niveis.get(str(next_level), {})
		return row if row is Dictionary else {}
	return {}


static func bless_level_row(next_level: int) -> Dictionary:
	var niveis: Variant = section("bencao").get("niveis", {})
	if niveis is Dictionary:
		var row: Variant = niveis.get(str(next_level), {})
		return row if row is Dictionary else {}
	return {}


static func polish_level_row(next_level: int) -> Dictionary:
	var niveis: Variant = section("polimento").get("niveis", {})
	if niveis is Dictionary:
		var row: Variant = niveis.get(str(next_level), {})
		return row if row is Dictionary else {}
	return {}


static func grau_level_row(next_level: int) -> Dictionary:
	var niveis: Variant = section("grau").get("niveis", {})
	if niveis is Dictionary:
		var row: Variant = niveis.get(str(next_level), {})
		return row if row is Dictionary else {}
	return {}


static func spirit_gold_cost(current: int) -> int:
	var cfg := section("espiritual")
	return int(cfg.get("ouro_base", 50)) + int(cfg.get("ouro_por_nivel", 30)) * current


static func spirit_essence_cost() -> int:
	return int(section("espiritual").get("custo_essencia", 1))


static func dismantle_yield(rarity: int, grau: int) -> Dictionary:
	var table: Variant = section("fragmentos_item").get("desmonte_por_raridade", {})
	var base: Dictionary = {"frag_menor": 0, "frag_medio": 0, "frag_maior": 0}
	if table is Dictionary:
		var row: Variant = table.get(str(clampi(rarity, 0, 10)), {})
		if row is Dictionary:
			for k in FRAG_IDS:
				base[k] = int(row.get(k, 0))
	var extra: Variant = section("fragmentos_item").get("desmonte_extra_por_grau", {})
	if extra is Dictionary:
		for k in FRAG_IDS:
			base[k] = int(base[k]) + int(extra.get(k, 0)) * maxi(0, grau)
	return base


static func fragment_convert_row(frag_id: String) -> Dictionary:
	var conv: Variant = section("fragmentos_item").get("conversao", {})
	if conv is Dictionary:
		var row: Variant = conv.get(frag_id, {})
		return row if row is Dictionary else {}
	return {}


static func parse_gem(raw: String) -> Dictionary:
	var key := raw.strip_edges().to_lower()
	if key == "":
		return {}
	for gid in GEM_IDS:
		if key == gid or key == gid + "_1":
			return {"id": gid, "grau": 1, "key": gid}
		if key == gid + "_maior" or key == gid + "_2":
			return {"id": gid, "grau": 2, "key": gid + "_maior"}
		for g in range(3, gem_grade_max() + 1):
			if key == "%s_%d" % [gid, g]:
				return {"id": gid, "grau": g, "key": "%s_%d" % [gid, g]}
	return {}


static func gem_storage_key(gem_id: String, grau: int) -> String:
	var parsed := parse_gem(gem_id)
	var gid := str(parsed.get("id", gem_id.strip_edges().to_lower()))
	if not GEM_IDS.has(gid):
		return ""
	var g := clampi(grau, 1, gem_grade_max())
	if g <= 1:
		return gid
	if g == 2:
		return gid + "_maior"
	return "%s_%d" % [gid, g]


static func gem_bonus(gem_key: String) -> Dictionary:
	var parsed := parse_gem(gem_key)
	if parsed.is_empty():
		return {}
	var gid := str(parsed["id"])
	var grau := int(parsed["grau"])
	var table: Variant = section("gemas").get("bonus_por_grau", {})
	var bonus := 0.0
	if table is Dictionary and table.get(gid, null) is Array:
		var arr: Array = table[gid]
		var idx := clampi(grau, 1, arr.size()) - 1
		bonus = float(arr[idx])
	var gems := _read_json(GEMS_PATH)
	var stat := "atk"
	if gems.get(gid, null) is Dictionary:
		var tipo := str(gems[gid].get("tipo", ""))
		if gid == "tartaruga" or tipo == "reducao":
			stat = "def"
		elif gid == "furia" or tipo == "crit":
			stat = "crit"
		else:
			stat = "atk"
	var mats := _read_json(MATERIALS_PATH)
	if mats.get("gemas", null) is Dictionary and mats["gemas"].get(gid, null) is Dictionary:
		stat = str(mats["gemas"][gid].get("stat", stat))
	return {"id": gid, "grau": grau, "key": str(parsed["key"]), "bonus": bonus, "stat": stat}


static func all_gem_storage_keys() -> Array[String]:
	var out: Array[String] = []
	for gid in GEM_IDS:
		for g in range(1, gem_grade_max() + 1):
			out.append(gem_storage_key(gid, g))
	return out


static func normalize_fields(item: Dictionary) -> Dictionary:
	ensure_loaded()
	item["pd"] = clampi(int(item.get("pd", 0)), 0, pd_max())
	item["bencao"] = clampi(int(item.get("bencao", item.get("bless", 0))), 0, bless_max())
	var q: Variant = item.get("qualidade", 0)
	if q is int or q is float:
		item["qualidade"] = clampi(int(q), 0, quality_max())
		item["qualidade_nivel"] = int(item["qualidade"])
	elif item.has("qualidade_nivel"):
		item["qualidade_nivel"] = clampi(int(item.get("qualidade_nivel", 0)), 0, quality_max())
	else:
		item["qualidade_nivel"] = 0
	item["grau"] = clampi(int(item.get("grau", 0)), 0, grau_max())
	var spirit: Dictionary = {}
	var raw_spirit: Variant = item.get("espiritual", {})
	if raw_spirit is Dictionary:
		spirit = (raw_spirit as Dictionary).duplicate(true)
	for attr in spirit_attrs():
		var from_dict := int(spirit.get(attr, 0))
		var from_legacy := int(item.get("esp_" + attr, 0))
		var from_refino := 0
		if item.get("refino", null) is Dictionary:
			from_refino = int(item["refino"].get(attr, 0))
		var value := clampi(maxi(from_dict, maxi(from_legacy, from_refino)), 0, spirit_max())
		spirit[attr] = value
		item["esp_" + attr] = value
	item["espiritual"] = spirit
	if item.get("gems", null) is Array:
		var gems: Array = []
		for g in item["gems"]:
			var parsed := parse_gem(str(g))
			if not parsed.is_empty():
				gems.append(str(parsed["key"]) if int(parsed["grau"]) > 1 else str(parsed["id"]))
			elif str(g) != "":
				gems.append(str(g))
		item["gems"] = gems
	return item


static func apply_bonuses(item: Dictionary, stats: Dictionary) -> Dictionary:
	ensure_loaded()
	var out := stats.duplicate(true)
	var quality := 0
	var q: Variant = item.get("qualidade", item.get("qualidade_nivel", 0))
	if q is int or q is float:
		quality = clampi(int(q), 0, quality_max())
	elif item.has("qualidade_nivel"):
		quality = clampi(int(item.get("qualidade_nivel", 0)), 0, quality_max())
	var pd := clampi(int(item.get("pd", 0)), 0, pd_max())
	var grau := clampi(int(item.get("grau", 0)), 0, grau_max())
	var bless := clampi(int(item.get("bencao", 0)), 0, bless_max())
	var q_bonus := float(section("polimento").get("bonus_por_nivel", 0.03)) * float(quality)
	var pd_bonus := float(section("pedra_encaixada").get("bonus_por_nivel", 0.04)) * float(pd)
	var g_bonus := float(section("grau").get("bonus_por_nivel", 0.05)) * float(grau)
	var bless_bonus := float(section("bencao").get("bonus_def_vida_por_nivel", 0.02)) * float(bless)
	var mult_all := (1.0 + q_bonus) * (1.0 + pd_bonus) * (1.0 + g_bonus)
	for k in out.keys():
		var cur := float(out[k])
		var scaled := cur * mult_all
		if str(k) == "def" or str(k) == "vida":
			scaled *= 1.0 + bless_bonus
		out[k] = int(roundf(scaled)) if absf(scaled) >= 1.0 or scaled == 0.0 else scaled
	var spirit: Dictionary = item.get("espiritual", {}) if item.get("espiritual", {}) is Dictionary else {}
	var flat := int(section("espiritual").get("flat_por_nivel", 1))
	for attr in spirit_attrs():
		var lv := clampi(int(spirit.get(attr, item.get("esp_" + attr, 0))), 0, spirit_max())
		if lv <= 0:
			continue
		out[attr] = int(out.get(attr, 0)) + lv * flat
	return out
