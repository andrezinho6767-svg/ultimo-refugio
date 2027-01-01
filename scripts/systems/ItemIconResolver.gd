extends RefCounted
class_name ItemIconResolver
## Resolve ícones de itens, materiais, gemas, moedas, consumíveis e trajes.
## Lê data/icones_itens.json e só devolve caminho de arquivo que existe em res://.
## Não altera UI: o IconCatalog visual pode passar a consultar este resolvedor.

const MAP_PATH := "res://data/icones_itens.json"
const DEFAULT_ROOTS: PackedStringArray = ["res://assets/icons", "res://ui/icons"]
const DEFAULT_EXTS: PackedStringArray = [".webp", ".png"]

static var _loaded: bool = false
static var _map: Dictionary = {}
static var _path_cache: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	reload()


static func reload() -> void:
	_map = _read_json(MAP_PATH)
	_path_cache.clear()
	_loaded = true


static func mapped_ids() -> PackedStringArray:
	ensure_loaded()
	var out: PackedStringArray = []
	var ids: Variant = _map.get("ids", {})
	if ids is Dictionary:
		for k in ids:
			out.append(str(k))
	return out


static func ids_without_own_art() -> PackedStringArray:
	ensure_loaded()
	var out: PackedStringArray = []
	var listed: Variant = _map.get("sem_arte_propria", [])
	if listed is Array:
		for v in listed:
			out.append(str(v))
	return out


static func has_own_art(item_id: String) -> bool:
	ensure_loaded()
	var def := _id_def(item_id)
	if def.is_empty():
		return false
	return bool(def.get("proprio", false))


static func path_for_id(item_id: String, categoria: String = "") -> String:
	ensure_loaded()
	var key := _canon_id(item_id)
	if key == "":
		return _fallback_path(categoria if categoria != "" else "material")
	var cache_key := "%s|%s" % [key, categoria]
	if _path_cache.has(cache_key):
		return str(_path_cache[cache_key])
	var path := ""
	var def := _id_def(key)
	if not def.is_empty():
		path = _first_existing(str(def.get("pasta", "r")), str(def.get("arquivo", key)))
		if categoria == "":
			categoria = str(def.get("categoria", ""))
	if path == "":
		path = _path_for_gem_grade(key)
	if path == "":
		path = _path_for_stone(key)
	if path == "":
		path = _fallback_path(categoria if categoria != "" else _guess_category(key))
	if path == "" and not art_roots_present():
		path = intended_path_for_id(key, categoria)
		if path == "":
			path = _intended_fallback(categoria if categoria != "" else _guess_category(key))
	_path_cache[cache_key] = path
	return path


static func path_for_item(raw: Variant, class_hint: String = "") -> String:
	ensure_loaded()
	var item := _as_dict(raw)
	if item.is_empty():
		return ""
	var categoria := str(item.get("categoria", item.get("cat", item.get("tipo", "")))).to_lower()
	var item_id := _item_id_of(item)
	if item_id != "":
		var by_id := path_for_id(item_id, categoria)
		if by_id != "":
			return by_id
	var slot := str(item.get("slot", "")).strip_edges().to_lower()
	if slot != "" or categoria == "equipamento":
		var equip := path_for_equipment(item, class_hint)
		if equip != "":
			return equip
	if categoria == "gema" or str(item.get("gem_id", "")) != "":
		return path_for_id(str(item.get("gem_id", item_id)), "gema")
	if categoria == "consumivel" or str(item.get("efeito", "")) != "":
		return _path_for_consumable(item)
	if categoria == "material" or str(item.get("mat_id", "")) != "":
		return path_for_id(str(item.get("mat_id", item_id)), "material")
	var nome := str(item.get("nome", ""))
	var by_name := _id_from_name(nome)
	if by_name != "":
		return path_for_id(by_name, categoria)
	return _fallback_path(categoria if categoria != "" else "consumivel")


static func path_for_equipment(raw: Variant, class_hint: String = "") -> String:
	ensure_loaded()
	var item := _as_dict(raw)
	var slot := str(item.get("slot", item.get("tipo", ""))).strip_edges().to_lower()
	var slots: Dictionary = _map.get("slots", {})
	var prefix := str(slots.get(slot, slot))
	if prefix == "":
		return _fallback_path("equipamento")
	var rar := _rarity_key(str(item.get("raridade", item.get("qualidade", "comum"))))
	var tiers: Array = []
	var rarity_tiers: Variant = _map.get("raridade_tiers", {})
	if rarity_tiers is Dictionary:
		tiers = (rarity_tiers as Dictionary).get(rar, ["n0", "n1", "1"])
	var names: PackedStringArray = []
	if prefix == "arma":
		var cls := class_hint.strip_edges().to_lower()
		if cls == "":
			cls = str(item.get("classe", "warrior")).strip_edges().to_lower()
		if cls == "":
			cls = "warrior"
		for tier in tiers:
			names.append("arma-%s-%s" % [cls, str(tier)])
		for tier in tiers:
			names.append("arma-warrior-%s" % str(tier))
	else:
		for tier in tiers:
			names.append("%s-x-%s" % [prefix, str(tier)])
	var found := _first_existing_many("i", names)
	if found == "":
		found = _first_with_prefix("i", prefix + "-")
	if found == "":
		found = _fallback_path("traje" if slot == "traje" else "equipamento")
	if found == "" and not art_roots_present():
		found = _intended_fallback("traje" if slot == "traje" else "equipamento")
	return found


static func file_exists(path: String) -> bool:
	if path == "":
		return false
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


static func art_roots_present() -> bool:
	ensure_loaded()
	var roots: Array = _map.get("raizes", DEFAULT_ROOTS)
	for root in roots:
		if DirAccess.open(str(root)) != null:
			return true
	return false


static func _intended_fallback(categoria: String) -> String:
	ensure_loaded()
	var fallbacks: Variant = _map.get("fallbacks", {})
	var key := categoria if categoria != "" else "material"
	if fallbacks is Dictionary and (fallbacks as Dictionary).has(key) and (fallbacks as Dictionary)[key] is Dictionary:
		var def: Dictionary = (fallbacks as Dictionary)[key]
		var roots: Array = _map.get("raizes", DEFAULT_ROOTS)
		var exts: Array = _map.get("extensoes", DEFAULT_EXTS)
		if roots.is_empty() or exts.is_empty():
			return ""
		return "%s/%s/%s%s" % [str(roots[roots.size() - 1]), str(def.get("pasta", "r")), str(def.get("arquivo", "")), str(exts[0])]
	return ""


static func intended_path_for_id(item_id: String, categoria: String = "") -> String:
	## Caminho mapeado mesmo quando a arte ainda não está nesta branch.
	ensure_loaded()
	var key := _canon_id(item_id)
	var def := _id_def(key)
	if def.is_empty():
		return ""
	var pasta := str(def.get("pasta", "r"))
	var arquivo := str(def.get("arquivo", key))
	var roots: Array = _map.get("raizes", DEFAULT_ROOTS)
	var exts: Array = _map.get("extensoes", DEFAULT_EXTS)
	if roots.is_empty() or exts.is_empty() or arquivo == "":
		return ""
	return "%s/%s/%s%s" % [str(roots[roots.size() - 1]), pasta, arquivo, str(exts[0])]


static func _path_for_consumable(item: Dictionary) -> String:
	var item_id := _item_id_of(item)
	if item_id != "":
		var mapped := path_for_id(item_id, "consumivel")
		if mapped != "":
			return mapped
	var by_name := _id_from_name(str(item.get("nome", "")))
	if by_name != "":
		return path_for_id(by_name, "consumivel")
	var efeito := str(item.get("efeito", "")).to_lower()
	var nome := str(item.get("nome", "")).to_lower()
	if efeito == "cura" or "vida" in nome:
		return path_for_id("pocao_vida", "consumivel")
	if efeito in ["mana", "energia"] or "mana" in nome:
		return path_for_id("pocao_mana", "consumivel")
	if "elixir" in nome or efeito.begins_with("atk"):
		return path_for_id("elixir_forca", "consumivel")
	return _fallback_path("consumivel")


static func _path_for_gem_grade(item_id: String) -> String:
	var parsed := _parse_gem(item_id)
	if parsed.is_empty():
		return ""
	var base := str(parsed["id"])
	var grau := int(parsed["grau"])
	var lv := 0
	if grau >= 3:
		lv = 2
	elif grau == 2:
		lv = 1
	var path := _first_existing("r", "gema-%s-%d" % [base, lv])
	if path == "":
		path = _first_existing("r", "gema-%s-0" % base)
	if path == "":
		path = _fallback_path("gema")
	return path


static func _path_for_stone(item_id: String) -> String:
	var key := item_id.strip_edges().to_lower()
	if key == "pedra" or key == "pedra_1" or key == "pedra_plus":
		return _first_existing("r", "pedra1")
	if key.begins_with("pedra_"):
		var n := key.trim_prefix("pedra_")
		if n.is_valid_int():
			var path := _first_existing("r", "pedra%s" % n)
			if path != "":
				return path
	if key.begins_with("pedra"):
		return _fallback_path("pedra")
	return ""


static func _parse_gem(item_id: String) -> Dictionary:
	ensure_loaded()
	var key := item_id.strip_edges().to_lower()
	var bases: Array = _map.get("gemas_base", ["dragao", "fenix", "tartaruga", "furia"])
	for base_v in bases:
		var base := str(base_v)
		if key == base:
			return {"id": base, "grau": 1}
		if key == "%s_maior" % base:
			return {"id": base, "grau": 2}
		if key.begins_with(base + "_"):
			var suffix := key.trim_prefix(base + "_")
			if suffix.is_valid_int():
				return {"id": base, "grau": int(suffix)}
	return {}


static func _id_def(item_id: String) -> Dictionary:
	var ids: Variant = _map.get("ids", {})
	if not (ids is Dictionary):
		return {}
	var key := _canon_id(item_id)
	if (ids as Dictionary).has(key) and (ids as Dictionary)[key] is Dictionary:
		return (ids as Dictionary)[key]
	return {}


static func _canon_id(item_id: String) -> String:
	return item_id.strip_edges().to_lower()


static func _item_id_of(item: Dictionary) -> String:
	for field in ["icone_id", "mat_id", "gem_id", "id"]:
		var v := str(item.get(field, "")).strip_edges()
		if v != "":
			return v
	return _id_from_name(str(item.get("nome", "")))


static func _id_from_name(nome: String) -> String:
	ensure_loaded()
	var nomes: Variant = _map.get("nomes", {})
	if nomes is Dictionary and (nomes as Dictionary).has(nome):
		return str((nomes as Dictionary)[nome])
	var lower := nome.strip_edges().to_lower()
	if nomes is Dictionary:
		for k in nomes:
			if str(k).to_lower() == lower:
				return str((nomes as Dictionary)[k])
	return ""


static func _guess_category(item_id: String) -> String:
	var key := item_id.to_lower()
	if _parse_gem(key).size() > 0:
		return "gema"
	if key.begins_with("pedra"):
		return "material"
	if key in ["ouro", "jade", "cristais", "cristal", "pb", "pontos_espirituais", "esp"]:
		return "moeda"
	if key.begins_with("pocao") or key.begins_with("elixir"):
		return "consumivel"
	return "material"


static func _rarity_key(raw: String) -> String:
	var r := raw.strip_edges().to_lower()
	r = r.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o")
	if r.is_valid_int():
		return "comum"
	var aliases := {
		"normal": "comum",
		"common": "comum",
		"uncommon": "incomum",
		"refinado": "incomum",
		"rare": "raro",
		"unico": "raro",
		"epic": "epico",
		"legendary": "lendario",
		"mythic": "divino",
		"mitico": "divino",
	}
	return str(aliases.get(r, r if r != "" else "comum"))


static func _fallback_path(categoria: String) -> String:
	var fallbacks: Variant = _map.get("fallbacks", {})
	var key := categoria if categoria != "" else "material"
	if fallbacks is Dictionary and (fallbacks as Dictionary).has(key) and (fallbacks as Dictionary)[key] is Dictionary:
		var def: Dictionary = (fallbacks as Dictionary)[key]
		var path := _first_existing(str(def.get("pasta", "r")), str(def.get("arquivo", "")))
		if path != "":
			return path
	if key != "material":
		return _fallback_path("material")
	return _first_existing("r", "materiais")


static func _first_existing(pasta: String, arquivo: String) -> String:
	if arquivo.strip_edges() == "":
		return ""
	return _first_existing_many(pasta, [arquivo])


static func _first_existing_many(pasta: String, arquivos: Array) -> String:
	var roots: Array = _map.get("raizes", DEFAULT_ROOTS)
	var exts: Array = _map.get("extensoes", DEFAULT_EXTS)
	for raw_name in arquivos:
		var stem := str(raw_name).strip_edges()
		if stem == "":
			continue
		for root in roots:
			for ext in exts:
				var path := "%s/%s/%s%s" % [str(root), pasta, stem, str(ext)]
				if file_exists(path):
					return path
	return ""


static func _first_with_prefix(pasta: String, prefix: String) -> String:
	var roots: Array = _map.get("raizes", DEFAULT_ROOTS)
	for root in roots:
		var dir_path := "%s/%s" % [str(root), pasta]
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.begins_with(prefix) and not fname.ends_with(".import"):
				var path := "%s/%s" % [dir_path, fname]
				if file_exists(path):
					dir.list_dir_end()
					return path
			fname = dir.get_next()
		dir.list_dir_end()
	return ""


static func _as_dict(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		return raw
	if raw != null and typeof(raw) == TYPE_OBJECT:
		if raw.has_method("to_dict"):
			var converted: Variant = raw.call("to_dict")
			if converted is Dictionary:
				return converted
		var out := {}
		for field in ["uid", "id", "nome", "categoria", "slot", "tipo", "raridade", "qualidade",
				"stats", "efeito", "valor", "mat_id", "gem_id", "classe", "forge"]:
			if field in raw:
				out[field] = raw.get(field)
		return out
	return {}


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}
