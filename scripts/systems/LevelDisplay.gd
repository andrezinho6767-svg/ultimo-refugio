extends Label
func _process(_delta: float) -> void:
	if has_node("/root/SaveManager"):
		text = "Nível " + str(get_node("/root/SaveManager").save_data.get("nivel", 1))
