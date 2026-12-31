@tool
extends Button
class_name BotaoFlutuante
## Botão flutuante com bordas ornamentadas, no mesmo visual dos botões de upgrade da Forja:
## sombra projetada quase fixa, corpo que oscila de leve, cantoneiras e losangos dourados.
##
## Sinais: usa o "pressed" normal do Button.

enum Estilo { BRONZE, FORJA, PERIGO }

@export var estilo: Estilo = Estilo.BRONZE:
	set(v):
		estilo = v
		if is_node_ready():
			_atualizar_estilo()
			queue_redraw()
@export var tamanho_fonte: int = 20:
	set(v):
		tamanho_fonte = v
		add_theme_font_size_override("font_size", v)
@export var flutuar: bool = true
## Fase da oscilação, para botões vizinhos não flutuarem juntos.
@export var fase: float = 0.0

const FONTE_TITULO := preload("res://ui/forja/fontes/Cinzel.ttf")

var _visual: Control
var _fundo: Control
var _bordas: Control
var _tempo: float = 0.0
var _desloc: float = 0.0
var _destaque: float = 0.0
var _hover: bool = false
var _pressionado: bool = false
var _corpo: StyleBoxFlat
var _brilho: StyleBoxFlat
var _sombra: StyleBoxFlat
var _cor_borda: Color = EstiloForja.OURO


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = false
	add_theme_font_override("font", FONTE_TITULO)
	add_theme_font_size_override("font_size", tamanho_fonte)
	for estado in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color(0, 0, 0, 0))
	add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
	add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))
	add_theme_color_override("font_focus_color", Color(0, 0, 0, 0))
	add_theme_color_override("font_disabled_color", Color(0, 0, 0, 0))

	_visual = Control.new()
	_visual.name = "VisualFlutuante"
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)
	_fundo = Control.new()
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_fundo)
	_fundo.draw.connect(_desenhar_fundo)
	_bordas = Control.new()
	_bordas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_bordas)
	_bordas.draw.connect(_desenhar_bordas)

	mouse_entered.connect(func() -> void:
		_hover = true
		_animar())
	mouse_exited.connect(func() -> void:
		_hover = false
		_pressionado = false
		_animar())
	button_down.connect(func() -> void:
		_pressionado = true
		_animar())
	button_up.connect(func() -> void:
		_pressionado = false
		_animar())
	focus_entered.connect(_animar)
	focus_exited.connect(_animar)
	resized.connect(_organizar)
	_atualizar_estilo()
	_organizar()


func _atualizar_estilo() -> void:
	match estilo:
		Estilo.FORJA:
			_corpo = EstiloForja.caixa(Color(0.40, 0.15, 0.05), Color(0.95, 0.62, 0.28), 2, 6, 10, Color(0.95, 0.35, 0.08, 0.28))
			_cor_borda = Color(1.0, 0.76, 0.36)
		Estilo.PERIGO:
			_corpo = EstiloForja.caixa(Color(0.24, 0.06, 0.05), Color(0.70, 0.30, 0.22), 2, 6, 8, Color(0, 0, 0, 0.6))
			_cor_borda = Color(0.85, 0.42, 0.30)
		_:
			_corpo = EstiloForja.caixa(Color(0.13, 0.09, 0.07), Color(0.62, 0.44, 0.24), 2, 6, 8, Color(0, 0, 0, 0.6))
			_cor_borda = EstiloForja.OURO
	_brilho = EstiloForja.caixa(Color(0, 0, 0, 0), Color(1.0, 0.80, 0.45, 0.0), 0, 8, 16, Color(1.0, 0.55, 0.18, 0.0))
	_sombra = EstiloForja.caixa(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0), 0, 8, 14, Color(0, 0, 0, 0.55))
	_sombra.bg_color = Color(0, 0, 0, 0.45)


func _organizar() -> void:
	if _visual == null:
		return
	for c: Control in [_visual, _fundo, _bordas]:
		c.position = Vector2.ZERO if c != _visual else Vector2(0, _desloc)
		c.size = size
	pivot_offset = size * 0.5
	_redesenhar()


func _redesenhar() -> void:
	queue_redraw()
	if _fundo:
		_fundo.queue_redraw()
	if _bordas:
		_bordas.queue_redraw()


func _process(delta: float) -> void:
	if _visual == null or not is_visible_in_tree():
		return
	if flutuar and not Engine.is_editor_hint():
		_tempo += delta
	var alvo_dest := 1.0 if (_hover or has_focus()) and not disabled else 0.0
	_destaque = lerpf(_destaque, alvo_dest, clampf(delta * 10.0, 0.0, 1.0))
	var novo := 0.0
	if flutuar and not Engine.is_editor_hint():
		novo = sin(_tempo * 1.6 + fase) * 2.2
	novo -= 4.0 * _destaque
	if _pressionado:
		novo += 3.5
	if not is_equal_approx(novo, _desloc):
		_desloc = novo
		_visual.position = Vector2(0, _desloc)
		_redesenhar()
	elif _destaque > 0.001 and _destaque < 0.999:
		_redesenhar()


func _animar() -> void:
	if not is_inside_tree():
		return
	pivot_offset = size * 0.5
	var alvo := 1.0
	if _pressionado:
		alvo = 0.96
	elif (_hover or has_focus()) and not disabled:
		alvo = 1.045
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * alvo, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_redesenhar()


func _draw() -> void:
	if _sombra == null:
		return
	var elev := 3.0 if _pressionado else 8.0 + 5.0 * _destaque
	_sombra.draw(get_canvas_item(), Rect2(Vector2(1.0, elev + _desloc * 0.25), size))


func _desenhar_fundo() -> void:
	if _corpo == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	if _destaque > 0.01:
		_brilho.shadow_color = Color(1.0, 0.55, 0.18, 0.35 * _destaque)
		_brilho.draw(_fundo.get_canvas_item(), r)
	_corpo.draw(_fundo.get_canvas_item(), r)
	# leve degradê: faixa clara no topo
	_fundo.draw_rect(Rect2(Vector2(4, 3), Vector2(size.x - 8, size.y * 0.42)), Color(1, 0.85, 0.6, 0.05 + 0.04 * _destaque))
	# texto desenhado junto do visual para acompanhar a flutuação
	var fonte := FONTE_TITULO
	var fs := tamanho_fonte
	var cor := Color(1.0, 0.91, 0.72) if estilo == Estilo.FORJA else Color(0.91, 0.80, 0.60)
	if _hover or has_focus():
		cor = Color(1.0, 0.96, 0.84)
	if disabled:
		cor = Color(0.48, 0.45, 0.43)
	var ts := fonte.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := Vector2((size.x - ts.x) * 0.5, (size.y - ts.y) * 0.5 + fonte.get_ascent(fs))
	_fundo.draw_string_outline(fonte, pos + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.06, 0.02, 0.0, 0.85))
	_fundo.draw_string(fonte, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor)


func _losango(p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	_bordas.draw_colored_polygon(pts, c)
	pts.append(pts[0])
	_bordas.draw_polyline(pts, Color(0.05, 0.035, 0.025, 0.95), 1.0, true)


func _desenhar_bordas() -> void:
	var w := size.x
	var h := size.y
	var k := clampf(minf(w / 150.0, h / 56.0), 0.55, 1.35)
	var c := _cor_borda.lerp(Color(1.0, 0.86, 0.55), _destaque * 0.6)
	if disabled:
		c = Color(0.35, 0.32, 0.30)
	var escuro := Color(0.07, 0.045, 0.03, 0.95)
	var d := _bordas
	var i := 4.5 * k
	d.draw_rect(Rect2(Vector2(i, i), Vector2(w - 2 * i, h - 2 * i)), escuro, false, 2.0)
	d.draw_rect(Rect2(Vector2(i + 1.0, i + 1.0), Vector2(w - 2 * i - 2.0, h - 2 * i - 2.0)), Color(c.r, c.g, c.b, 0.78), false, 1.0, true)
	var cantos: Array[Vector2] = [Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
	var dirs: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for n in 4:
		var p := cantos[n]
		var v := dirs[n]
		var braco := 15.0 * k
		var pts := PackedVector2Array([p + Vector2(v.x * braco, -v.y * 1.5), p - v * 1.5, p + Vector2(-v.x * 1.5, v.y * braco)])
		d.draw_polyline(pts, escuro, 5.0 * k, true)
		d.draw_polyline(pts, c.lightened(0.12), 2.4 * k, true)
		_losango(p + v, 4.2 * k, c.lightened(0.18))
	for p: Vector2 in [Vector2(w * 0.5, 0), Vector2(w * 0.5, h)]:
		var l := 14.0 * k
		d.draw_line(p - Vector2(l, 0), p + Vector2(l, 0), c.lightened(0.1), 2.5 * k, true)
		_losango(p, 4.6 * k, c.lightened(0.15))
	if has_focus():
		var foco := EstiloForja.caixa(Color(0, 0, 0, 0), Color(1.0, 0.91, 0.70, 0.72), 1, 6)
		foco.draw_center = false
		foco.draw(d.get_canvas_item(), Rect2(Vector2(-3.5, -3.5), size + Vector2(7, 7)))
