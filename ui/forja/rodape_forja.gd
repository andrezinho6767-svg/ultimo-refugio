extends Control
class_name RodapeForja
## Faixa ornamental do rodapé. Linha superior: gravações ou resultado.
## Linha inferior: instruções de controle.

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _losango(p: Vector2, rx: float, ry: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -ry), p + Vector2(rx, 0),
		p + Vector2(0, ry), p + Vector2(-rx, 0)
	]), c)

func _espelho(x: float, y: float, lado: float) -> Vector2:
	return Vector2(size.x * 0.5 + x * lado, y)

func _runa(centro: Vector2, indice: int, c: Color) -> void:
	var s: float = 4.0
	draw_line(centro + Vector2(0, -s), centro + Vector2(0, s), c, 1.0, true)
	match indice % 4:
		0:
			draw_polyline(PackedVector2Array([centro + Vector2(0, -s), centro + Vector2(3, -1.5), centro + Vector2(0, 1)]), c, 1.0, true)
		1:
			draw_line(centro + Vector2(-3, -3), centro + Vector2(3, 2), c, 1.0, true)
		2:
			draw_polyline(PackedVector2Array([centro + Vector2(-3, 2), centro + Vector2(0, -1), centro + Vector2(3, -4)]), c, 1.0, true)
		_:
			draw_polyline(PackedVector2Array([centro + Vector2(-3, -3), centro + Vector2(3, -3), centro + Vector2(-3, 3), centro + Vector2(3, 3)]), c, 1.0, true)

func _curva(pontos: Array, lado: float, c: Color, largura: float = 1.2) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var t: float = float(i) / 16.0
		var q: Vector2 = (pontos[0] as Vector2).bezier_interpolate(pontos[1], pontos[2], pontos[3], t)
		pts.append(_espelho(q.x, q.y, lado))
	draw_polyline(pts, c, largura, true)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 100.0 or h < 10.0:
		return
	var ouro := Color(0.82, 0.61, 0.32)
	var bronze := Color(0.48, 0.33, 0.18)
	var suave := Color(0.65, 0.46, 0.25, 0.78)
	var escuro := Color(0.055, 0.038, 0.035)
	var meio: float = w * 0.5

	var fundo := EstiloForja.caixa(Color(0.105, 0.070, 0.052, 0.98), bronze, 1, 4, 8, Color(0, 0, 0, 0.65))
	fundo.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(Vector2(4, 4), Vector2(w - 8, h - 8)), Color(0.55, 0.38, 0.21, 0.65), false, 1.0)
	draw_line(Vector2(12, 0), Vector2(w - 12, 0), ouro, 1.5, true)
	draw_line(Vector2(12, h), Vector2(w - 12, h), bronze, 1.5, true)

	# Divisória fina entre gravações e instruções.
	draw_line(Vector2(30, 26), Vector2(w - 30, 26), Color(0.48, 0.33, 0.18, 0.55), 1.0, true)

	for lado: float in [-1.0, 1.0]:
		for yy: float in [4.0, h - 4.0]:
			var v: float = 1.0 if yy < h * 0.5 else -1.0
			var p: Vector2 = _espelho(meio - 4.0, yy, lado)
			draw_polyline(PackedVector2Array([
				p + Vector2(-lado * 32.0, 0),
				p,
				p + Vector2(0, v * 14.0)
			]), ouro, 2.5, true)

		var canto: Vector2 = _espelho(meio - 15.0, h * 0.5, lado)
		_losango(canto, 4.0, 6.0, ouro)
		_losango(canto, 1.5, 2.5, escuro)

		# Volutas e inscrição rúnica na linha superior.
		_curva([Vector2(4, 16), Vector2(18, 5), Vector2(34, 6), Vector2(40, 13)], lado, ouro, 1.2)
		_curva([Vector2(40, 13), Vector2(44, 21), Vector2(29, 23), Vector2(29, 16)], lado, suave, 1.1)
		_curva([Vector2(4, 16), Vector2(20, 25), Vector2(43, 24), Vector2(57, 16)], lado, suave, 1.0)

		for trecho in 3:
			var inicio: float = 68.0 + float(trecho) * (meio - 112.0) / 3.0
			var fim: float = 68.0 + float(trecho + 1) * (meio - 112.0) / 3.0
			var centro_t: float = (inicio + fim) * 0.5
			var alcance: float = minf(44.0, (fim - inicio) * 0.32)

			draw_line(_espelho(inicio + 6, 16, lado), _espelho(centro_t - alcance - 9, 16, lado), bronze, 1.0, true)
			draw_line(_espelho(centro_t + alcance + 9, 16, lado), _espelho(fim - 6, 16, lado), bronze, 1.0, true)

			for i in 7:
				var x: float = centro_t - 39.0 + float(i) * 13.0
				_runa(_espelho(x, 16, lado), i + trecho, Color(0.77, 0.56, 0.32, 0.88))

			for xx: float in [inicio, fim]:
				var d: Vector2 = _espelho(xx, 16, lado)
				_losango(d, 4.0, 4.0, ouro)

		# Divisórias com losangos delimitam as dicas da linha inferior.
		for xx: float in [32.0, 70.0]:
			var d: Vector2 = _espelho(meio - xx, 43.0, lado)
			_losango(d, 3.5, 5.0, ouro)
		draw_line(_espelho(meio - 32.0, 43, lado), _espelho(meio - 70.0, 43, lado), bronze, 1.0, true)

		var separador: float = 65.0
		for yy: float in [34.0, 48.0]:
			draw_line(_espelho(separador, yy, lado), _espelho(separador, 43, lado), suave, 1.0, true)
		_losango(_espelho(separador, 43, lado), 4.0, 5.0, ouro)

		# Volutas próximas ao brasão.
		var cy: float = 43.0
		_curva([Vector2(24, cy - 10), Vector2(38, cy - 18), Vector2(49, cy - 8), Vector2(57, cy - 12)], lado, ouro, 1.4)
		_curva([Vector2(24, cy + 10), Vector2(38, cy + 18), Vector2(49, cy + 8), Vector2(57, cy + 12)], lado, suave, 1.2)
		_curva([Vector2(25, cy), Vector2(37, cy - 4), Vector2(47, cy + 4), Vector2(58, cy)], lado, ouro, 1.2)

	# Brasão central, alinhado à faixa inferior para deixar a inscrição superior livre.
	var c := Vector2(meio, 43.0)
	var escudo := PackedVector2Array([
		c + Vector2(0, -17), c + Vector2(20, -10),
		c + Vector2(21, 3), c + Vector2(12, 12),
		c + Vector2(0, 16), c + Vector2(-12, 12),
		c + Vector2(-21, 3), c + Vector2(-20, -10)
	])
	draw_colored_polygon(escudo, Color(0.12, 0.075, 0.065))
	escudo.append(escudo[0])
	draw_polyline(escudo, escuro, 4.0, true)
	draw_polyline(escudo, EstiloForja.OURO_CLARO, 1.6, true)

	var chama := PackedVector2Array([
		c + Vector2(1, -12), c + Vector2(4, -5), c + Vector2(8, -7),
		c + Vector2(9, 3), c + Vector2(5, 10), c + Vector2(0, 12),
		c + Vector2(-6, 9), c + Vector2(-9, 3), c + Vector2(-6, -4),
		c + Vector2(-3, -1)
	])
	draw_colored_polygon(chama, Color(0.93, 0.46, 0.17))
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -3), c + Vector2(4, 4), c + Vector2(2, 9),
		c + Vector2(-3, 9), c + Vector2(-4, 4)
	]), Color(1.0, 0.81, 0.45))

static func faixa_texto(w: float) -> Vector2:
	var meio: float = w * 0.5
	return Vector2(78.0, meio - 82.0)
