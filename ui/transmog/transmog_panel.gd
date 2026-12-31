extends Control
## Painel de Transmogrificação: cartões de classe, paleta, moldura e tint do herói.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Palette := preload("res://ui/theme/class_palette.gd")

var _overlay_host: Node = null
var _standalone: bool = true
var _selected: String = "warrior"
var _cards: HBoxContainer
var _title: Label
var _desc: Label
var _swatches: HBoxContainer
var _portrait: TextureRect
var _portrait_btn: Button
var _status: Label
var _apply: Button


func _ready() -> void:
	name = "TransmogPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = ThemeKit.shared_theme()
	ThemeBoot.ensure(get_tree())
	var bridge := get_node_or_null("/root/VisualThemeBoot/TransmogBridge")
	if bridge != null and str(bridge.get("classe")) != "":
		_selected = str(bridge.get("classe"))
	else:
		_selected = Palette.current_class(self)
	_build()
	refresh()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func select_class(class_id: String) -> void:
	_selected = class_id
	refresh()


func apply_selected() -> void:
	var bridge := get_node_or_null("/root/VisualThemeBoot/TransmogBridge")
	if bridge != null and bridge.has_method("aplicar"):
		bridge.call("aplicar", _selected)
	else:
		Palette.preview_class = _selected
	_status.text = "Estilo %s aplicado e mantido nesta sessão." % str(Palette.style_of(_selected).get("nome", _selected))
	refresh()


func refresh() -> void:
	var style := Palette.style_of(_selected)
	if _title != null:
		_title.text = str(style.get("titulo", ""))
		_title.add_theme_color_override("font_color", style.get("acento", ThemeKit.GOLD_BRIGHT))
	if _desc != null:
		_desc.text = str(style.get("descricao", ""))
	if _portrait != null:
		_portrait.texture = Palette.icon_of(_selected)
		_portrait.modulate = style.get("tint", Color.WHITE)
	if _portrait_btn != null:
		_portrait_btn.icon = Palette.portrait_of(_selected)
		_portrait_btn.text = ""
		ThemeKit.style_button(_portrait_btn, true)
	_fill_cards()
	_fill_swatches(style)
	if _apply != null:
		_apply.text = "Aplicar estilo %s" % str(style.get("nome", _selected))
		ThemeKit.style_button(_apply, true)


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.04, 0.05, 0.08, 0.16)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "TransmogShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 28
	shell.offset_top = 18
	shell.offset_right = -28
	shell.offset_bottom = -18
	ThemeKit.style_panel(shell)
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	var title := Label.new()
	title.name = "Title"
	title.text = "Transmogrificação"
	ThemeKit.style_label(title, true)
	titles.add_child(title)
	var sub := Label.new()
	sub.text = "Estilo visual por classe. O Altar 3D permanece visível."
	ThemeKit.style_label(sub, false)
	titles.add_child(sub)
	var back := Button.new()
	back.text = "Voltar"
	back.pressed.connect(_go_back)
	ThemeKit.style_button(back, false)
	head.add_child(back)

	_cards = HBoxContainer.new()
	_cards.name = "ClassCards"
	_cards.add_theme_constant_override("separation", 8)
	root.add_child(_cards)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	_portrait = TextureRect.new()
	_portrait.name = "ClassPortrait"
	_portrait.custom_minimum_size = Vector2(180, 180)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.add_child(_portrait)
	_portrait_btn = Button.new()
	_portrait_btn.name = "ClassPortraitBtn"
	_portrait_btn.custom_minimum_size = Vector2(180, 180)
	_portrait_btn.expand_icon = true
	_portrait_btn.disabled = true
	body.add_child(_portrait_btn)
	_portrait.visible = false

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(side)
	_title = Label.new()
	_title.name = "StyleTitle"
	ThemeKit.style_label(_title, true)
	side.add_child(_title)
	_desc = Label.new()
	_desc.name = "StyleDesc"
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_desc, false)
	side.add_child(_desc)
	var pal := Label.new()
	pal.text = "Paleta da classe"
	ThemeKit.style_label(pal, false)
	side.add_child(pal)
	_swatches = HBoxContainer.new()
	_swatches.name = "PaletteSwatches"
	_swatches.add_theme_constant_override("separation", 8)
	side.add_child(_swatches)
	_apply = Button.new()
	_apply.name = "ApplyTransmog"
	_apply.pressed.connect(apply_selected)
	side.add_child(_apply)
	_status = Label.new()
	_status.name = "TransmogStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	_status.text = "Escolha uma classe para ver armadura, capa, arma e moldura."
	side.add_child(_status)


func _fill_cards() -> void:
	for child in _cards.get_children():
		child.queue_free()
	for class_id in Palette.ids():
		var style := Palette.style_of(class_id)
		var card := Button.new()
		card.name = "ClassCard_%s" % class_id
		card.custom_minimum_size = Vector2(140, 92)
		card.text = str(style.get("nome", class_id))
		card.icon = Palette.portrait_of(class_id)
		card.expand_icon = true
		card.pressed.connect(select_class.bind(class_id))
		ThemeKit.style_button(card, class_id == _selected)
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(style.get("primaria", Color.BLACK), 0.30)
		frame.border_color = style.get("moldura", ThemeKit.GOLD)
		frame.set_border_width_all(3 if class_id == _selected else 2)
		frame.set_corner_radius_all(8)
		card.add_theme_stylebox_override("normal", frame)
		_cards.add_child(card)


func _fill_swatches(style: Dictionary) -> void:
	for child in _swatches.get_children():
		child.queue_free()
	for key in ["primaria", "secundaria", "acento", "moldura"]:
		var chip := ColorRect.new()
		chip.name = "Swatch_%s" % key
		chip.custom_minimum_size = Vector2(36, 36)
		chip.color = style.get(key, Color.WHITE)
		chip.tooltip_text = key
		_swatches.add_child(chip)


func _go_back() -> void:
	closed.emit()
	if _standalone:
		get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		return
	queue_free()
