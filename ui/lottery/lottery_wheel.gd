extends Control
## Roda da loteria: fatias proporcionais às chances e giro via Tween.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")

var prizes: Array = []
var spin_deg: float = 0.0:
	set(value):
		spin_deg = value
		queue_redraw()


func set_prizes(list: Array) -> void:
	prizes = list
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.46
	if radius < 8.0:
		return
	var total := 0.0
	for p in prizes:
		if p is Dictionary:
			total += float(p.get("chance", 0.0))
	if total <= 0.0:
		draw_circle(center, radius, Color(0.08, 0.09, 0.13, 0.70))
		draw_arc(center, radius, 0.0, TAU, 64, ThemeKit.GOLD, 2.0, true)
		return
	var start := deg_to_rad(spin_deg - 90.0)
	var palette := [
		Color(0.36, 0.78, 0.92, 0.72),
		Color(0.92, 0.76, 0.32, 0.72),
		Color(0.70, 0.48, 0.96, 0.72),
		Color(0.42, 0.86, 0.70, 0.72),
		Color(0.96, 0.56, 0.42, 0.72),
		Color(0.56, 0.70, 0.98, 0.72),
		Color(0.90, 0.62, 0.78, 0.72),
		Color(0.78, 0.86, 0.42, 0.72),
	]
	var i := 0
	for p in prizes:
		if not (p is Dictionary):
			continue
		var sweep := TAU * float(p.get("chance", 0.0)) / total
		var col: Color = palette[i % palette.size()]
		_draw_slice(center, radius, start, start + sweep, col)
		start += sweep
		i += 1
	draw_arc(center, radius, 0.0, TAU, 64, ThemeKit.GOLD, 2.4, true)
	draw_circle(center, 16.0, Color(0.06, 0.07, 0.10, 0.88))
	draw_circle(center, 16.0, ThemeKit.GOLD_BRIGHT, false, 2.0)
	var tip := PackedVector2Array([
		center + Vector2(0, -radius - 2),
		center + Vector2(-8, -radius + 14),
		center + Vector2(8, -radius + 14),
	])
	draw_colored_polygon(tip, ThemeKit.GOLD_BRIGHT)


func _draw_slice(center: Vector2, radius: float, a0: float, a1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	pts.append(center)
	var steps := maxi(6, int((a1 - a0) / 0.12))
	for s in steps + 1:
		var t := a0 + (a1 - a0) * float(s) / float(steps)
		pts.append(center + Vector2(cos(t), sin(t)) * radius)
	draw_colored_polygon(pts, col)
