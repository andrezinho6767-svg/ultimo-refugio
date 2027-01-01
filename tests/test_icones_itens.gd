extends SceneTree
## Todo id de item/material/gema/moeda/consumível dos JSONs tem mapeamento de ícone.
## Se a arte existir nesta branch, o caminho resolvido precisa apontar para arquivo real.
## Itens normalizados precisam de nome, raridade, stats e, se equipamento, slot.

const ItemIconResolver := preload("res://scripts/systems/ItemIconResolver.gd")
const ItemStructure := preload("res://scripts/systems/ItemStructure.gd")
const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")

var passed := 0
var failed := 0
var missing_own_art: PackedStringArray = []
var unmapped: PackedStringArray = []


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	ItemIconResolver.reload()
	check(FileAccess.file_exists("res://data/icones_itens.json"), "data/icones_itens.json existe")

	var ids := _collect_ids()
	check(ids.size() > 0, "Há ids de item/material/gema/moeda/consumível (%d)" % ids.size())
	var art_present := ItemIconResolver.art_roots_present()
	print("ART_ROOTS_PRESENT: ", art_present)

	for item_id in ids:
		var mapped := ItemIconResolver.intended_path_for_id(item_id)
		var resolved := ItemIconResolver.path_for_id(item_id)
		if resolved == "":
			var structured_id: Dictionary = ItemStructure.normalize({"id": item_id}, 0)
			resolved = str(structured_id.get("icone", ""))
			if mapped == "":
				mapped = resolved
		if mapped == "" and resolved == "":
			unmapped.append(item_id)
			check(false, "id mapeado: " + item_id)
			continue
		check(mapped != "" or resolved != "", "id mapeado: " + item_id)
		if art_present:
			check(resolved != "" and ItemIconResolver.file_exists(resolved),
				"ícone existente para " + item_id + " -> " + resolved)
		if not ItemIconResolver.has_own_art(item_id):
			missing_own_art.append(item_id)

	# Estrutura mínima dos itens de runtime e de catálogo
	var samples: Array = [
		{"nome": "Espada de Ferro", "slot": "arma", "stats": {"atk": 12}, "forge": 0, "qualidade": "comum"},
		{"nome": "Poção de Vida", "efeito": "cura", "valor": 50, "forge": 0},
		{"id": "pocao_mana", "nome": "Poção de Mana", "tipo": "consumivel", "efeito": "energia", "valor": 30},
		{"id": "pedra", "mat_id": "pedra", "nome": "Pedra +1", "tipo": "material", "categoria": "material"},
		{"id": "dragao", "gem_id": "dragao", "nome": "Gema do Dragão", "categoria": "gema"},
		{"id": "lanca_basica"},
		{"slot": "elmo", "stats": {"hp": 10}},
	]
	for raw in samples:
		var structured: Dictionary = ItemStructure.normalize(raw, 0)
		check(ItemStructure.is_complete(structured),
			"estrutura mínima: %s" % str(structured.get("nome", "?")))
		check(str(structured.get("nome", "")) != "", "nome preenchido")
		check(structured.get("stats") is Dictionary, "stats é dicionário")
		check(str(structured.get("raridade", "")) != "", "raridade preenchida")
		if str(structured.get("categoria", "")) == "equipamento":
			check(str(structured.get("slot", "")) != "", "slot de equipamento preenchido")
		var data = ItemDataScript.from_dict(structured, 0)
		check(data != null and str(data.nome) != "", "ItemData.from_dict aceita item normalizado")

	var inv := root.get_node_or_null("InventorySys")
	var save := root.get_node_or_null("SaveManager")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()
		for entry in inv.get_entries("todos"):
			var item = entry.get("item")
			if item == null:
				check(false, "entrada da mochila sem item")
				continue
			var structured2: Dictionary = ItemStructure.normalize(item, int(entry.get("inv_index", -1)))
			check(str(structured2.get("nome", "")) != "" and str(structured2.get("nome", "")) != "Item",
				"mochila nome: " + str(item.nome))
			check(structured2.get("stats") is Dictionary, "mochila stats: " + str(item.nome))

	print("UNMAPPED: ", ", ".join(unmapped))
	print("SEM_ARTE_PROPRIA: ", ", ".join(missing_own_art))
	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _collect_ids() -> PackedStringArray:
	var seen := {}
	_add_json_ids(seen)
	var mapped := ItemIconResolver.mapped_ids()
	for item_id in mapped:
		seen[str(item_id)] = true
	var out: PackedStringArray = []
	for k in seen:
		out.append(str(k))
	out.sort()
	return out


func _add_json_ids(seen: Dictionary) -> void:
	var materials := _read_json("res://data/materials.json")
	var pedras: Variant = materials.get("pedras", {})
	if pedras is Dictionary:
		for k in pedras:
			var def: Variant = pedras[k]
			if def is Dictionary:
				_mark(seen, str((def as Dictionary).get("id", "")))
				_mark(seen, str((def as Dictionary).get("alias", "")))
			else:
				var n := str(k).replace("+", "")
				_mark(seen, "pedra" if n == "1" else "pedra_" + n)
	for section in ["materiais", "outros", "gemas"]:
		var block: Variant = materials.get(section, {})
		if block is Dictionary:
			for k in block:
				_mark(seen, str(k))
				if (block as Dictionary)[k] is Dictionary:
					_mark(seen, str(((block as Dictionary)[k] as Dictionary).get("id", "")))
	var gems := _read_json("res://data/gems.json")
	for k in gems:
		if str(k) == "fusao":
			continue
		_mark(seen, str(k))
	var variants := _read_json("res://data/gem_variants.json")
	for k in variants:
		_mark(seen, str(k))
	var items := _read_json("res://data/items.json")
	for cat in ["weapons", "armor", "accessories", "special"]:
		var arr: Variant = items.get(cat, [])
		if arr is Array:
			for it in arr:
				if it is Dictionary:
					_mark(seen, str((it as Dictionary).get("id", "")))
	var consumables := _read_json("res://data/consumables.json")
	for k in consumables:
		_mark(seen, str(k))
	var economia := _read_json("res://data/economia.json")
	var moedas: Variant = economia.get("moedas", {})
	if moedas is Dictionary:
		for k in moedas:
			_mark(seen, str(k))
	var avancados := _read_json("res://data/itens_avancados.json")
	if avancados.get("pedra_encaixada", null) is Dictionary:
		_mark(seen, str(avancados["pedra_encaixada"].get("material", "")))
	if avancados.get("fragmentos_item", null) is Dictionary:
		var frags: Variant = avancados["fragmentos_item"].get("ids", [])
		if frags is Array:
			for fid in frags:
				_mark(seen, str(fid))
	for path in ["res://data/garments.json", "res://data/garment_variants.json"]:
		var garments := _read_json(path)
		for k in garments:
			_mark(seen, str(k))
	var trajes := _read_json("res://data/trajes.json")
	if trajes.get("catalogo", null) is Dictionary:
		for k in trajes["catalogo"]:
			_mark(seen, str(k))


func _mark(seen: Dictionary, item_id: String) -> void:
	var key := item_id.strip_edges()
	if key != "":
		seen[key] = true


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
