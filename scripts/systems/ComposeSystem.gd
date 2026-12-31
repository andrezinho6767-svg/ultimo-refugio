extends Node

func calculate_compose_bonus() -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {}
	var equipped = save.save_data.get("equip", {})
	var total_plus = 0
	for slot in equipped:
		var item = equipped[slot]
		if item is Dictionary:
			total_plus += int(item.get("forge", 0))
	var bonus = total_plus * 0.01
	return {"dano": bonus, "vida": bonus, "total_plus": total_plus}
