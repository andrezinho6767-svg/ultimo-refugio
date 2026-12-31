extends Node
## InventorySys (autoload) — fachada da Mochila sobre SaveManager.save_data.
## Não duplica o save: lê/grava inv, mat e gem no SaveManager existente.

signal inventory_changed
signal selection_changed(index: int)

const MAX_SLOTS := 100
const SAMPLE_FLAG := "mochila_amostra_v1"
const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")
const ItemStructureScript := preload("res://scripts/systems/ItemStructure.gd")

var selected_index: int = -1
var _ready_done: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("bootstrap")


func bootstrap() -> void:
	if _ready_done:
		return
	_ready_done = true
	ensure_ready()


func _save() -> Node:
	return get_node_or_null("/root/SaveManager")


func _data() -> Dictionary:
	var save := _save()
	if save == null:
		return {}
	var sd: Variant = save.get("save_data")
	return sd if sd is Dictionary else {}


func persist() -> void:
	var save := _save()
	if save != null and save.has_method("store"):
		save.store()
	inventory_changed.emit()


func ensure_ready() -> void:
	var save := _save()
	if save == null:
		return
	var sd: Dictionary = save.save_data
	if not (sd.get("inv", null) is Array):
		sd["inv"] = []
	if not (sd.get("mat", null) is Dictionary):
		sd["mat"] = {}
	if not (sd.get("gem", null) is Dictionary):
		sd["gem"] = {}
	_ensure_material_keys(sd)
	_ensure_gem_keys(sd)
	normalize_inventory()
	var inv: Array = sd["inv"]
	if inv.is_empty():
		sd["inv"] = sample_items()
		_seed_sample_resources(sd, true)
		sd[SAMPLE_FLAG] = true
		persist()
		return
	if not bool(sd.get(SAMPLE_FLAG, false)):
		_seed_sample_resources(sd, false)
		sd[SAMPLE_FLAG] = true
		persist()


func _ensure_material_keys(sd: Dictionary) -> void:
	var mat: Dictionary = sd["mat"]
	for key in ["pedra", "pedra_1", "pedra_2", "pedra_3", "pedra_4", "pedra_5", "pedra_6",
			"pedra_7", "pedra_8", "pedra_9", "pedra_10", "pedra_11", "pedra_12",
			"perola", "broca", "selo", "frag", "essencia"]:
		if not mat.has(key):
			mat[key] = 0
		else:
			mat[key] = maxi(0, int(mat[key]))
	# Compatibilidade: "pedra" histórico equivale a Pedra +1 e é a fonte da verdade.
	var plus1 := int(mat.get("pedra", mat.get("pedra_1", 0)))
	mat["pedra"] = maxi(0, plus1)
	mat["pedra_1"] = mat["pedra"]
	sd["mat"] = mat


func _ensure_gem_keys(sd: Dictionary) -> void:
	var gem: Dictionary = sd["gem"]
	for gid in ["dragao", "fenix", "tartaruga", "furia"]:
		if not gem.has(gid):
			gem[gid] = 0
		else:
			gem[gid] = maxi(0, int(gem[gid]))
	sd["gem"] = gem


func _seed_sample_resources(sd: Dictionary, full: bool) -> void:
	var mat: Dictionary = sd["mat"]
	if full or int(mat.get("pedra", 0)) < 8:
		mat["pedra"] = maxi(int(mat.get("pedra", 0)), 12)
		mat["pedra_1"] = mat["pedra"]
	if full or int(mat.get("pedra_2", 0)) < 2:
		mat["pedra_2"] = maxi(int(mat.get("pedra_2", 0)), 4)
	if full or int(mat.get("pedra_3", 0)) < 1:
		mat["pedra_3"] = maxi(int(mat.get("pedra_3", 0)), 2)
	if int(mat.get("broca", 0)) < 1:
		mat["broca"] = 2
	if int(mat.get("frag", 0)) < 4:
		mat["frag"] = maxi(int(mat.get("frag", 0)), 8)
	sd["mat"] = mat
	var gem: Dictionary = sd["gem"]
	if int(gem.get("dragao", 0)) < 1:
		gem["dragao"] = 2
	if int(gem.get("fenix", 0)) < 1:
		gem["fenix"] = 1
	if int(gem.get("tartaruga", 0)) < 1:
		gem["tartaruga"] = 1
	if int(gem.get("furia", 0)) < 1:
		gem["furia"] = 1
	sd["gem"] = gem
	if int(sd.get("ouro", 0)) < 300:
		sd["ouro"] = 500


func sample_items() -> Array:
	return [
		{"uid": "amostra_espada", "nome": "Espada de Ferro", "slot": "arma", "categoria": "equipamento",
			"stats": {"atk": 12}, "forge": 0, "raridade": "comum", "sockets": 1, "gems": [], "qualidade": "comum"},
		{"uid": "amostra_armadura", "nome": "Armadura de Couro", "slot": "armadura", "categoria": "equipamento",
			"stats": {"def": 8, "vida": 30}, "forge": 1, "raridade": "incomum", "sockets": 0, "gems": []},
		{"uid": "amostra_elmo", "nome": "Elmo do Guardião", "slot": "capacete", "categoria": "equipamento",
			"stats": {"def": 10, "vida": 25}, "forge": 2, "raridade": "raro", "sockets": 1, "gems": ["tartaruga"]},
		{"uid": "amostra_botas", "nome": "Botas Leves", "slot": "botas", "categoria": "equipamento",
			"stats": {"vel": 6, "def": 2}, "forge": 0, "raridade": "comum", "sockets": 0, "gems": []},
		{"uid": "amostra_anel", "nome": "Anel Rubi da Fenda", "slot": "anel", "categoria": "equipamento",
			"stats": {"atk": 14, "vida": 30}, "forge": 0, "raridade": "lendario", "sockets": 2, "gems": []},
		{"uid": "amostra_colar", "nome": "Colar Simples", "slot": "colar", "categoria": "equipamento",
			"stats": {"vida": 20, "atk": 2}, "forge": 0, "raridade": "comum", "sockets": 0, "gems": []},
		{"uid": "amostra_arco", "nome": "Arco da Brisa Outonal", "slot": "arma", "categoria": "equipamento",
			"stats": {"atk": 18, "vel": 4}, "forge": 3, "raridade": "epico", "sockets": 1, "gems": []},
		{"uid": "amostra_pocao_vida", "nome": "Poção de Vida", "tipo": "consumivel", "categoria": "consumivel",
			"efeito": "cura", "valor": 50, "raridade": "comum", "quantidade": 1},
		{"uid": "amostra_pocao_mana", "nome": "Poção de Mana", "tipo": "consumivel", "categoria": "consumivel",
			"efeito": "energia", "valor": 30, "raridade": "incomum", "quantidade": 1},
	]


func normalize_inventory() -> void:
	var sd := _data()
	if sd.is_empty():
		return
	var inv: Array = sd.get("inv", [])
	var clean: Array = []
	for i in inv.size():
		if not (inv[i] is Dictionary):
			continue
		var raw: Dictionary = inv[i]
		var item := ItemDataScript.from_dict(raw, i)
		var merged: Dictionary = raw.duplicate(true)
		var structured: Dictionary = ItemStructureScript.normalize(raw, i)
		merged["categoria"] = item.categoria
		merged["raridade"] = item.raridade
		merged["forge"] = item.forge
		if str(merged.get("nome", "")).strip_edges() == "":
			merged["nome"] = str(structured.get("nome", item.nome))
		if not (merged.get("stats", null) is Dictionary):
			merged["stats"] = item.stats.duplicate(true)
		if str(structured.get("icone", "")) != "":
			merged["icone"] = str(structured.get("icone", ""))
		if item.is_equipment():
			merged["sockets"] = item.sockets
			merged["gems"] = item.gems.duplicate()
			if not merged.has("slot"):
				merged["slot"] = item.slot
		if not merged.has("uid") or str(merged.get("uid", "")) == "":
			merged["uid"] = item.uid
		clean.append(merged)
	sd["inv"] = clean


func get_raw_inventory() -> Array:
	ensure_ready()
	var sd := _data()
	var inv: Variant = sd.get("inv", [])
	return inv if inv is Array else []


func get_item_dict(index: int) -> Dictionary:
	var inv := get_raw_inventory()
	if index < 0 or index >= inv.size() or not (inv[index] is Dictionary):
		return {}
	return inv[index]


func get_item(index: int):
	var raw := get_item_dict(index)
	if raw.is_empty():
		return null
	return ItemDataScript.from_dict(raw, index)


func item_count() -> int:
	return get_raw_inventory().size()


func get_gold() -> int:
	var save := _save()
	if save != null and save.has_method("get_ouro"):
		return int(save.get_ouro())
	return int(_data().get("ouro", 0))


func get_materials() -> Dictionary:
	ensure_ready()
	var mat: Variant = _data().get("mat", {})
	return mat if mat is Dictionary else {}


func get_gems() -> Dictionary:
	ensure_ready()
	var gem: Variant = _data().get("gem", {})
	return gem if gem is Dictionary else {}


func get_entries(categoria: String = "todos") -> Array[Dictionary]:
	## Lista unificada para o grid: itens reais da inv + materiais/gemas virtuais.
	ensure_ready()
	var out: Array[Dictionary] = []
	var inv := get_raw_inventory()
	for i in inv.size():
		if not (inv[i] is Dictionary):
			continue
		var item := ItemDataScript.from_dict(inv[i], i)
		if categoria != "todos" and item.categoria != categoria:
			continue
		out.append({
			"kind": "inv",
			"inv_index": i,
			"item": item,
		})
	if categoria == "todos" or categoria == ItemDataScript.CATEGORIA_MATERIAL:
		out.append_array(_material_entries())
	if categoria == "todos" or categoria == ItemDataScript.CATEGORIA_GEMA or categoria == ItemDataScript.CATEGORIA_MATERIAL:
		out.append_array(_gem_entries())
	return out


func _material_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var mat := get_materials()
	var catalog := _material_catalog()
	for key in catalog:
		var qty := _stone_or_mat_count(str(key), mat)
		if qty <= 0:
			continue
		var info: Dictionary = catalog[key]
		var raw := {
			"nome": str(info.get("nome", key)),
			"categoria": ItemDataScript.CATEGORIA_MATERIAL,
			"tipo": "material",
			"mat_id": str(key),
			"quantidade": qty,
			"raridade": str(info.get("raridade", "comum")),
			"virtual_entry": true,
		}
		out.append({"kind": "mat", "inv_index": -1, "mat_id": str(key), "item": ItemDataScript.from_dict(raw, -1)})
	return out


func _gem_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var gems := get_gems()
	var catalog := _gem_catalog()
	for gid in catalog:
		var qty := int(gems.get(gid, 0))
		if qty <= 0:
			continue
		var info: Dictionary = catalog[gid]
		var raw := {
			"nome": str(info.get("nome", gid)),
			"categoria": ItemDataScript.CATEGORIA_GEMA,
			"tipo": "gema",
			"gem_id": str(gid),
			"quantidade": qty,
			"raridade": "raro",
			"virtual_entry": true,
			"stats": {str(info.get("tipo", "bonus")): snappedf(float(info.get("bonus", 0.0)) * 100.0, 0.1)},
		}
		out.append({"kind": "gem", "inv_index": -1, "gem_id": str(gid), "item": ItemDataScript.from_dict(raw, -1)})
	return out


func _stone_or_mat_count(key: String, mat: Dictionary) -> int:
	if key == "pedra" or key == "pedra_1":
		if mat.has("pedra"):
			return maxi(0, int(mat.get("pedra", 0)))
		return maxi(0, int(mat.get("pedra_1", 0)))
	return int(mat.get(key, 0))


func _material_catalog() -> Dictionary:
	var cat := {
		"pedra": {"nome": "Pedra +1", "raridade": "comum"},
		"pedra_2": {"nome": "Pedra +2", "raridade": "incomum"},
		"pedra_3": {"nome": "Pedra +3", "raridade": "incomum"},
		"pedra_4": {"nome": "Pedra +4", "raridade": "raro"},
		"pedra_5": {"nome": "Pedra +5", "raridade": "raro"},
		"pedra_6": {"nome": "Pedra +6", "raridade": "raro"},
		"pedra_7": {"nome": "Pedra +7", "raridade": "epico"},
		"pedra_8": {"nome": "Pedra +8", "raridade": "epico"},
		"pedra_9": {"nome": "Pedra +9", "raridade": "epico"},
		"pedra_10": {"nome": "Pedra +10", "raridade": "lendario"},
		"pedra_11": {"nome": "Pedra +11", "raridade": "lendario"},
		"pedra_12": {"nome": "Pedra +12", "raridade": "lendario"},
		"frag": {"nome": "Fragmento Espiritual", "raridade": "incomum"},
		"perola": {"nome": "Pérola do Dragão", "raridade": "raro"},
		"broca": {"nome": "Broca Estelar", "raridade": "raro"},
		"selo": {"nome": "Selo Sagrado", "raridade": "epico"},
		"essencia": {"nome": "Essência Celestial", "raridade": "lendario"},
	}
	var gd := get_node_or_null("/root/GameData")
	if gd != null:
		var mats: Variant = gd.get("materials")
		if mats is Dictionary and (mats as Dictionary).has("outros"):
			var outros: Dictionary = (mats as Dictionary)["outros"]
			for k in outros:
				if cat.has(k) and outros[k] is Dictionary:
					cat[k]["nome"] = str((outros[k] as Dictionary).get("nome", cat[k]["nome"]))
	return cat


func _gem_catalog() -> Dictionary:
	var gd := get_node_or_null("/root/GameData")
	if gd != null:
		var gems: Variant = gd.get("gems")
		if gems is Dictionary and not (gems as Dictionary).is_empty():
			return gems
	return {
		"dragao": {"nome": "Gema do Dragão", "tipo": "atk_fisico", "bonus": 0.08},
		"fenix": {"nome": "Gema da Fênix", "tipo": "atk_magico", "bonus": 0.1},
		"tartaruga": {"nome": "Gema da Tartaruga", "tipo": "reducao", "bonus": 0.06},
		"furia": {"nome": "Gema da Fúria", "tipo": "crit", "bonus": 0.05},
	}


func gem_catalog() -> Dictionary:
	return _gem_catalog()


func material_catalog() -> Dictionary:
	return _material_catalog()


func select(index: int) -> void:
	selected_index = index
	selection_changed.emit(index)


func add_item(raw: Dictionary) -> int:
	ensure_ready()
	var sd := _data()
	var inv: Array = sd.get("inv", [])
	if inv.size() >= MAX_SLOTS:
		return -1
	inv.append(raw.duplicate(true))
	sd["inv"] = inv
	normalize_inventory()
	persist()
	return inv.size() - 1


func remove_item(index: int) -> Dictionary:
	var inv := get_raw_inventory()
	if index < 0 or index >= inv.size() or not (inv[index] is Dictionary):
		return {}
	var removed: Dictionary = inv[index]
	inv.remove_at(index)
	_data()["inv"] = inv
	if selected_index == index:
		selected_index = -1
	elif selected_index > index:
		selected_index -= 1
	persist()
	return removed


func describe_item(item) -> String:
	if item == null:
		return "Selecione um item."
	var forge := get_node_or_null("/root/ForgeSys")
	var lines: PackedStringArray = []
	lines.append(item.display_name())
	lines.append("Raridade: %s" % item.rarity_label())
	lines.append("Categoria: %s" % item.categoria.capitalize())
	if item.is_equipment():
		lines.append("Slot: %s" % str(ItemDataScript.SLOT_LABELS.get(item.slot, item.slot.capitalize())))
		lines.append("Nível de forja: +%d" % item.forge)
	lines.append("Atributos: %s" % item.format_stats())
	if item.is_equipment():
		lines.append("Soquetes: %s" % item.format_sockets())
		lines.append("Gemas: %s" % item.format_gems(_gem_catalog()))
		if forge != null:
			var raw: Dictionary = item.to_dict()
			raw["slot"] = item.slot
			raw["forge"] = item.forge
			if item.forge >= 12:
				lines.append("Upgrade: máximo +12")
			else:
				var gold := int(forge.cost_for(raw)) if forge.has_method("cost_for") else 0
				var mats: Dictionary = forge.materials_for(raw) if forge.has_method("materials_for") else {}
				var mat_txt := str(forge.format_materials(mats)) if forge.has_method("format_materials") else str(mats)
				lines.append("Próximo upgrade: +%d" % (item.forge + 1))
				lines.append("Custo: %d ouro" % gold)
				lines.append("Materiais: %s" % mat_txt)
	if item.categoria == ItemDataScript.CATEGORIA_CONSUMIVEL:
		lines.append("Efeito: %s (%s)" % [item.efeito, str(int(item.valor))])
	if item.virtual_entry:
		lines.append("Quantidade: %d" % item.quantidade)
	return "\n".join(lines)
