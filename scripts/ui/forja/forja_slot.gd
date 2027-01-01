class_name ForjaSlot
extends Button
## Slot visual da Forja: item alvo, insumo ou soquete. Sem regra de sistema.

signal slot_pressed(slot: ForjaSlot)

@export var slot_id: String = ""
@export var slot_role: String = "input"

var payload: Dictionary = {}
var _icon: TextureRect
var _glyph: Label
var _caption: Label
var _plus: Label
var _qty: Label
var _built: bool = false
var _filled: bool = false
var _selected: bool = false


func _ready() -> void:
	_ensure_visuals()
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)


func setup_empty(caption: String = "Vazio") -> void:
	_ensure_visuals()
	payload = {}
	_filled = false
	_icon.texture = null
	_icon.visible = false
	_glyph.text = "+"
	_glyph.visible = true
	_caption.text = caption
	_plus.text = ""
	_qty.text = ""
	tooltip_text = caption
	_paint()


func setup_filled(data: Dictionary) -> void:
	_ensure_visuals()
	payload = data.duplicate(true)
	_filled = true
	var icon_id := str(data.get("icon", data.get("id", "")))
	var tex: Texture2D = data.get("texture", null) as Texture2D
	if tex == null and icon_id != "":
		tex = ForjaIcons.texture(icon_id)
	_icon.texture = tex
	_icon.visible = tex != null
	_glyph.visible = tex == null
	_glyph.text = str(data.get("glyph", str(data.get("nome", "?")).substr(0, 2)))
	_caption.text = str(data.get("nome", data.get("caption", "")))
	var plus := int(data.get("forge", data.get("plus", 0)))
	_plus.text = ("+%d" % plus) if plus > 0 else ""
	var qty := int(data.get("qty", data.get("quantidade", 0)))
	_qty.text = ("x%d" % qty) if qty > 0 else ""
	tooltip_text = str(data.get("tooltip", _caption.text))
	_paint()


func set_selected(selected: bool) -> void:
	_selected = selected
	_paint()


func is_filled() -> bool:
	return _filled


func _ensure_visuals() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(88, 100)
	clip_contents = true
	text = ""
	focus_mode = Control.FOCUS_ALL
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 14
	_icon.offset_top = 10
	_icon.offset_right = -14
	_icon.offset_bottom = -28
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_icon)
	_glyph = Label.new()
	_glyph.name = "Glyph"
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glyph.offset_bottom = -22
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.add_theme_font_size_override("font_size", 22)
	_glyph.add_theme_color_override("font_color", ForjaTheme.TEXT)
	add_child(_glyph)
	_caption = Label.new()
	_caption.name = "Caption"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -22
	_caption.offset_bottom = -4
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.clip_text = true
	_caption.add_theme_font_size_override("font_size", 12)
	_caption.add_theme_color_override("font_color", ForjaTheme.TEXT_DIM)
	add_child(_caption)
	_plus = Label.new()
	_plus.name = "Plus"
	_plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plus.position = Vector2(6, 4)
	_plus.add_theme_font_size_override("font_size", 14)
	_plus.add_theme_color_override("font_color", ForjaTheme.GOLD_BRIGHT)
	add_child(_plus)
	_qty = Label.new()
	_qty.name = "Qty"
	_qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qty.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_qty.offset_left = -40
	_qty.offset_top = 4
	_qty.offset_right = -6
	_qty.offset_bottom = 20
	_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_qty.add_theme_font_size_override("font_size", 13)
	_qty.add_theme_color_override("font_color", ForjaTheme.TEXT)
	add_child(_qty)
	setup_empty()


func _paint() -> void:
	if not _built:
		return
	var box := ForjaTheme.slot_box(_selected, _filled)
	add_theme_stylebox_override("normal", box)
	add_theme_stylebox_override("hover", ForjaTheme.slot_box(true, _filled))
	add_theme_stylebox_override("pressed", ForjaTheme.slot_box(true, _filled))
	add_theme_stylebox_override("focus", ForjaTheme.slot_box(true, _filled))
	add_theme_stylebox_override("disabled", box)


func _on_pressed() -> void:
	slot_pressed.emit(self)
