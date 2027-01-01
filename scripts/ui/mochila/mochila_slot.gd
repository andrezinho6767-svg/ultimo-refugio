class_name MochilaSlot
extends Button
## Slot reutilizável da grade da Mochila: vazio, ocupado e selecionado.

signal slot_pressed(slot: MochilaSlot)
signal slot_hovered(slot: MochilaSlot)
signal slot_unhovered(slot: MochilaSlot)

const ThemeKit := preload("res://scripts/ui/mochila/mochila_theme.gd")
const Model := preload("res://scripts/ui/mochila/mochila_item_model.gd")

var item_id: String = ""
var item: Dictionary = {}
var occupied: bool = false
var selected: bool = false

var _fill: ColorRect
var _icon: TextureRect
var _glyph: Label
var _qty: Label
var _plus: Label
var _equipped: Label
var _built: bool = false


func _ready() -> void:
	_ensure_visuals()
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)


func setup_empty() -> void:
	_ensure_visuals()
	item_id = ""
	item = {}
	occupied = false
	selected = false
	disabled = false
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_fill.color = Color(0.10, 0.11, 0.15, 0.55)
	_fill.visible = true
	_icon.texture = null
	_icon.visible = false
	_glyph.visible = true
	_glyph.text = ""
	_plus.text = ""
	_qty.text = ""
	_equipped.text = ""
	tooltip_text = "Slot vazio"
	_apply_border(Color(0.28, 0.28, 0.32, 0.80), false, false)


func setup_item(raw: Dictionary, is_selected: bool = false) -> void:
	_ensure_visuals()
	item = Model.normalize(raw)
	item_id = str(item.get("uid", ""))
	occupied = item_id != ""
	selected = is_selected
	if not occupied:
		setup_empty()
		return
	disabled = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fill.color = Model.fill_color(item)
	_fill.color.a = 0.88
	var tex := Model.texture_for(item)
	if tex != null:
		_icon.texture = tex
		_icon.visible = true
		_glyph.visible = false
		_glyph.text = ""
		_fill.visible = false
	else:
		_icon.texture = null
		_icon.visible = false
		_glyph.visible = true
		_glyph.text = Model.glyph(item)
		_fill.visible = true
	var forge := int(item.get("forge", 0))
	_plus.text = ("+%d" % forge) if Model.is_equipment(item) and forge > 0 else ""
	var qtd := int(item.get("quantidade", 1))
	_qty.text = ("x%d" % qtd) if qtd > 1 else ""
	_equipped.text = "E" if bool(item.get("equipado", false)) else ""
	tooltip_text = _tooltip_item(item)
	_apply_border(Model.rarity_color(item), selected, true)


func set_selected(on: bool) -> void:
	selected = on
	if not occupied:
		_apply_border(Color(0.28, 0.28, 0.32, 0.80), false, false)
		return
	_apply_border(Model.rarity_color(item), selected, true)


func _ensure_visuals() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = ThemeKit.SLOT_SIZE
	toggle_mode = false
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	text = ""
	_fill = ColorRect.new()
	_fill.name = "Fill"
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fill.offset_left = 6
	_fill.offset_top = 6
	_fill.offset_right = -6
	_fill.offset_bottom = -6
	add_child(_fill)
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 8
	_icon.offset_top = 8
	_icon.offset_right = -8
	_icon.offset_bottom = -8
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.visible = false
	add_child(_icon)
	_glyph = Label.new()
	_glyph.name = "Glyph"
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.add_theme_font_size_override("font_size", 22)
	_glyph.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	add_child(_glyph)
	_plus = Label.new()
	_plus.name = "Plus"
	_plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus.position = Vector2(6, 3)
	_plus.add_theme_font_size_override("font_size", 14)
	_plus.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	add_child(_plus)
	_equipped = Label.new()
	_equipped.name = "Equipped"
	_equipped.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_equipped.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_equipped.offset_left = -18
	_equipped.offset_top = 3
	_equipped.offset_right = -4
	_equipped.offset_bottom = 18
	_equipped.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_equipped.add_theme_font_size_override("font_size", 12)
	_equipped.add_theme_color_override("font_color", ThemeKit.OK)
	add_child(_equipped)
	_qty = Label.new()
	_qty.name = "Qty"
	_qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qty.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_qty.offset_left = -40
	_qty.offset_top = -20
	_qty.offset_right = -5
	_qty.offset_bottom = -3
	_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_qty.add_theme_font_size_override("font_size", 14)
	_qty.add_theme_color_override("font_color", Color(0.95, 0.95, 0.90))
	add_child(_qty)
	setup_empty()


func _apply_border(color: Color, is_selected: bool, is_occupied: bool) -> void:
	var sb := ThemeKit.slot_box(color, is_selected, is_occupied)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", sb)
	add_theme_stylebox_override("pressed", sb)
	add_theme_stylebox_override("disabled", sb)
	add_theme_stylebox_override("focus", sb)


func _tooltip_item(item: Dictionary) -> String:
	var linhas: PackedStringArray = [Model.display_name(item), Model.rarity_label(item)]
	for linha in Model.format_stats(item):
		linhas.append(linha)
	return "\n".join(linhas)


func _on_pressed() -> void:
	slot_pressed.emit(self)


func _on_mouse_entered() -> void:
	slot_hovered.emit(self)


func _on_mouse_exited() -> void:
	slot_unhovered.emit(self)
