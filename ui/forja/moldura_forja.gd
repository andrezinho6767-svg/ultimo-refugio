extends Control
class_name MolduraForja
## Moldura ornamental desenhada sobre os painéis.

@export var secundaria: bool = false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _losango(p: Vector2, r: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), c)

func _draw() -> void:
	var inset: float = 5.0 if secundaria else 7.0
	var r := Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0)
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	draw_rect(r, Color(0.65, 0.47, 0.25, 0.35 if secundaria else 0.65), false, 1.0)
	var cantos: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var dirs: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var comp: float = 15.0 if secundaria else 30.0
	for i in 4:
		var p: Vector2 = cantos[i]
		var d: Vector2 = dirs[i]
		var c: Color = Color(0.72, 0.52, 0.28, 0.75 if secundaria else 1.0)
		draw_polyline(PackedVector2Array([p + Vector2(d.x * comp, 0), p, p + Vector2(0, d.y * comp)]), c, 2.0 if secundaria else 3.0, true)
		var meio: Vector2 = p + d * (4.0 if secundaria else 7.0)
		_losango(meio, 3.5 if secundaria else 6.0, Color(0.08, 0.05, 0.04))
		_losango(meio, 2.2 if secundaria else 4.0, c)
	if not secundaria:
		for p: Vector2 in [Vector2(size.x * 0.5, inset), Vector2(size.x * 0.5, size.y - inset)]:
			_losango(p, 8.0, Color(0.08, 0.05, 0.04))
			_losango(p, 5.0, EstiloForja.OURO)
		for p: Vector2 in [Vector2(inset, size.y * 0.5), Vector2(size.x - inset, size.y * 0.5)]:
			_losango(p, 8.0, Color(0.08, 0.05, 0.04))
			_losango(p, 5.0, EstiloForja.OURO)

	if secundaria:
		# Marcas discretas no centro das quatro bordas dos painéis laterais.
		var suave := Color(0.72, 0.52, 0.28, 0.68)
		var escuro := Color(0.065, 0.05, 0.05, 0.98)
		for x: float in [r.position.x, r.end.x]:
			for fracao: float in [0.25, 0.5, 0.75]:
				var y: float = size.y * fracao
				var comprimento: float = 24.0 if fracao == 0.5 else 12.0
				draw_line(Vector2(x, y-comprimento), Vector2(x, y+comprimento), suave, 1.5, true)
				_losango(Vector2(x, y), 4.5 if fracao == 0.5 else 3.0, escuro)
				_losango(Vector2(x, y), 3.0 if fracao == 0.5 else 2.0, suave)
		for y: float in [r.position.y, r.end.y]:
			var x: float = size.x * 0.5
			draw_line(Vector2(x-42, y), Vector2(x+42, y), suave, 1.5, true)
			for dx: float in [-18.0, 0.0, 18.0]:
				_losango(Vector2(x+dx, y), 5.0 if dx == 0.0 else 3.0, escuro)
				_losango(Vector2(x+dx, y), 3.5 if dx == 0.0 else 2.0, suave)
			var direcao: float = 1.0 if y == r.position.y else -1.0
			draw_polyline(PackedVector2Array([
				Vector2(x-30, y), Vector2(x-18, y+direcao*4),
				Vector2(x, y+direcao*5), Vector2(x+18, y+direcao*4),
				Vector2(x+30, y)
			]), Color(suave.r, suave.g, suave.b, 0.45), 1.0, true)
