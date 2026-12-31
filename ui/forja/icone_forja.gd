extends Control
class_name IconeForja
## Mostra uma textura ou desenha um ícone vetorial provisório.

var textura: Texture2D = null:
	set(v):
		textura = v
		queue_redraw()
var simbolo: String = "espada":
	set(v):
		simbolo = v
		queue_redraw()
var cor: Color = EstiloForja.OURO:
	set(v):
		cor = v
		queue_redraw()
var apagado: bool = false:
	set(v):
		apagado = v
		queue_redraw()

var _giro: float = 0.0
var _escala: float = 1.0
var _centro: Vector2 = Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _p(x: float, y: float) -> Vector2:
	return _centro + (Vector2(x, y) * _escala).rotated(_giro)


func _pontos(coords: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var i: int = 0
	while i + 1 < coords.size():
		pts.append(_p(float(coords[i]), float(coords[i + 1])))
		i += 2
	return pts


func _cor(fator: float = 1.0, alfa: float = 1.0) -> Color:
	var c := Color(cor.r * fator, cor.g * fator, cor.b * fator, cor.a * alfa)
	if apagado:
		var l: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
		c = Color(l * 0.65 + 0.08, l * 0.65 + 0.08, l * 0.65 + 0.09, c.a)
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), c.a)


func _poli(coords: Array, c: Color, contorno: bool = true) -> void:
	var pts: PackedVector2Array = _pontos(coords)
	draw_colored_polygon(pts, c)
	if contorno:
		pts.append(pts[0])
		draw_polyline(pts, Color(0.035, 0.025, 0.025, 0.85), maxf(1.0, _escala * 0.035), true)


func _linha(coords: Array, c: Color, largura: float = 0.06) -> void:
	draw_polyline(_pontos(coords), c, maxf(1.0, largura * _escala), true)


func _circulo(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(_p(x, y), r * _escala, c)


func _draw() -> void:
	_centro = size * 0.5
	_escala = minf(size.x, size.y) * 0.5
	_giro = 0.0
	if _escala <= 0.0:
		return
	if textura != null:
		var ts: Vector2 = textura.get_size()
		if ts.x > 0.0 and ts.y > 0.0:
			var k: float = minf(size.x / ts.x, size.y / ts.y)
			var ds: Vector2 = ts * k
			var mod: Color = Color(0.45, 0.45, 0.47, 1.0) if apagado else Color.WHITE
			draw_texture_rect(textura, Rect2(_centro - ds * 0.5, ds), false, mod)
		return

	match simbolo:
		"espada":
			_giro = deg_to_rad(38.0)
			_poli([0, -1, -0.19, -0.69, -0.14, 0.32, 0, 0.32], _cor(1.25))
			_poli([0, -1, 0, 0.32, 0.14, 0.32, 0.19, -0.69], _cor(0.70))
			_poli([-0.50, 0.22, -0.30, 0.34, 0.30, 0.34, 0.50, 0.22, 0.42, 0.49, -0.42, 0.49], _ouro(1.0))
			_poli([-0.10, 0.48, 0.10, 0.48, 0.09, 0.80, -0.09, 0.80], _cor(0.40))
			_poli([0, 0.76, 0.16, 0.88, 0, 1.0, -0.16, 0.88], _ouro(1.1))
			_circulo(0, 0.41, 0.08, _cor(1.5))
			_linha([-0.04, -0.65, -0.03, 0.23], _cor(1.6, 0.8), 0.035)
		"escudo":
			_poli([-0.72, -0.72, 0, -0.94, 0.72, -0.72, 0.65, 0.16, 0.39, 0.59, 0, 0.94, -0.39, 0.59, -0.65, 0.16], _ouro(0.85))
			_poli([-0.53, -0.57, 0, -0.73, 0, 0.70, -0.28, 0.44, -0.47, 0.10], _cor(1.05))
			_poli([0, -0.73, 0.53, -0.57, 0.47, 0.10, 0.28, 0.44, 0, 0.70], _cor(0.58))
			_poli([0, -0.40, 0.23, -0.04, 0, 0.35, -0.23, -0.04], _ouro(1.15))
		"chama":
			_poli([0.08, -0.98, 0.29, -0.53, 0.58, -0.69, 0.55, -0.25, 0.78, 0.13, 0.71, 0.51, 0.40, 0.83, 0, 0.94, -0.43, 0.80, -0.73, 0.45, -0.73, 0.06, -0.40, -0.40, -0.37, -0.02, -0.12, -0.38], _cor(0.95))
			_poli([0.04, -0.40, 0.27, -0.02, 0.43, 0.32, 0.34, 0.62, 0.03, 0.77, -0.30, 0.62, -0.39, 0.34, -0.16, 0.02], _cor(1.35))
			_poli([0.03, 0.05, 0.20, 0.39, 0.13, 0.59, -0.08, 0.60, -0.18, 0.40], Color(0.65, 0.62, 0.55) if apagado else Color(1.0, 0.87, 0.55))
		"cristal":
			_poli([0, -0.98, 0.61, -0.37, 0.46, 0.46, 0, 0.96, -0.46, 0.46, -0.61, -0.37], _cor(0.75))
			_poli([-0.61, -0.37, -0.46, 0.46, 0, 0.96, -0.20, -0.20, 0, -0.98], _cor(0.95))
			_poli([0, -0.98, 0.20, -0.20, 0, 0.96, -0.20, -0.20], _cor(1.35))
			_poli([0, -0.98, 0.61, -0.37, 0.20, -0.20], _cor(1.10))
			_poli([0.20, -0.20, 0.61, -0.37, 0.46, 0.46, 0, 0.96], _cor(0.52))
		"coracao":
			var pts: Array = []
			for i in 40:
				var t: float = TAU * float(i) / 40.0
				var x: float = 16.0 * sin(t) * sin(t) * sin(t)
				var y: float = 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
				pts.append(x / 18.0)
				pts.append(-y / 18.0 - 0.03)
			_poli(pts, _cor(1.0))
			_linha([-0.48, -0.37, -0.30, -0.52, -0.15, -0.43], _cor(1.5), 0.10)
		"raio":
			_poli([0.20, -0.98, -0.65, 0.13, -0.10, 0.13, -0.30, 0.98, 0.68, -0.22, 0.10, -0.22, 0.43, -0.98], _cor(1.1))
		"gota":
			_poli([0, -0.96, 0.30, -0.43, 0.57, 0.03, 0.62, 0.36, 0.43, 0.72, 0, 0.92, -0.43, 0.72, -0.62, 0.36, -0.57, 0.03, -0.30, -0.43], _cor(0.95))
			_linha([-0.33, 0.20, -0.32, 0.43, -0.13, 0.61], _cor(1.55), 0.11)
		"olho":
			_poli([-0.96, 0, -0.57, -0.40, 0, -0.59, 0.57, -0.40, 0.96, 0, 0.57, 0.40, 0, 0.59, -0.57, 0.40], _cor(0.85))
			_circulo(0, 0, 0.40, _cor(1.3))
			_circulo(0, 0, 0.20, Color(0.06, 0.04, 0.06))
			_circulo(-0.10, -0.12, 0.08, Color.WHITE if not apagado else Color.GRAY)
		"asa":
			_poli([-0.75, 0.65, -0.88, -0.55, -0.35, -0.76, 0.92, -0.91, 0.65, -0.49, 0.15, -0.31, 0.70, -0.38, 0.40, -0.02, -0.05, 0.08, 0.43, 0.10, 0.05, 0.43, -0.33, 0.43, -0.02, 0.57, -0.49, 0.83], _cor(1.0))
			_linha([-0.72, 0.74, -0.36, -0.10, 0.45, -0.62], _cor(0.5), 0.09)
		"martelo":
			_giro = deg_to_rad(-35.0)
			_poli([-0.12, -0.40, 0.12, -0.40, 0.15, 0.94, -0.15, 0.94], _ouro(0.65))
			_poli([-0.75, -0.80, 0.48, -0.80, 0.83, -0.66, 0.83, -0.25, 0.48, -0.15, -0.75, -0.15], _cor(0.95))
			_poli([-0.88, -0.88, -0.62, -0.88, -0.62, -0.07, -0.88, -0.07], _ouro(1.0))
			_poli([0.48, -0.88, 0.73, -0.88, 0.73, -0.07, 0.48, -0.07], _ouro(0.85))
		"moeda":
			_circulo(0, 0, 0.85, _ouro(0.65))
			_circulo(0, 0, 0.72, _ouro(1.0))
			draw_arc(_centro, _escala * 0.53, 0, TAU, 32, _ouro(0.65), maxf(1.0, _escala * 0.07), true)
			_poli([0, -0.36, 0.25, 0, 0, 0.36, -0.25, 0], _ouro(0.65), false)
		"cadeado":
			draw_arc(_p(0, -0.20), _escala * 0.39, PI, TAU, 20, _cor(), maxf(1.5, _escala * 0.18), true)
			_linha([-0.39, -0.2, -0.39, 0.1], _cor(), 0.18)
			_linha([0.39, -0.2, 0.39, 0.1], _cor(), 0.18)
			_poli([-0.62, -0.05, 0.62, -0.05, 0.62, 0.82, -0.62, 0.82], _cor(0.9))
			_circulo(0, 0.32, 0.13, Color(0.08, 0.07, 0.07))
		_:
			var estrela: Array = []
			for i in 10:
				var ang: float = -PI * 0.5 + float(i) * PI / 5.0
				var rr: float = 0.94 if i % 2 == 0 else 0.40
				estrela.append(cos(ang) * rr)
				estrela.append(sin(ang) * rr)
			_poli(estrela, _cor(1.1))
			_circulo(0, 0, 0.18, _cor(0.55))

func _ouro(fator: float) -> Color:
	if apagado:
		return Color(0.40 * fator, 0.38 * fator, 0.36 * fator)
	return Color(minf(0.80 * fator, 1.0), minf(0.57 * fator, 1.0), minf(0.29 * fator, 1.0))
