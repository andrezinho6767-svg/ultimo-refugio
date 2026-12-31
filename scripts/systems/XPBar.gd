extends ProgressBar
func _process(_delta: float) -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager").save_data
	var xp = s.get("xp", 0)
	var nivel = s.get("nivel", 1)
	var needed = nivel * nivel * 40
	var prev = (nivel - 1) * (nivel - 1) * 40
	max_value = needed - prev
	value = xp - prev
