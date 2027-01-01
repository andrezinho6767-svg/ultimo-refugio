extends Button
## Slot de equipamento ao redor do personagem: vazio próprio ou item com raridade e +nível.

const Style := preload("res://ui/character/character_style.gd")

signal slot_chosen(slot_id: String)

var slot_id: String = ""
var item_data: ItemData = null
var _caption: Label
var _glyph: Label
var _plus: Label
var _state: Label
var _selected: bool = false


func setup(id: String, label: String) -> void:
	slot_id = id
	name = "EquipSlot_" + id
	custom_minimum_size = Vector2(86, 88)
	toggle_mode = false
	focus_mode = Control.FOCUS_ALL
	text = ""
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_build()
	_caption.text = label
	pressed.connect(func() -> void: slot_chosen.emit(slot_id))
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	modulate = Color(1, 1, 1, Style.IDLE_ALPHA)


func show_empty() -> void:
	item_data = null
	_glyph.text = str(ItemData.TYPE_GLYPHS.get(slot_id, "◇"))
	_glyph.add_theme_color_override("font_color", Color(0.70, 0.88, 0.96, 0.80))
	_plus.text = ""
	_state.text = "Vazio"
	_state.add_theme_color_override("font_color", Color(0.62, 0.78, 0.86, 0.85))
	tooltip_text = "%s — vazio" % _caption.text
	_apply_border(Color(0.46, 0.86, 0.96, 0.70), _selected)


func show_item(item: ItemData) -> void:
	item_data = item
	_glyph.text = item.glyph()
	_glyph.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	_plus.text = "+%d" % item.forge
	_state.text = item.rarity_label()
	_state.add_theme_color_override("font_color", item.rarity_color())
	tooltip_text = item.display_name()
	_apply_border(item.rarity_color(), _selected)


func set_selected(on: bool) -> void:
	_selected = on
	if item_data != null:
		_apply_border(item_data.rarity_color(), on)
	else:
		_apply_border(Color(0.46, 0.86, 0.96, 0.70), on)
	modulate = Color(1, 1, 1, Style.HOVER_ALPHA if on else Style.IDLE_ALPHA)


func _build() -> void:
	_glyph = Label.new()
	_glyph.name = "Glyph"
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_glyph.offset_top = 6
	_glyph.offset_bottom = 48
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.add_theme_font_size_override("font_size", 22)
	add_child(_glyph)

	_plus = Label.new()
	_plus.name = "Plus"
	_plus.position = Vector2(6, 3)
	_plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus.add_theme_font_size_override("font_size", 12)
	_plus.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	add_child(_plus)

	_state = Label.new()
	_state.name = "State"
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_state.offset_top = 46
	_state.offset_bottom = 62
	_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_state.add_theme_font_size_override("font_size", 10)
	add_child(_state)

	_caption = Label.new()
	_caption.name = "Caption"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -16
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_font_size_override("font_size", 10)
	_caption.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	add_child(_caption)
	show_empty()


func _apply_border(color: Color, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	if item_data != null:
		sb.bg_color = item_data.icon_fill_color()
		sb.bg_color.a = 0.88
	else:
		sb.bg_color = Color(0.05, 0.09, 0.16, 0.55)
	sb.border_color = Color(1.0, 0.90, 0.55) if selected else color
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", sb)
	add_theme_stylebox_override("pressed", sb)
	add_theme_stylebox_override("focus", sb)
	add_theme_stylebox_override("disabled", sb)


func _on_hover(on: bool) -> void:
	modulate = Color(1, 1, 1, Style.HOVER_ALPHA if (on or _selected) else Style.IDLE_ALPHA)
