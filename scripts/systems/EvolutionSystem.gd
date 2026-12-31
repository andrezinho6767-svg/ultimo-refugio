extends Node

func can_evolve(item: Dictionary) -> bool:
	return str(item.get("raridade", "")) == "divino" and int(item.get("forge", 0)) >= 12

func evolve_item(item_index: int) -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if not can_evolve(item):
		return {"success": false, "msg": "Item não pode evoluir"}
	var mats = save.save_data.get("mat", {})
	if int(mats.get("essencia", 0)) < 1:
		return {"success": false, "msg": "Essência Celestial insuficiente"}
	mats["essencia"] = int(mats.get("essencia", 0)) - 1
	item["evoluido"] = true
	item["raridade"] = "transcendente"
	item["raridade_nivel"] = 8
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("normalize_item"):
		forge.normalize_item(item)
	save.store()
	return {"success": true, "msg": "Item evoluído!"}
