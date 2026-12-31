extends Control
func _ready() -> void:
	visible = false
	if has_node("Resume"):
		$Resume.pressed.connect(func(): get_tree().paused = false; visible = false)
	if has_node("Menu"):
		$Menu.pressed.connect(func(): get_tree().paused = false; get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
