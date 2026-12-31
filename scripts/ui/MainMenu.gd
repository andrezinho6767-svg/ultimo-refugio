extends Control

func _ready() -> void:
	call_deferred("_wire_focus_loop")
	$VBox/Play.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn"))
	$VBox/Stages.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.open_daily_from("res://scenes/MainMenu.tscn")
		get_tree().change_scene_to_file("res://scenes/ui/StageSelect.tscn"))
	$VBox/Combat.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.start_stage(clampi(int(flow.current_stage()) if flow.has_method("current_stage") else 1, 1, 4))
			flow.go_to_scene("res://scenes/combat/Combat.tscn", true)
		else:
			get_tree().change_scene_to_file("res://scenes/combat/Combat.tscn"))
	$VBox/Forge.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.open_daily_from("res://scenes/MainMenu.tscn")
		get_tree().change_scene_to_file("res://scenes/forge/Forge.tscn"))
	$VBox/Bag.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.open_daily_from("res://scenes/MainMenu.tscn")
		get_tree().change_scene_to_file("res://scenes/ui/Bag.tscn"))
	if has_node("VBox/Bag"):
		$VBox/Bag.text = "Mochila"
	$VBox/Equipment.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.open_daily_from("res://scenes/MainMenu.tscn")
		get_tree().change_scene_to_file("res://scenes/ui/Equipment.tscn"))
	$VBox/Shop.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.open_daily_from("res://scenes/MainMenu.tscn")
		get_tree().change_scene_to_file("res://scenes/ui/Shop.tscn"))
	$VBox/Daily.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.open_daily_from("res://scenes/MainMenu.tscn")
		get_tree().change_scene_to_file("res://scenes/ui/Daily.tscn"))
	$VBox/Settings.pressed.connect(func():
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.open_daily_from("res://scenes/MainMenu.tscn")
		get_tree().change_scene_to_file("res://scenes/ui/Settings.tscn"))


func _wire_focus_loop() -> void:
	if not has_node("VBox"):
		return
	var btns: Array[Button] = []
	for c in $VBox.get_children():
		if c is Button and c.visible:
			btns.append(c as Button)
	for i in btns.size():
		var prev := btns[(i - 1 + btns.size()) % btns.size()]
		var nxt := btns[(i + 1) % btns.size()]
		btns[i].focus_neighbor_top = btns[i].get_path_to(prev)
		btns[i].focus_neighbor_bottom = btns[i].get_path_to(nxt)
	if not btns.is_empty():
		btns[0].grab_focus()
