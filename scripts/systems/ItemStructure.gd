extends RefCounted
class_name ItemStructure
## Normaliza dicionários de item para a estrutura mínima esperada pelos consumidores:
## nome, icone, slot, raridade, stats, categoria. Não grava save e não altera UI.

const ItemIconResolver := preload("res://scripts/systems/ItemIconResolver.gd")
const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")

const SLOT_ALIASES := {
	"elmo": "capacete",
	"escudo": "secundaria",
	"helmet": "capacete",
	"armor": "armadura",
	"weapon": "arma",
	"boots": "botas",
	"ring": "anel",
	"necklace": "colar",
}

const RARITY_ALIASES := {
	"normal": "comum",
	"common": "comum",
	"uncommon": "incomum",
	"refinado": "incomum",
	"rare": "raro",
	"unico": "raro",
	"único": "raro",
	"epic": "epico",
	"épico": "epico",
	"legendary": "lendario",
	"lendário": "lendario",
	"mythic": "divino",
	"mitico": "divino",
	"mítico": "divino",
}

const STAT_ALIASES := {
	"hp": "vida",
	"health": "vida",
	"speed": "vel",
	"spd": "vel",
	"attack": "atk",
	"defense": "def",
}


static func normalize(raw: Variant, index: int = -1) -> Dictionary:
	var item: Dictionary = {}
	if raw is Dictionary:
		item = (raw as Dictionary).duplicate(true)
	elif raw != null and typeof(raw) == TYPE_OBJECT and raw.has_method("to_dict"):
		var converted: Variant = raw.call("to_dict")
		if converted is Dictionary:
			item = (converted as Dictionary).duplicate(true)
	if item.is_empty() and not (raw is Dictionary):
		item = {}

	_fill_ids(item)
	_hydrate_from_catalog(item)
	item["categoria"] = classify(item)
	item["nome"] = _resolve_name(item)
	item["slot"] = canonical_slot(str(item.get("slot", "")))
	if item["categoria"] == "equipamento" and str(item["slot"]) == "":
		item["slot"] = _infer_slot_from_name(str(item["nome"]))
	item["raridade"] = rarity_id(item)
	item["stats"] = normalize_stats(item.get("stats", {}))
	if not item.has("forge"):
		item["forge"] = int(item.get("plus", item.get("nivel", 0)))
	item["forge"] = maxi(0, int(item.get("forge", 0)))
	item["plus"] = int(item["forge"])
	if not item.has("quantidade"):
		item["quantidade"] = maxi(1, int(item.get("qtd", 1)))
	if str(item.get("uid", "")) == "":
		item["uid"] = "%s_%d_%s" % [str(item["categoria"]), index, str(item["nome"])]
	var icone := ItemIconResolver.path_for_item(item)
	item["icone"] = icone
	item["icone_existe"] = ItemIconResolver.file_exists(icone)
	item["icone_proprio"] = ItemIconResolver.has_own_art(_icon_id(item))
	return item


static func is_complete(item: Dictionary) -> bool:
	if str(item.get("nome", "")).strip_edges() == "":
		return false
	if str(item.get("raridade", "")).strip_edges() == "":
		return false
	if not (item.get("stats", null) is Dictionary):
		return false
	var icone := str(item.get("icone", ""))
	if icone == "":
		return false
	if ItemIconResolver.art_roots_present() and not ItemIconResolver.file_exists(icone):
		return false
	if not ItemIconResolver.art_roots_present() and not icone.begins_with("res://"):
		return false
	if str(item.get("categoria", "")) == "equipamento" and str(item.get("slot", "")).strip_edges() == "":
		return false
	return true


static func classify(item: Dictionary) -> String:
	var cat := str(item.get("categoria", item.get("cat", ""))).to_lower()
	if cat in ["equipamento", "consumivel", "material", "gema", "moeda", "traje"]:
		return cat
	var tipo := str(item.get("tipo", "")).to_lower()
	if tipo in ["equipamento", "consumivel", "material", "gema", "moeda", "traje"]:
		return tipo
	if str(item.get("slot", "")) != "":
		return "equipamento"
	if str(item.get("gem_id", "")) != "" or tipo == "gema":
		return "gema"
	if str(item.get("mat_id", item.get("id", ""))) != "" and tipo == "material":
		return "material"
	if str(item.get("efeito", "")) != "":
		return "consumivel"
	var nome := str(item.get("nome", "")).to_lower()
	if "poção" in nome or "pocao" in nome or "elixir" in nome:
		return "consumivel"
	if "gema" in nome:
		return "gema"
	if "pedra" in nome or "fragmento" in nome or "frag" in nome:
		return "material"
	if "traje" in nome or "manto" in nome or "veste" in nome:
		return "traje"
	return "consumivel"


static func canonical_slot(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	if key == "":
		return ""
	return str(SLOT_ALIASES.get(key, key))


static func rarity_id(item: Dictionary) -> String:
	var raw: Variant = item.get("raridade", null)
	if raw == null or str(raw).strip_edges() == "":
		var q: Variant = item.get("qualidade", "comum")
		if q is int or q is float:
			raw = "comum"
		else:
			raw = q
	if raw is int or raw is float:
		return "comum"
	var key := str(raw).strip_edges().to_lower()
	key = str(RARITY_ALIASES.get(key, key))
	if key == "":
		return "comum"
	return key


static func normalize_stats(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	for k in raw:
		var ck := str(STAT_ALIASES.get(str(k).to_lower(), str(k)))
		out[ck] = raw[k]
	return out


static func _fill_ids(item: Dictionary) -> void:
	var item_id := str(item.get("id", "")).strip_edges()
	var mat_id := str(item.get("mat_id", "")).strip_edges()
	var gem_id := str(item.get("gem_id", "")).strip_edges()
	if mat_id == "" and item_id != "" and classify(item) in ["material", "moeda", "consumivel"]:
		item["mat_id"] = item_id
		mat_id = item_id
	if gem_id == "" and item_id != "" and classify(item) == "gema":
		item["gem_id"] = item_id
	if item_id == "":
		if mat_id != "":
			item["id"] = mat_id
		elif gem_id != "":
			item["id"] = gem_id


static func _resolve_name(item: Dictionary) -> String:
	var nome := str(item.get("nome", "")).strip_edges()
	if nome != "" and nome != "Item":
		return nome
	var catalog_name := _catalog_name(item)
	if catalog_name != "":
		return catalog_name
	var slot := canonical_slot(str(item.get("slot", "")))
	if slot != "":
		return slot.capitalize()
	var item_id := str(item.get("id", item.get("mat_id", item.get("gem_id", ""))))
	if item_id != "":
		return item_id.capitalize()
	return "Item"


static func _hydrate_from_catalog(item: Dictionary) -> void:
	var item_id := str(item.get("id", "")).strip_edges()
	if item_id == "":
		return
	var items := _read_json("res://data/items.json")
	for cat in ["weapons", "armor", "accessories", "special"]:
		var arr: Variant = items.get(cat, [])
		if not (arr is Array):
			continue
		for it in arr:
			if not (it is Dictionary):
				continue
			if str((it as Dictionary).get("id", "")) != item_id:
				continue
			var src: Dictionary = it
			if str(item.get("nome", "")).strip_edges() == "":
				item["nome"] = str(src.get("nome", item_id))
			if str(item.get("slot", "")).strip_edges() == "":
				item["slot"] = str(src.get("slot", ""))
			if not (item.get("stats", null) is Dictionary) or (item.get("stats") as Dictionary).is_empty():
				if src.get("stats", null) is Dictionary:
					item["stats"] = (src.get("stats") as Dictionary).duplicate(true)
			if str(item.get("raridade", "")).strip_edges() == "":
				item["raridade"] = str(src.get("raridade", src.get("qualidade", "comum")))
			if str(item.get("classe", "")).strip_edges() == "" and str(src.get("classe", "")) != "":
				item["classe"] = str(src.get("classe"))
			item["categoria"] = "equipamento"
			return
	var consumables := _read_json("res://data/consumables.json")
	if consumables.has(item_id) and consumables[item_id] is Dictionary:
		var cons: Dictionary = consumables[item_id]
		if str(item.get("nome", "")).strip_edges() == "":
			item["nome"] = str(cons.get("nome", item_id))
		if str(item.get("efeito", "")).strip_edges() == "":
			item["efeito"] = str(cons.get("efeito", ""))
		if not item.has("valor"):
			item["valor"] = cons.get("valor", 0)
		item["categoria"] = "consumivel"
		item["mat_id"] = item_id


static func _catalog_name(item: Dictionary) -> String:
	var item_id := str(item.get("id", item.get("mat_id", item.get("gem_id", "")))).strip_edges()
	if item_id == "":
		return ""
	for path in [
		"res://data/consumables.json",
		"res://data/gems.json",
		"res://data/gem_variants.json",
		"res://data/garments.json",
		"res://data/garment_variants.json",
		"res://data/trajes.json",
		"res://data/economia.json",
	]:
		var data := _read_json(path)
		if data.has(item_id) and data[item_id] is Dictionary:
			var n := str((data[item_id] as Dictionary).get("nome", ""))
			if n != "":
				return n
		if data.get("catalogo", null) is Dictionary and (data["catalogo"] as Dictionary).has(item_id):
			var entry: Variant = (data["catalogo"] as Dictionary)[item_id]
			if entry is Dictionary:
				var n2 := str((entry as Dictionary).get("nome", ""))
				if n2 != "":
					return n2
		if data.get("moedas", null) is Dictionary and (data["moedas"] as Dictionary).has(item_id):
			var coin: Variant = (data["moedas"] as Dictionary)[item_id]
			if coin is Dictionary:
				var n3 := str((coin as Dictionary).get("nome", ""))
				if n3 != "":
					return n3
	var mats := _read_json("res://data/materials.json")
	for section in ["materiais", "outros", "gemas"]:
		var block: Variant = mats.get(section, {})
		if block is Dictionary and (block as Dictionary).has(item_id) and (block as Dictionary)[item_id] is Dictionary:
			var n4 := str(((block as Dictionary)[item_id] as Dictionary).get("nome", ""))
			if n4 != "":
				return n4
	var pedras: Variant = mats.get("pedras", {})
	if pedras is Dictionary:
		for k in pedras:
			var def: Variant = (pedras as Dictionary)[k]
			if def is Dictionary:
				var pid := str((def as Dictionary).get("id", ""))
				var alias := str((def as Dictionary).get("alias", ""))
				if item_id == pid or item_id == alias or item_id == "pedra" and str(k) == "+1":
					return str((def as Dictionary).get("nome", "Pedra"))
	var items := _read_json("res://data/items.json")
	for cat in ["weapons", "armor", "accessories", "special"]:
		var arr: Variant = items.get(cat, [])
		if arr is Array:
			for it in arr:
				if it is Dictionary and str((it as Dictionary).get("id", "")) == item_id:
					return str((it as Dictionary).get("nome", ""))
	return ""


static func _infer_slot_from_name(nome: String) -> String:
	var n := nome.to_lower()
	if "espada" in n or "lanca" in n or "lança" in n or "arco" in n or "katana" in n or "lamina" in n or "lâmina" in n or "talisma" in n:
		return "arma"
	if "armadura" in n or "couraca" in n or "couraça" in n:
		return "armadura"
	if "elmo" in n or "capacete" in n:
		return "capacete"
	if "bota" in n:
		return "botas"
	if "anel" in n:
		return "anel"
	if "colar" in n:
		return "colar"
	if "pulseira" in n:
		return "pulseira"
	return ""


static func _icon_id(item: Dictionary) -> String:
	for field in ["id", "mat_id", "gem_id"]:
		var v := str(item.get(field, "")).strip_edges()
		if v != "":
			return v
	return ""


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}
