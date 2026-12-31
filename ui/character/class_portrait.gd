extends Control
## Silhueta placeholder da classe, desenhada em estilo holográfico.

var class_key: String = "warrior"
var _pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(200, 240)
	set_process(true)


func set_class_key(key: String) -> void:
	class_key = key
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()


func _draw() -> void:
	var sz := size
	if sz.x < 8.0 or sz.y < 8.0:
		return
	var cx := sz.x * 0.5
	var glow := 0.55 + 0.12 * sin(_pulse * 2.2)
	var cyan := Color(0.46, 0.92, 0.98, 0.22 + glow * 0.18)
	var gold := Color(1.0, 0.86, 0.44, 0.55)
	draw_circle(Vector2(cx, sz.y * 0.52), minf(sz.x, sz.y) * 0.42, Color(0.08, 0.16, 0.28, 0.28))
	draw_arc(Vector2(cx, sz.y * 0.52), minf(sz.x, sz.y) * 0.40, 0.0, TAU, 48, cyan, 2.0)
	draw_arc(Vector2(cx, sz.y * 0.52), minf(sz.x, sz.y) * 0.34, 0.2, TAU - 0.2, 40, gold, 1.2)

	var body := Color(0.62, 0.90, 0.98, 0.78)
	var accent := _accent()
	# Cabeça
	draw_circle(Vector2(cx, sz.y * 0.22), 22.0, body)
	# Tronco
	var torso := PackedVector2Array([
		Vector2(cx - 28, sz.y * 0.32),
		Vector2(cx + 28, sz.y * 0.32),
		Vector2(cx + 22, sz.y * 0.62),
		Vector2(cx - 22, sz.y * 0.62),
	])
	draw_colored_polygon(torso, body)
	# Pernas
	draw_rect(Rect2(cx - 20, sz.y * 0.62, 14, sz.y * 0.24), body)
	draw_rect(Rect2(cx + 6, sz.y * 0.62, 14, sz.y * 0.24), body)
	# Braços
	draw_rect(Rect2(cx - 48, sz.y * 0.34, 18, 10), body)
	draw_rect(Rect2(cx + 30, sz.y * 0.34, 18, 10), body)
	_draw_class_prop(cx, sz, accent)


func _accent() -> Color:
	match class_key:
		"trojan":
			return Color(0.98, 0.62, 0.32, 0.90)
		"archer":
			return Color(0.42, 0.92, 0.56, 0.90)
		"taoist":
			return Color(0.74, 0.56, 0.98, 0.90)
		"ninja":
			return Color(0.56, 0.72, 0.98, 0.90)
		_:
			return Color(1.0, 0.86, 0.44, 0.90)


func _draw_class_prop(cx: float, sz: Vector2, accent: Color) -> void:
	match class_key:
		"warrior":
			draw_rect(Rect2(cx + 40, sz.y * 0.28, 8, 70), accent)
			draw_circle(Vector2(cx - 52, sz.y * 0.42), 16.0, Color(accent.r, accent.g, accent.b, 0.55))
		"trojan":
			draw_line(Vector2(cx - 54, sz.y * 0.30), Vector2(cx - 30, sz.y * 0.58), accent, 3.0)
			draw_line(Vector2(cx + 54, sz.y * 0.30), Vector2(cx + 30, sz.y * 0.58), accent, 3.0)
		"archer":
			draw_arc(Vector2(cx + 50, sz.y * 0.42), 28.0, -1.2, 1.2, 16, accent, 2.4)
			draw_line(Vector2(cx + 50, sz.y * 0.28), Vector2(cx + 50, sz.y * 0.56), accent, 1.4)
		"taoist":
			draw_circle(Vector2(cx + 50, sz.y * 0.40), 12.0, accent)
			draw_arc(Vector2(cx, sz.y * 0.22), 28.0, PI, TAU, 16, accent, 2.0)
		"ninja":
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx + 46, sz.y * 0.30),
				Vector2(cx + 62, sz.y * 0.40),
				Vector2(cx + 46, sz.y * 0.50),
				Vector2(cx + 38, sz.y * 0.40),
			]), accent)
		_:
			draw_circle(Vector2(cx, sz.y * 0.48), 8.0, accent)
