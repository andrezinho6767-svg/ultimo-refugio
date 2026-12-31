extends Control

func _draw() -> void:
	draw_rect(Rect2(0, 0, 120, 120), Color(0, 0, 0, 0.4))
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0].global_position
		draw_circle(Vector2(60 + p.x * 2, 60 + p.z * 2), 4, Color.GREEN)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			var pos = e.global_position
			draw_circle(Vector2(60 + pos.x * 2, 60 + pos.z * 2), 3, Color.RED)

func _process(_delta: float) -> void:
	queue_redraw()
