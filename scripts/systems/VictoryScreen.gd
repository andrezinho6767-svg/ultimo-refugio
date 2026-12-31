extends Control
func _ready() -> void:
	visible = false
func show_victory() -> void:
	visible = true
	if has_node("Label"):
		$Label.text = "Vitória!"
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")
