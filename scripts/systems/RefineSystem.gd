extends Node

func refine_item(item_index: int, stat: String) -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("forge_spiritual"):
		return forge.forge_spiritual(item_index, stat)
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if not (item.get("refino", null) is Dictionary):
		item["refino"] = {}
	var current = int(item.refino.get(stat, 0))
	if current >= 20:
		return {"success": false, "msg": "Refino máximo"}
	var mats = save.save_data.get("mat", {})
	if int(mats.get("essencia", 0)) < 1:
		return {"success": false, "msg": "Essência insuficiente"}
	mats["essencia"] = int(mats.get("essencia", 0)) - 1
	item.refino[stat] = current + 1
	save.store()
	return {"success": true, "msg": "Refino +1 em %s" % stat}
