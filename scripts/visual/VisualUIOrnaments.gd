class_name VisualUIOrnaments
extends RefCounted

# ============================================================================
# Último Refúgio 3D — Ornamentos Vetoriais Painterly para UI (v20)
# - Círculo Rúnico Rotativo (Forja Espiritual)
# - Brasão Heráldico Alado (Menu Principal)
# - Emblema/Silhueta do Herói (Boneco de Equipamentos)
# ============================================================================


class RunicCircleControl extends Control:
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(360, 108)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r_out := minf(size.x, size.y) * 0.46
		var r_in := r_out * 0.72
		# Halo místico suave
		draw_circle(c, r_out * 1.12, Color(0.32, 0.16, 0.68, 0.16))
		draw_circle(c, r_in * 0.92, Color(0.24, 0.88, 0.92, 0.10))
		# Anéis concêntricos
		draw_arc(c, r_out, 0.0, TAU, 48, Color(0.56, 0.96, 0.98, 0.72), 2.0, true)
		draw_arc(c, r_in, 0.0, TAU, 40, Color(0.76, 0.52, 1.0, 0.65), 1.6, true)
		# Estrela hexagonal giratória (2 triângulos entrelaçados)
		for tri in range(2):
			var pts := PackedVector2Array()
			var base_a := _t * (0.45 if tri == 0 else -0.35) + float(tri) * (PI / 3.0)
			for k in range(4):
				var a := base_a + float(k % 3) * (TAU / 3.0)
				pts.append(c + Vector2(cos(a), sin(a)) * r_in)
			draw_polyline(pts, Color(0.58, 0.92, 1.0, 0.42), 1.4, true)
		# 8 pontos rúnicos orbitando o anel externo
		for i in range(8):
			var a := _t * 0.55 + float(i) * (TAU / 8.0)
			var p := c + Vector2(cos(a), sin(a)) * r_out
			draw_circle(p, 3.0, Color(0.68, 0.98, 1.0, 0.90) if i % 2 == 0 else Color(0.84, 0.62, 1.0, 0.88))


class HeraldicCrestControl extends Control:
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(220, 86)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var pulse := 0.88 + 0.12 * sin(_t * 2.2)
		# Asas estilizadas douradas flanqueando o brasão
		for sx in [-1.0, 1.0]:
			var wing1 := PackedVector2Array([
				c + Vector2(sx * 24.0, 2.0),
				c + Vector2(sx * 82.0, -18.0),
				c + Vector2(sx * 96.0, -6.0),
				c + Vector2(sx * 64.0, 8.0),
				c + Vector2(sx * 26.0, 14.0),
			])
			draw_colored_polygon(wing1, Color(0.92, 0.76, 0.36, 0.88))
			draw_polyline(wing1, Color(1.0, 0.93, 0.68, 0.95), 1.6, true)
			var wing2 := PackedVector2Array([
				c + Vector2(sx * 26.0, 10.0),
				c + Vector2(sx * 68.0, 12.0),
				c + Vector2(sx * 54.0, 24.0),
				c + Vector2(sx * 24.0, 20.0),
			])
			draw_colored_polygon(wing2, Color(0.76, 0.58, 0.24, 0.82))
		# Escudo central índigo com borda dourada
		var shield := PackedVector2Array([
			c + Vector2(0.0, -34.0),
			c + Vector2(28.0, -22.0),
			c + Vector2(24.0, 12.0),
			c + Vector2(0.0, 34.0),
			c + Vector2(-24.0, 12.0),
			c + Vector2(-28.0, -22.0),
		])
		draw_circle(c, 36.0, Color(0.98, 0.78, 0.32, 0.22 * pulse))
		draw_colored_polygon(shield, Color(0.09, 0.08, 0.22, 0.96))
		var shield_outline := shield.duplicate()
		shield_outline.append(shield[0])
		draw_polyline(shield_outline, Color(0.98, 0.84, 0.42, 0.98), 2.8, true)
		# Gema crepuscular losangular no centro do escudo
		var gem := PackedVector2Array([
			c + Vector2(0.0, -16.0),
			c + Vector2(11.0, 0.0),
			c + Vector2(0.0, 16.0),
			c + Vector2(-11.0, 0.0),
		])
		draw_colored_polygon(gem, Color(1.0, 0.84, 0.38, 0.96))
		draw_circle(c, 4.5, Color(1.0, 0.98, 0.88, 0.95))


class HeroDollEmblemControl extends Control:
	var accent_color: Color = Color(0.46, 0.78, 1.0)
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(146, 152)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.52)
		# Pedestal & aura circular
		draw_circle(c, 58.0, Color(accent_color.r, accent_color.g, accent_color.b, 0.12))
		draw_arc(c, 56.0, 0.0, TAU, 40, Color(accent_color.r, accent_color.g, accent_color.b, 0.55), 1.8, true)
		draw_arc(c, 46.0, _t * 0.4, _t * 0.4 + PI * 1.4, 32, Color(0.96, 0.82, 0.42, 0.65), 1.5, true)
		# Silhueta estilizada do Herói (elmo/cabeça, ombreiras, torso, capa)
		var sil := Color(0.18, 0.24, 0.40, 0.95)
		var rim := Color(0.86, 0.92, 1.0, 0.88)
		# Capa
		var cape := PackedVector2Array([c + Vector2(-24, -6), c + Vector2(24, -6), c + Vector2(32, 46), c + Vector2(-32, 46)])
		draw_colored_polygon(cape, Color(0.42, 0.14, 0.20, 0.82))
		# Torso + ombreiras
		var torso := PackedVector2Array([c + Vector2(-22, -12), c + Vector2(22, -12), c + Vector2(16, 36), c + Vector2(-16, 36)])
		draw_colored_polygon(torso, sil)
		draw_circle(c + Vector2(-22, -6), 11.0, sil)
		draw_circle(c + Vector2(22, -6), 11.0, sil)
		# Cabeça / Elmo
		draw_circle(c + Vector2(0, -28), 16.0, sil)
		draw_arc(c + Vector2(0, -28), 16.0, 0.0, TAU, 24, rim, 1.8, true)
		# Crista dourada sutil
		draw_line(c + Vector2(0, -48), c + Vector2(0, -34), Color(0.98, 0.80, 0.36), 4.0, true)
		# Emblema no peito
		var gem := PackedVector2Array([c + Vector2(0, -2), c + Vector2(8, 8), c + Vector2(0, 18), c + Vector2(-8, 8)])
		draw_colored_polygon(gem, Color(0.98, 0.84, 0.40, 0.95))


class SparkBurstControl extends Control:
	var _color: Color = Color(1.0, 0.86, 0.36)
	var _t: float = 0.0
	var _dur: float = 0.72
	var _parts: Array = []

	func _init(col: Color = Color(1.0, 0.86, 0.36)) -> void:
		_color = col
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in range(22):
			var a := rng.randf_range(0.0, TAU)
			var spd := rng.randf_range(85.0, 230.0)
			_parts.append({
				"vel": Vector2(cos(a), sin(a)) * spd,
				"sz": rng.randf_range(2.5, 6.2),
				"rot": rng.randf_range(0.0, TAU),
			})

	func _process(delta: float) -> void:
		_t += delta
		if _t >= _dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var p := _t / _dur
		var alpha := clampf(1.0 - p * p, 0.0, 1.0)
		# Onda de choque circular expansiva
		draw_arc(c, 22.0 + p * 140.0, 0.0, TAU, 36, Color(_color.r, _color.g, _color.b, alpha * 0.65), 3.0 * (1.0 - p * 0.6), true)
		for pt in _parts:
			var v: Vector2 = pt["vel"]
			var pos := c + v * _t + Vector2(0.0, 120.0 * _t * _t)
			var r := float(pt["sz"]) * (1.0 - p * 0.55)
			draw_circle(pos, r, Color(_color.r, _color.g, _color.b, alpha))
			draw_circle(pos, r * 0.45, Color(1.0, 0.98, 0.90, alpha * 0.9))


class CornerFiligreeControl extends Control:
	var accent: Color = Color(0.98, 0.84, 0.42, 0.90)
	var outset: float = 12.0

	func _init(col: Color = Color(0.98, 0.84, 0.42, 0.90), out_px: float = 12.0) -> void:
		accent = col
		outset = out_px
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var x0 := -outset
		var y0 := -outset
		var x1 := size.x + outset
		var y1 := size.y + outset
		var d := 16.0
		# 4 cantoneiras ornamentais alinhadas à moldura externa do painel
		var corners := [
			[Vector2(x0, y0 + d), Vector2(x0, y0), Vector2(x0 + d, y0)],
			[Vector2(x1 - d, y0), Vector2(x1, y0), Vector2(x1, y0 + d)],
			[Vector2(x0, y1 - d), Vector2(x0, y1), Vector2(x0 + d, y1)],
			[Vector2(x1 - d, y1), Vector2(x1, y1), Vector2(x1, y1 - d)],
		]
		for pts in corners:
			draw_polyline(PackedVector2Array(pts), accent, 2.2, true)
			draw_circle(pts[1], 2.8, Color(1.0, 0.95, 0.76, 0.96))
		# Pequenos diamantes ornamentais no topo e base centrais
		var cx := (x0 + x1) * 0.5
		for cy in [y0, y1]:
			var dia := PackedVector2Array([
				Vector2(cx, cy - 3.5), Vector2(cx + 5.0, cy),
				Vector2(cx, cy + 3.5), Vector2(cx - 5.0, cy),
			])
			draw_colored_polygon(dia, Color(accent.r, accent.g, accent.b, 0.92))
