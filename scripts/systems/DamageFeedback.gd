extends Node

func flash_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p = players[0]
	var tween = create_tween()
	# Simple scale pulse
	tween.tween_property(p, "scale", Vector3(1.1, 1.1, 1.1), 0.1)
	tween.tween_property(p, "scale", Vector3.ONE, 0.1)
