extends Button
## Slot AR de um consumível: ícone real ≥48px ou placeholder 64x64, quantidade e borda.

const Style := preload("res://ui/consumables/consumable_style.gd")
const Icons := preload("res://ui/consumables/consumable_icons.gd")

const SLOT_ICON := 48
const MIN_REAL_ICON := 48

signal chosen(slot: Button)

var entry: Dictionary = {}
var icon_source: String = "placeholder"
var icon_path: String = ""

var _icon: TextureRect
var _glyph: Label
var _qty: Label
var _built: bool = false
var _selected: bool = false


func _ready() -> void:
	_ensure()
	pressed.connect(func() -> void: chosen.emit(self))
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(_on_hover.bind(true))
	focus_exited.connect(_on_hover.bind(false))


func setup(p_entry: Dictionary, selected: bool = false) -> void:
	_ensure()
	entry = p_entry
	_selected = selected
	var resolved: Dictionary = Icons.resolve(p_entry)
	icon_source = str(resolved.get("source", "placeholder"))
	icon_path = str(resolved.get("path", ""))
	var tex: Variant = resolved.get("texture", null)
	if tex is Texture2D:
		_icon.texture = tex as Texture2D
		_icon.visible = true
	else:
		_icon.texture = Icons.placeholder_texture(p_entry)
		_icon.visible = true
		icon_source = "placeholder"
	_glyph.visible = false
	_glyph.text = str(resolved.get("glyph", "✚"))
	_glyph.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	var q := int(p_entry.get("quantidade", 1))
	_qty.text = "x%d" % q
	tooltip_text = "%s  ·  %s" % [str(p_entry.get("nome", "")), Style.rarity_label(p_entry.get("raridade", "comum"))]
	_apply_border()
	_apply_icon_size()
	modulate = Color(1, 1, 1, Style.HOVER_ALPHA if selected else Style.IDLE_ALPHA)


func set_selected(on: bool) -> void:
	_selected = on
	_apply_border()
	modulate = Color(1, 1, 1, Style.HOVER_ALPHA if on else Style.IDLE_ALPHA)


func icon_display_size() -> Vector2:
	_ensure()
	return _icon.custom_minimum_size


func _ensure() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(96, 112)
	clip_contents = false
	text = ""
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.custom_minimum_size = Vector2(SLOT_ICON, SLOT_ICON)
	_icon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_icon.offset_left = -SLOT_ICON / 2.0
	_icon.offset_right = SLOT_ICON / 2.0
	_icon.offset_top = 8
	_icon.offset_bottom = 8 + SLOT_ICON
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_icon)
	_glyph = Label.new()
	_glyph.name = "Glyph"
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_glyph.offset_left = -SLOT_ICON / 2.0
	_glyph.offset_right = SLOT_ICON / 2.0
	_glyph.offset_top = 8
	_glyph.offset_bottom = 8 + SLOT_ICON
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.add_theme_font_size_override("font_size", 22)
	add_child(_glyph)
	_qty = Label.new()
	_qty.name = "Qty"
	_qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qty.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_qty.offset_left = 6
	_qty.offset_top = -24
	_qty.offset_right = -8
	_qty.offset_bottom = -4
	_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_qty.add_theme_font_size_override("font_size", 16)
	_qty.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	add_child(_qty)
	_apply_border()


func _apply_icon_size() -> void:
	var side := 64.0 if icon_source == "placeholder" else float(SLOT_ICON)
	_icon.custom_minimum_size = Vector2(side, side)
	_icon.offset_left = -side / 2.0
	_icon.offset_right = side / 2.0
	_icon.offset_bottom = 8 + side


func _apply_border() -> void:
	var rar := Style.rarity_color(entry.get("raridade", "comum"))
	var ThemeKit := preload("res://ui/theme/panel_theme.gd")
	var sb: StyleBoxFlat = ThemeKit.slot_box(Style.GOLD if _selected else rar, _selected)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", sb)
	add_theme_stylebox_override("pressed", sb)
	add_theme_stylebox_override("focus", sb)
	add_theme_stylebox_override("disabled", sb)


func _on_hover(on: bool) -> void:
	if _selected:
		modulate = Color(1, 1, 1, Style.HOVER_ALPHA)
		return
	modulate = Color(1, 1, 1, Style.HOVER_ALPHA if on else Style.IDLE_ALPHA)
