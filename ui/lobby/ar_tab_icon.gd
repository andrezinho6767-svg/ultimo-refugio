extends Button
## Ícone AR do lobby: placa holográfica translúcida, glifo e rótulo.

const HOLO_SHADER := "res://shaders/ar_holo_panel.gdshader"
const IDLE_ALPHA := 0.80
const HOVER_ALPHA := 1.0

var tab_id: String = ""
var _plate: ColorRect
var _glyph: Label
var _caption: Label
var _accent: Color = Color(0.46, 0.94, 1.0)
var _gold: Color = Color(1.0, 0.86, 0.44)
var _active: bool = false


func setup(id: String, label: String, glyph: String, accent: Color, gold: Color, tip: String) -> void:
	tab_id = id
	name = "Tab_" + id
	_accent = accent
	_gold = gold
	tooltip_text = tip
	custom_minimum_size = Vector2(86, 74)
	pivot_offset = Vector2(43, 29)
	clip_contents = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	flat = true
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty)
	add_theme_stylebox_override("hover", empty)
	add_theme_stylebox_override("pressed", empty)
	add_theme_stylebox_override("focus", empty)
	add_theme_stylebox_override("disabled", empty)

	_plate = ColorRect.new()
	_plate.name = "HoloPlate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_plate.offset_left = -28.0
	_plate.offset_right = 28.0
	_plate.offset_bottom = 56.0
	_plate.color = Color(1, 1, 1, 1)
	var mat := _make_holo(Color(0.04, 0.09, 0.18, 0.30), accent, gold)
	if mat != null:
		_plate.material = mat
	else:
		_plate.color = Color(0.05, 0.09, 0.18, 0.55)
	add_child(_plate)

	_glyph = Label.new()
	_glyph.name = "Glyph"
	_glyph.text = glyph
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_glyph.offset_left = -28.0
	_glyph.offset_right = 28.0
	_glyph.offset_bottom = 56.0
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.add_theme_font_size_override("font_size", 22)
	_glyph.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	_glyph.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16, 0.9))
	_glyph.add_theme_constant_override("outline_size", 4)
	add_child(_glyph)

	_caption = Label.new()
	_caption.name = "Caption"
	_caption.text = label
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -18.0
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_font_size_override("font_size", 9 if label.length() > 10 else 10)
	_caption.clip_text = false
	_caption.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	_caption.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.10, 0.94))
	_caption.add_theme_constant_override("outline_size", 3)
	add_child(_caption)

	modulate = Color(1, 1, 1, IDLE_ALPHA)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(_on_hover.bind(true))
	focus_exited.connect(_on_hover.bind(false))


func set_active(active: bool) -> void:
	_active = active
	_refresh_alpha(is_hovered() or has_focus())


func _on_hover(on: bool) -> void:
	_refresh_alpha(on)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.08, 1.08) if on else Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)


func _refresh_alpha(hot: bool) -> void:
	var a := HOVER_ALPHA if (hot or _active) else IDLE_ALPHA
	modulate = Color(1.08, 1.06, 1.02, a) if _active else Color(1, 1, 1, a)


func _make_holo(tint: Color, edge: Color, gold: Color) -> ShaderMaterial:
	if not ResourceLoader.exists(HOLO_SHADER):
		return null
	var sm := ShaderMaterial.new()
	sm.shader = load(HOLO_SHADER) as Shader
	sm.set_shader_parameter("tint_color", tint)
	sm.set_shader_parameter("edge_color", edge)
	sm.set_shader_parameter("gold_accent", gold)
	sm.set_shader_parameter("corner_radius", 0.18)
	sm.set_shader_parameter("border_width", 0.03)
	return sm
