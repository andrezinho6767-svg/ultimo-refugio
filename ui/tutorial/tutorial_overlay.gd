extends Control
## Cartão de tutorial com destaque. Só interface.

signal avancou
signal pulou

const ThemeKit := preload("res://ui/theme/panel_theme.gd")

var _titulo: Label
var _corpo: Label
var _passo: Label
var _furo: ColorRect


func _ready() -> void:
	name = "TutorialOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 80
	_ajustar_tamanho()
	_build()


func _ajustar_tamanho() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var area := vp.get_visible_rect().size
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = area


func mostrar(titulo: String, corpo: String, passo: String, alvo: Control) -> void:
	_titulo.text = titulo
	_corpo.text = corpo
	_passo.text = passo
	_posicionar_furo(alvo)


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "TutorialDim"
	dim.color = Color(0.03, 0.04, 0.07, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	_furo = ColorRect.new()
	_furo.name = "TutorialDestaque"
	_furo.color = Color(1.0, 0.86, 0.38, 0.18)
	_furo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_furo)

	var card := PanelContainer.new()
	card.name = "TutorialCard"
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -210
	card.offset_bottom = -36
	ThemeKit.style_panel(card)
	add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	_passo = Label.new()
	_passo.name = "TutorialPasso"
	ThemeKit.style_label(_passo, false)
	box.add_child(_passo)

	_titulo = Label.new()
	_titulo.name = "TutorialTitulo"
	ThemeKit.style_label(_titulo, true)
	box.add_child(_titulo)

	_corpo = Label.new()
	_corpo.name = "TutorialCorpo"
	_corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_corpo, false)
	box.add_child(_corpo)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)

	var pular := Button.new()
	pular.name = "TutorialPular"
	pular.text = "Pular"
	ThemeKit.style_button(pular, false)
	pular.pressed.connect(func() -> void: pulou.emit())
	row.add_child(pular)

	var seguir := Button.new()
	seguir.name = "TutorialSeguir"
	seguir.text = "Seguir"
	ThemeKit.style_button(seguir, true)
	seguir.pressed.connect(func() -> void: avancou.emit())
	row.add_child(seguir)


func _posicionar_furo(alvo: Control) -> void:
	if alvo == null or not is_instance_valid(alvo):
		_furo.visible = false
		return
	_furo.visible = true
	var rect := alvo.get_global_rect()
	_furo.global_position = rect.position - Vector2(6, 6)
	_furo.size = rect.size + Vector2(12, 12)
