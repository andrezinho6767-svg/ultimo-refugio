extends Control
class_name IconeHabilidade
## Ícones procedurais de habilidades e buffs, desenhados em vetor como os da Forja.
## Tipos: espada, chama, escudo, cura, veneno, raio, arco, vazio.

var tipo: String = "espada":
	set(v):
		tipo = v
		queue_redraw()
var cor_personalizada: Color = Color(0, 0, 0, 0):
	set(v):
		cor_personalizada = v
		queue_redraw()

const ESCURO := Color(0.055, 0.035, 0.03, 0.95)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## Converte nomes de ícones ou os símbolos curtos do SkillDatabase em um tipo de ícone.
static func tipo_de(simbolo: String, padrao: String = "espada") -> String:
	var s := simbolo.strip_edges().to_lower()
	match s:
		"", "-":
			return "vazio"
		"espada", "sword", "ataque", "x", "r", "i", "c", "⚔":
			return "espada"
		"chama", "fogo", "fire", "flame", "f", "✦":
			return "chama"
		"escudo", "shield", "defesa", "e", "m", "p", "o":
			return "escudo"
		"cura", "heal", "+", "✚":
			return "cura"
		"veneno", "poison", "v":
			return "veneno"
		"raio", "lightning", "t", "a", "s":
			return "raio"
		"arco", "flecha", "bow", "3":
			return "arco"
		_:
			return padrao


func _p(x: float, y: float, ang: float = 0.0) -> Vector2:
	return size * 0.5 + Vector2(x, y).rotated(ang) * minf(size.x, size.y) * 0.5


func _poli(coords: Array, cor: Color, ang: float = 0.0, contorno: bool = true) -> void:
	var pts := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		pts.append(_p(float(coords[i]), float(coords[i + 1]), ang))
	if contorno:
		var fechado := pts.duplicate()
		fechado.append(pts[0])
		draw_polyline(fechado, ESCURO, maxf(2.0, minf(size.x, size.y) * 0.07), true)
	draw_colored_polygon(pts, cor)


func _cor(padrao: Color) -> Color:
	return cor_personalizada if cor_personalizada.a > 0.0 else padrao


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	match tipo:
		"espada":
			var a := PI * 0.25
			_poli([0, -0.98, 0.20, -0.66, 0.16, 0.30, -0.16, 0.30, -0.20, -0.66], _cor(Color(0.78, 0.78, 0.72)), a)
			_poli([0, -0.98, 0.20, -0.66, 0.16, 0.30, 0, 0.30], Color(0.46, 0.49, 0.50), a, false)
			_poli([-0.46, 0.25, 0.46, 0.25, 0.40, 0.43, -0.40, 0.43], EstiloForja.OURO, a)
			_poli([-0.12, 0.43, 0.12, 0.43, 0.12, 0.80, -0.12, 0.80], Color(0.55, 0.32, 0.17), a)
			_poli([0, 0.73, 0.18, 0.87, 0, 1.0, -0.18, 0.87], EstiloForja.OURO_CLARO, a)
		"chama":
			_poli([0.08, -0.98, 0.30, -0.52, 0.52, -0.66, 0.76, -0.12, 0.78, 0.34, 0.54, 0.76, 0.0, 0.95, -0.52, 0.74, -0.76, 0.30, -0.62, -0.16, -0.38, -0.40, -0.30, -0.05, -0.08, -0.46], _cor(Color(0.92, 0.39, 0.12)))
			_poli([0.04, -0.38, 0.38, 0.08, 0.42, 0.46, 0.20, 0.72, -0.16, 0.72, -0.40, 0.44, -0.32, 0.08], Color(1.0, 0.72, 0.30), 0.0, false)
			_poli([0.02, 0.02, 0.20, 0.36, 0.12, 0.58, -0.12, 0.56, -0.20, 0.36], Color(1.0, 0.92, 0.66), 0.0, false)
		"escudo":
			_poli([0, -0.94, 0.76, -0.64, 0.70, 0.12, 0.46, 0.56, 0, 0.96, -0.46, 0.56, -0.70, 0.12, -0.76, -0.64], EstiloForja.OURO)
			_poli([0, -0.72, 0.55, -0.49, 0.50, 0.10, 0.32, 0.43, 0, 0.72, -0.32, 0.43, -0.50, 0.10, -0.55, -0.49], _cor(Color(0.28, 0.42, 0.62)), 0.0, false)
			_poli([0, -0.72, 0.55, -0.49, 0.50, 0.10, 0.32, 0.43, 0, 0.72], Color(0, 0, 0, 0.20), 0.0, false)
			_poli([0, -0.40, 0.16, -0.10, 0.34, 0.0, 0.16, 0.10, 0, 0.42, -0.16, 0.10, -0.34, 0.0, -0.16, -0.10], EstiloForja.OURO_CLARO, 0.0, false)
		"cura":
			var verde := _cor(Color(0.48, 0.80, 0.43))
			_poli([-0.24, -0.84, 0.24, -0.84, 0.24, -0.24, 0.84, -0.24, 0.84, 0.24, 0.24, 0.24, 0.24, 0.84, -0.24, 0.84, -0.24, 0.24, -0.84, 0.24, -0.84, -0.24, -0.24, -0.24], verde)
		"veneno":
			_poli([0, -0.92, 0.48, -0.16, 0.66, 0.26, 0.52, 0.66, 0.0, 0.90, -0.52, 0.66, -0.66, 0.26, -0.48, -0.16], _cor(Color(0.58, 0.80, 0.26)))
			draw_circle(_p(-0.22, 0.28), minf(size.x, size.y) * 0.08, Color(0.85, 0.94, 0.58))
		"raio":
			_poli([0.18, -0.96, -0.62, 0.12, -0.10, 0.12, -0.28, 0.96, 0.66, -0.24, 0.10, -0.24, 0.42, -0.96], _cor(Color(0.74, 0.58, 0.96)))
		"arco":
			var a := PI * 0.25
			_poli([0, -0.96, 0.40, -0.38, 0.14, -0.44, 0.14, 0.76, -0.14, 0.76, -0.14, -0.44, -0.40, -0.38], _cor(Color(0.82, 0.68, 0.40)), a)
			_poli([-0.40, 0.40, -0.12, 0.52, -0.12, 0.92, -0.40, 0.80], Color(0.55, 0.35, 0.20), a)
			_poli([0.40, 0.40, 0.12, 0.52, 0.12, 0.92, 0.40, 0.80], Color(0.55, 0.35, 0.20), a)
