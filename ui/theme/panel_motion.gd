extends RefCounted
## Transições de abertura e feedback visual de ações.
## Só anima nós de UI. Não altera save nem sistemas.

const FADE_SEC := 0.18


static func fade_in(node: CanvasItem, duration: float = FADE_SEC) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.modulate.a = 0.0
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


static func pulse(node: Control, ok: bool = true) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.pivot_offset = node.size * 0.5
	var tint := Color(1.18, 1.08, 0.72, 1.0) if ok else Color(1.15, 0.62, 0.52, 1.0)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "modulate", tint, 0.08)
	tw.tween_property(node, "scale", Vector2.ONE, 0.12)
	tw.parallel().tween_property(node, "modulate", Color.WHITE, 0.14)


static func flash_label(label: Label, ok: bool = true) -> void:
	if label == null or not is_instance_valid(label):
		return
	var color := Color(0.72, 0.98, 0.78, 1.0) if ok else Color(1.0, 0.62, 0.48, 1.0)
	label.add_theme_color_override("font_color", color)
	var tw := label.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func() -> void:
		if is_instance_valid(label):
			label.add_theme_color_override("font_color", Color(0.96, 0.93, 0.84, 1.0))
	)
