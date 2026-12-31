extends Node

func _ready() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var wings = preload("res://scripts/systems/WingsVisual.gd").new()
	get_tree().current_scene.add_child(wings)
