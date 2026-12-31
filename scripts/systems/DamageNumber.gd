extends Node
const _NumFmt := preload("res://scripts/core/NumberFormat.gd")

static func spawn(parent: Node, pos: Vector3, amount: int, is_crit: bool = false) -> void:
	var label = Label3D.new()
	label.text = _NumFmt.fmt_int(float(amount)) + ("!" if is_crit else "")
	label.font_size = 48 if is_crit else 32
	label.modulate = Color(1.0, 0.85, 0.2) if is_crit else Color.WHITE
	label.outline_modulate = Color.BLACK
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	parent.add_child(label)
	label.global_position = pos + Vector3(0, 1.8, 0)
	var tween = label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + 1.2, 0.6)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.2)
	tween.tween_callback(label.queue_free)
