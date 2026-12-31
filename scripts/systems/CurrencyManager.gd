extends Node

func get_ouro() -> int:
	if has_node("/root/SaveManager"):
		return int(get_node("/root/SaveManager").save_data.get("ouro", 0))
	return 0

func get_jade() -> int:
	if has_node("/root/SaveManager"):
		return int(get_node("/root/SaveManager").save_data.get("mat", {}).get("jade", 0))
	return 0

func get_cristais() -> int:
	if has_node("/root/SaveManager"):
		return int(get_node("/root/SaveManager").save_data.get("mat", {}).get("cristais", 0))
	return 0

func add_ouro(amount: int) -> void:
	if has_node("/root/SaveManager"):
		var save = get_node("/root/SaveManager")
		save.save_data.ouro = int(save.save_data.get("ouro", 0)) + amount
		save.store()

func add_material(mat: String, amount: int) -> void:
	if has_node("/root/SaveManager"):
		var save = get_node("/root/SaveManager")
		if not (save.save_data.get("mat", null) is Dictionary):
			save.save_data["mat"] = {}
		save.save_data.mat[mat] = int(save.save_data.mat.get(mat, 0)) + amount
		save.store()
