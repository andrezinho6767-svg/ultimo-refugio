extends Node
## Comportamento reutilizável dos medalhões AR do Lobby Altar.
## Tamanho, hover, foco, clique e flutuação ficam aqui, iguais para todos.

const BASE_W := 112.0
const BASE_H := 70.0
const ESCALA_ALVO := 1.20
const ESCALA_MIN := 1.15
const ESCALA_MAX := 1.25
const FONTE_ROTULO := 16
const CONTORNO_ROTULO := 3
const Tema := preload("res://scripts/ui/PainelTema.gd")

signal som_pedido(tipo: String)

var _botao: Button
var _fase: float = 0.0
var _base_y: float = 0.0
var _hover: bool = false
var _foco: bool = false
var _pressionado: bool = false
var _tw: Tween


static func escala_para(altura_livre: float, quantidade: int) -> float:
	if quantidade <= 0 or altura_livre <= 0.0:
		return ESCALA_ALVO
	var cabe := (altura_livre / float(quantidade) - 6.0) / BASE_H
	if cabe < ESCALA_MIN:
		return maxf(cabe, 0.72)
	return clampf(minf(ESCALA_ALVO, cabe), ESCALA_MIN, ESCALA_MAX)


static func tamanho(escala: float) -> Vector2:
	return Vector2(BASE_W * escala, BASE_H * escala)


static func aplicar(botao: Button) -> Node:
	if botao == null:
		return null
	var existente := botao.get_node_or_null("MedalhaARFx")
	if existente != null:
		return existente
	var fx := new()
	fx.name = "MedalhaARFx"
	botao.add_child(fx)
	fx._ligar(botao)
	return fx


func _ligar(botao: Button) -> void:
	_botao = botao
	_botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_botao.focus_mode = Control.FOCUS_ALL
	_botao.pivot_offset = _botao.size * 0.5
	if not _botao.mouse_entered.is_connected(_on_hover.bind(true)):
		_botao.mouse_entered.connect(_on_hover.bind(true))
	if not _botao.mouse_exited.is_connected(_on_hover.bind(false)):
		_botao.mouse_exited.connect(_on_hover.bind(false))
	if not _botao.focus_entered.is_connected(_on_foco.bind(true)):
		_botao.focus_entered.connect(_on_foco.bind(true))
	if not _botao.focus_exited.is_connected(_on_foco.bind(false)):
		_botao.focus_exited.connect(_on_foco.bind(false))
	if not _botao.button_down.is_connected(_on_press.bind(true)):
		_botao.button_down.connect(_on_press.bind(true))
	if not _botao.button_up.is_connected(_on_press.bind(false)):
		_botao.button_up.connect(_on_press.bind(false))
	_fase = float(_botao.get_index()) * 0.45
	padronizar_rotulo()
	_montar_halo()
	_aplicar_visual()
	if not _botao.pressed.is_connected(_on_clique):
		_botao.pressed.connect(_on_clique)


func padronizar_rotulo() -> void:
	if _botao == null:
		return
	var caption := _botao.get_node_or_null("Caption") as Label
	if caption == null:
		return
	caption.add_theme_font_size_override("font_size", FONTE_ROTULO)
	caption.add_theme_constant_override("outline_size", CONTORNO_ROTULO)
	caption.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	caption.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.10, 0.94))
	caption.clip_text = false
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func marcar_base_y(y: float) -> void:
	_base_y = y


func mostrar_hover(ligado: bool) -> void:
	_on_hover(ligado)


func _process(delta: float) -> void:
	if _botao == null or not is_instance_valid(_botao):
		return
	_fase += delta * 1.6
	var bob := sin(_fase) * 3.0
	_botao.position.y = _base_y + bob
	_pulsar_holo()
	var caption := _botao.get_node_or_null("Caption") as Label
	if caption != null and caption.get_theme_font_size("font_size") != FONTE_ROTULO:
		padronizar_rotulo()


func _on_hover(ligado: bool) -> void:
	_hover = ligado
	_aplicar_visual()
	if ligado:
		_pedir_som("hover")


func _on_foco(ligado: bool) -> void:
	_foco = ligado
	_aplicar_visual()


func _on_press(ligado: bool) -> void:
	_pressionado = ligado
	_aplicar_visual()


func _aplicar_visual() -> void:
	if _botao == null:
		return
	var escala := Vector2.ONE
	if _pressionado:
		escala = Vector2(0.94, 0.94)
	elif _hover or _foco:
		escala = Vector2(1.08, 1.08)
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = _botao.create_tween()
	_tw.tween_property(_botao, "scale", escala, 0.10).set_trans(Tween.TRANS_SINE)
	var brilho := Color(1, 1, 1, 0.82)
	if _foco:
		brilho = Color(1.18, 1.08, 0.72, 1.0)
	elif _hover or _pressionado:
		brilho = Color(1.12, 1.10, 1.02, 1.0)
	_botao.modulate = brilho
	var icone := _botao.find_child("IconeLobby", true, false) as CanvasItem
	if icone != null:
		icone.modulate = Color(1.25, 1.2, 1.05, 1.0) if (_hover or _foco) else Color.WHITE
	var plate := _botao.get_node_or_null("HoloPlate") as CanvasItem
	if plate != null and plate.material is ShaderMaterial:
		var mat := plate.material as ShaderMaterial
		mat.set_shader_parameter("border_width", 0.07 if (_hover or _foco) else 0.035)
		mat.set_shader_parameter("gold_accent", Color(1.0, 0.92, 0.45) if _foco else Color(1.0, 0.86, 0.44))
		mat.set_shader_parameter("glow_strength", 0.48 if (_hover or _foco) else 0.30)
		mat.set_shader_parameter("scanline_strength", 0.07 if (_hover or _foco) else 0.045)
	_botao.set_meta("medalha_ar_holo", true)


func _montar_halo() -> void:
	if _botao == null or _botao.get_node_or_null("MedalhaHalo") != null:
		return
	var halo := ColorRect.new()
	halo.name = "MedalhaHalo"
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.color = Color(0.45, 0.82, 1.0, 0.10)
	halo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	halo.offset_left = -34.0
	halo.offset_right = 34.0
	halo.offset_top = -4.0
	halo.offset_bottom = 60.0
	_botao.add_child(halo)
	_botao.move_child(halo, 0)
	var sombra := ColorRect.new()
	sombra.name = "MedalhaSombra"
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sombra.color = Color(0.02, 0.03, 0.06, 0.28)
	sombra.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sombra.offset_left = -26.0
	sombra.offset_right = 26.0
	sombra.offset_top = 8.0
	sombra.offset_bottom = 62.0
	_botao.add_child(sombra)
	_botao.move_child(sombra, 0)


func _pulsar_holo() -> void:
	var halo := _botao.get_node_or_null("MedalhaHalo") as ColorRect
	if halo == null:
		return
	var pulso := 0.08 + 0.05 * (0.5 + 0.5 * sin(_fase * 1.4))
	if _hover or _foco:
		pulso += 0.06
	halo.color = Color(0.45, 0.82, 1.0, pulso)


func _on_clique() -> void:
	_pedir_som("click")


func _pedir_som(tipo: String) -> void:
	som_pedido.emit(tipo)
	Tema.tocar_ui(_botao, tipo)
