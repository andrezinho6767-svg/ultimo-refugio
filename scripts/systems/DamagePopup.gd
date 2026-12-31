extends Label3D

func show_at(amount: float, pos: Vector3) -> void:
	text = str(int(amount))
	global_position = pos + Vector3(0, 1.8, 0)
	var tween = create_tween()
	tween.tween_property(self, "position:y", position.y + 1.0, 0.5)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)
