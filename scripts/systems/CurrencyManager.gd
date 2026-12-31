extends Node
# API legada de moedas. Delega ao EconomyManager quando o autoload existe,
# mantendo get_ouro/get_jade/get_cristais/add_ouro/add_material.

func _eco() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/EconomyManager")


func get_ouro() -> int:
	var eco := _eco()
	if eco != null and eco.has_method("get_ouro"):
		return int(eco.get_ouro())
	if has_node("/root/SaveManager"):
		return int(get_node("/root/SaveManager").save_data.get("ouro", 0))
	return 0

func get_jade() -> int:
	var eco := _eco()
	if eco != null and eco.has_method("get_jade"):
		return int(eco.get_jade())
	if has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").save_data
		return int(sd.get("jade", sd.get("mat", {}).get("jade", 0)))
	return 0

func get_cristais() -> int:
	var eco := _eco()
	if eco != null and eco.has_method("get_cristais"):
		return int(eco.get_cristais())
	if has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").save_data
		return int(sd.get("cristais", sd.get("mat", {}).get("cristais", 0)))
	return 0

func add_ouro(amount: int) -> void:
	var eco := _eco()
	if eco != null and eco.has_method("add_ouro"):
		eco.add_ouro(amount)
		return
	if has_node("/root/SaveManager"):
		var save = get_node("/root/SaveManager")
		save.save_data.ouro = int(save.save_data.get("ouro", 0)) + amount
		save.store()

func add_material(mat: String, amount: int) -> void:
	var eco := _eco()
	if eco != null and eco.has_method("canonical_id") and eco.has_method("add"):
		var cid := str(eco.canonical_id(mat))
		if eco.has_method("currency_def") and not eco.currency_def(cid).is_empty():
			eco.add(cid, amount, "add_material")
			return
	if has_node("/root/SaveManager"):
		var save = get_node("/root/SaveManager")
		if not (save.save_data.get("mat", null) is Dictionary):
			save.save_data["mat"] = {}
		save.save_data.mat[mat] = int(save.save_data.mat.get(mat, 0)) + amount
		save.store()
