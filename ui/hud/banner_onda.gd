extends Control
class_name BannerOnda
## Banner de onda com moldura ornamentada e animação.
##
## Conecte ao WaveManager do jogo:
##   wave_manager.wave_started.connect(banner.ao_wave_started)   # (wave: int, is_boss: bool)
##   wave_manager.wave_cleared.connect(banner.ao_wave_cleared)   # (wave: int)
## Ou chame direto: banner.mostrar_inicio(3), banner.mostrar_inicio(5, true), banner.mostrar_limpa(3).
##
## Sinais:
##   banner_exibido(texto: String)
##   banner_terminou()

signal banner_exibido(texto: String)
signal banner_terminou

@export var duracao_visivel: float = 1.8
@export var conectar_autoload_wave_manager: bool = true
@export var nome_autoload: String = "WaveManager"

var _painel: Control
var _titulo: Label
var _subtitulo: Label
var _fila: Array[Dictionary] = []
var _ocupado: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = load("res://ui/forja/tema_forja.tres")
	_montar()
	if conectar_autoload_wave_manager:
		var wm := get_node_or_null("/root/" + nome_autoload)
		if wm != null:
			if wm.has_signal("wave_started"):
				wm.connect("wave_started", ao_wave_started)
			if wm.has_signal("wave_cleared"):
				wm.connect("wave_cleared", ao_wave_cleared)


func _montar() -> void:
	_painel = Control.new()
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.size = Vector2(560, 130)
	add_child(_painel)
	_painel.draw.connect(_desenhar_painel)

	_titulo = EstiloForja.rotulo("", 52, EstiloForja.OURO_CLARO, true, HORIZONTAL_ALIGNMENT_CENTER)
	_titulo.add_theme_constant_override("outline_size", 10)
	_titulo.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.01, 0.9))
	_painel.add_child(_titulo)

	_subtitulo = EstiloForja.rotulo("", 20, EstiloForja.TEXTO, false, HORIZONTAL_ALIGNMENT_CENTER)
	_painel.add_child(_subtitulo)
	_painel.modulate.a = 0.0
	_posicionar()
	resized.connect(_posicionar)


func _posicionar() -> void:
	if _painel == null:
		return
	_painel.size = Vector2(minf(560.0, size.x - 40.0), 130)
	_painel.pivot_offset = _painel.size * 0.5
	_painel.position = Vector2((size.x - _painel.size.x) * 0.5, size.y * 0.18)
	_titulo.position = Vector2(0, 18)
	_titulo.size = Vector2(_painel.size.x, 66)
	_subtitulo.position = Vector2(0, 82)
	_subtitulo.size = Vector2(_painel.size.x, 30)
	_painel.queue_redraw()


func _losango(p: Vector2, r: float, c: Color) -> void:
	_painel.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), c)


func _desenhar_painel() -> void:
	var w := _painel.size.x
	var h := _painel.size.y
	var ouro := EstiloForja.OURO
	var bronze := EstiloForja.BRONZE
	# faixa central com pontas chanfradas
	var pts := PackedVector2Array([
		Vector2(36, 8), Vector2(w - 36, 8), Vector2(w - 6, h * 0.5), Vector2(w - 36, h - 8),
		Vector2(36, h - 8), Vector2(6, h * 0.5)])
	_painel.draw_colored_polygon(pts, Color(0.07, 0.045, 0.035, 0.88))
	var linha := pts.duplicate()
	linha.append(pts[0])
	_painel.draw_polyline(linha, Color(0.04, 0.025, 0.02), 6.0, true)
	_painel.draw_polyline(linha, ouro, 2.2, true)
	var interno := PackedVector2Array()
	for p in pts:
		interno.append(Vector2(w * 0.5, h * 0.5) + (p - Vector2(w * 0.5, h * 0.5)) * 0.94)
	interno.append(interno[0])
	_painel.draw_polyline(interno, Color(bronze.r, bronze.g, bronze.b, 0.9), 1.2, true)
	# pontas laterais com losangos
	for x: float in [6.0, w - 6.0]:
		_losango(Vector2(x, h * 0.5), 11.0, Color(0.06, 0.04, 0.03))
		_losango(Vector2(x, h * 0.5), 7.0, ouro)
		_losango(Vector2(x, h * 0.5), 3.0, Color(0.95, 0.45, 0.15))
	# ornamentos centrais superior e inferior
	for y: float in [8.0, h - 8.0]:
		_losango(Vector2(w * 0.5, y), 8.0, Color(0.06, 0.04, 0.03))
		_losango(Vector2(w * 0.5, y), 5.0, EstiloForja.OURO_CLARO)
		_painel.draw_line(Vector2(w * 0.5 - 70, y), Vector2(w * 0.5 - 12, y), ouro, 2.0, true)
		_painel.draw_line(Vector2(w * 0.5 + 12, y), Vector2(w * 0.5 + 70, y), ouro, 2.0, true)


# ------------------------------------------------------------- API

func ao_wave_started(wave: int, is_boss: bool = false) -> void:
	mostrar_inicio(wave, is_boss)


func ao_wave_cleared(wave: int) -> void:
	mostrar_limpa(wave)


func mostrar_inicio(onda: int, chefe: bool = false) -> void:
	if chefe:
		_enfileirar("CHEFE", "Onda %d · prepare-se" % onda, Color(1.0, 0.42, 0.26))
	else:
		_enfileirar("ONDA %d" % onda, "Os inimigos se aproximam", EstiloForja.OURO_CLARO)


func mostrar_limpa(onda: int) -> void:
	_enfileirar("ONDA %d CONCLUÍDA" % onda, "O refúgio resiste", Color(0.72, 0.86, 0.55))


## Mostra um texto livre no mesmo banner.
func mostrar_texto(titulo: String, subtitulo: String = "", cor: Color = EstiloForja.OURO_CLARO) -> void:
	_enfileirar(titulo, subtitulo, cor)


func _enfileirar(titulo: String, subtitulo: String, cor: Color) -> void:
	_fila.append({"t": titulo, "s": subtitulo, "c": cor})
	if not _ocupado:
		_processar()


func _processar() -> void:
	_ocupado = true
	while not _fila.is_empty():
		var item: Dictionary = _fila.pop_front()
		await _exibir(str(item["t"]), str(item["s"]), item["c"])
	_ocupado = false


func _exibir(titulo: String, subtitulo: String, cor: Color) -> void:
	_posicionar()
	_titulo.text = titulo
	var fonte := _titulo.get_theme_font("font")
	var tamanho := 52
	while tamanho > 20 and fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > _painel.size.x - 110.0:
		tamanho -= 1
	_titulo.add_theme_font_size_override("font_size", tamanho)
	_titulo.add_theme_color_override("font_color", cor)
	_subtitulo.text = subtitulo
	var destino := _painel.position
	_painel.position = destino + Vector2(0, -26)
	_painel.scale = Vector2(0.82, 0.82)
	_painel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_painel, "modulate:a", 1.0, 0.28)
	tw.tween_property(_painel, "position", destino, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_painel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_exibido.emit(titulo)
	await tw.finished
	await get_tree().create_timer(duracao_visivel).timeout
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_painel, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_painel, "position", destino + Vector2(0, -18), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw2.finished
	banner_terminou.emit()
