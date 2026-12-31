extends Node

func sort_by_forge() -> void:
	if not has_node("/root/SaveManager"):
		return
	var inv = get_node("/root/SaveManager").save_data.get("inv", [])
	inv.sort_custom(func(a, b): return a.get("forge", 0) > b.get("forge", 0))
	get_node("/root/SaveManager").store()

func count_items() -> int:
	if has_node("/root/SaveManager"):
		return get_node("/root/SaveManager").save_data.get("inv", []).size()
	return 0
