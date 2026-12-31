class_name ItemSlotButton
extends Button
## Slot visual da Mochila/Forja: placeholder colorido + borda de raridade.

const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")

signal hovered(slot)
signal unhovered(slot)

var inv_index: int = -1
var entry_kind: String = "inv"
var mat_id: String = ""
var gem_id: String = ""
var item_data = null

var _fill: ColorRect
var _glyph: Label
var _qty: Label
var _plus: Label
var _built: bool = false


func _ready() -> void:
	_ensure_visuals()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_mouse_entered)


func _ensure_visuals() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(72, 72)
	toggle_mode = false
	clip_contents = true
	text = ""
	_fill = ColorRect.new()
	_fill.name = "Fill"
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fill.offset_left = 6
	_fill.offset_top = 6
	_fill.offset_right = -6
	_fill.offset_bottom = -6
	_fill.color = Color(0.12, 0.12, 0.16)
	add_child(_fill)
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
	_plus.position = Vector2(6, 4)
	_plus.add_theme_font_size_override("font_size", 12)
	_plus.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	add_child(_plus)
	_qty = Label.new()
	_qty.name = "Qty"
	_qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qty.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_qty.offset_left = -36
	_qty.offset_top = -20
	_qty.offset_right = -6
	_qty.offset_bottom = -4
	_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_qty.add_theme_font_size_override("font_size", 12)
	_qty.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9))
	add_child(_qty)
	_apply_border(Color(0.35, 0.34, 0.38), false)


func setup_empty() -> void:
	_ensure_visuals()
	inv_index = -1
	entry_kind = "empty"
	mat_id = ""
	gem_id = ""
	item_data = null
	disabled = true
	_fill.color = Color(0.08, 0.08, 0.11)
	_glyph.text = ""
	_plus.text = ""
	_qty.text = ""
	tooltip_text = ""
	_apply_border(Color(0.22, 0.22, 0.26), false)


func setup_item(item, index: int, kind: String = "inv", selected: bool = false) -> void:
	_ensure_visuals()
	item_data = item
	inv_index = index
	entry_kind = kind
	mat_id = item.mat_id if item != null else ""
	gem_id = item.gem_id if item != null else ""
	disabled = item == null
	if item == null:
		setup_empty()
		return
	_fill.color = item.icon_fill_color()
	_glyph.text = item.glyph()
	_plus.text = ("+%d" % item.forge) if item.is_equipment() and item.forge > 0 else ""
	_qty.text = ("x%d" % item.quantidade) if item.quantidade > 1 else ""
	tooltip_text = item.display_name()
	_apply_border(item.rarity_color(), selected)


func set_selected(selected: bool) -> void:
	if item_data == null:
		_apply_border(Color(0.22, 0.22, 0.26), false)
		return
	_apply_border(item_data.rarity_color(), selected)


func _apply_border(color: Color, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.10, 0.96)
	sb.border_color = Color(1.0, 0.9, 0.55) if selected else color
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(6)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", sb)
	add_theme_stylebox_override("pressed", sb)
	add_theme_stylebox_override("disabled", sb)
	add_theme_stylebox_override("focus", sb)


func _on_mouse_entered() -> void:
	hovered.emit(self)


func _on_mouse_exited() -> void:
	unhovered.emit(self)
