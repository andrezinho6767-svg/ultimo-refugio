extends Control
func _ready() -> void:
	if has_node("Back"):
		$Back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
