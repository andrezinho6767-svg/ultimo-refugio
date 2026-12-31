extends Node
# Evolução de raridade: Divino → Celestial → Ancestral → Primordial.
# Transcendente (nível 8 antigo) migra para Celestial e conserva mult_evo 2.70.

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")
const _ItemCompose := preload("res://scripts/systems/ItemCompose.gd")


func can_evolve(item: Dictionary) -> bool:
	_ItemStats.ensure_loaded()
	_ItemCompose.ensure_loaded()
	var prepared := item.duplicate(true)
	_ItemStats.normalize_item(prepared)
	var nivel := _ItemStats.rarity_level(prepared)
	var nxt := _ItemCompose.next_evolution_level(nivel)
	if nxt <= 0:
		return false
	var row: Dictionary = _ItemCompose.evolution_row(nxt)
	return _ItemStats.plus_of(prepared) >= int(row.get("plus_min", 12))


func evolve_item(item_index: int) -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("evolve_rarity"):
		return forge.evolve_rarity(item_index)
	return _evolve_without_forge(item_index)


func _evolve_without_forge(item_index: int) -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if not (item is Dictionary) or not can_evolve(item):
		return {"success": false, "msg": "Item não pode evoluir"}
	_ItemStats.normalize_item(item)
	var nxt := _ItemCompose.next_evolution_level(_ItemStats.rarity_level(item))
	var row: Dictionary = _ItemCompose.evolution_row(nxt)
	var mats = save.save_data.get("mat", {})
	if int(mats.get("essencia", 0)) < int(row.get("essencia", 1)):
		return {"success": false, "msg": "Essência Celestial insuficiente"}
	mats["essencia"] = int(mats.get("essencia", 0)) - int(row.get("essencia", 1))
	item["evoluido"] = true
	item["raridade_nivel"] = nxt
	item["raridade"] = _ItemStats.rarity_id(nxt)
	_ItemStats.normalize_item(item)
	save.store()
	return {"success": true, "msg": "Item evoluído para %s!" % _ItemStats.rarity_name(nxt), "item": item}
