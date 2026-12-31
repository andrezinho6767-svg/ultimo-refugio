extends Node
# Compose do Último Refúgio.
# Mantém o bônus legado de plus equipado e encaminha o compose +13..+20 ao ForgeSys.

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")
const _ItemCompose := preload("res://scripts/systems/ItemCompose.gd")


func calculate_compose_bonus() -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {}
	var equipped = save.save_data.get("equip", {})
	if not (equipped is Dictionary) or (equipped as Dictionary).is_empty():
		equipped = save.save_data.get("eq", {})
	var total_plus = 0
	if equipped is Dictionary:
		for slot in equipped:
			var item = equipped[slot]
			if item is Dictionary:
				total_plus += _ItemStats.plus_of(item)
	var bonus = total_plus * 0.01
	return {"dano": bonus, "vida": bonus, "total_plus": total_plus}


func can_compose(item_index: int) -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("can_compose"):
		return forge.can_compose(item_index)
	return {"ok": false, "reason": "forja", "msg": "ForgeSys indisponível"}


func compose_item(item_index: int) -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("compose_item"):
		return forge.compose_item(item_index)
	return {"success": false, "msg": "ForgeSys indisponível"}


func compose_cost(item: Dictionary) -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("compose_requirements"):
		return forge.compose_requirements(item)
	_ItemCompose.ensure_loaded()
	return {}
