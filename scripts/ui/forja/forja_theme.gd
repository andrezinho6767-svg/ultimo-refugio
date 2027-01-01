class_name ForjaTheme
extends RefCounted
## Tema visual isolado do Painel Forja.
## Fundo com alpha 0.70 (~30% de transparência). Unificar depois com o tema
## compartilhado dos outros painéis, se a diretriz visual pedir o mesmo valor.

const THEME_PATH := "res://themes/forja_panel_theme.tres"
const PANEL_ALPHA := 0.70
const SLOT_ALPHA := 0.55
const DIM_ALPHA := 0.22

const GOLD := Color(0.86, 0.72, 0.36, 0.94)
const GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 1.0)
const TEXT := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_DIM := Color(0.78, 0.74, 0.66, 0.86)
const OK := Color(0.55, 0.92, 0.62, 1.0)
const WARN := Color(1.0, 0.62, 0.42, 1.0)
const PANEL_BG := Color(0.07, 0.08, 0.12, PANEL_ALPHA)
const INNER_BG := Color(0.06, 0.07, 0.11, 0.58)
const DIM := Color(0.03, 0.04, 0.07, DIM_ALPHA)
const TAB_IDLE := Color(0.10, 0.10, 0.13, 0.72)
const TAB_ACTIVE := Color(0.28, 0.22, 0.10, 0.92)

static var _theme: Theme


static func shared_theme() -> Theme:
	if _theme != null:
		return _theme
	if ResourceLoader.exists(THEME_PATH):
		var loaded: Variant = load(THEME_PATH)
		if loaded is Theme:
			_theme = loaded as Theme
			return _theme
	_theme = Theme.new()
	_theme.set_stylebox("panel", "Panel", panel_box())
	_theme.set_stylebox("panel", "PanelContainer", panel_box())
	return _theme


static func panel_box(alpha: float = PANEL_ALPHA) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, alpha)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = 6
	return sb


static func inner_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = INNER_BG
	sb.border_color = Color(0.52, 0.44, 0.26, 0.70)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func chip_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.11, 0.62)
	sb.border_color = Color(0.62, 0.52, 0.28, 0.78)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func slot_box(selected: bool = false, filled: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, SLOT_ALPHA)
	if selected:
		sb.border_color = GOLD_BRIGHT
		sb.set_border_width_all(3)
	elif filled:
		sb.border_color = GOLD
		sb.set_border_width_all(2)
	else:
		sb.border_color = Color(0.38, 0.36, 0.34, 0.80)
		sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func tab_box(active: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = TAB_ACTIVE if active else TAB_IDLE
	sb.border_color = GOLD_BRIGHT if active else Color(0.42, 0.36, 0.22, 0.70)
	sb.set_border_width_all(2 if active else 1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func action_box(primary: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if primary:
		sb.bg_color = Color(0.34, 0.24, 0.08, 0.92)
		sb.border_color = GOLD_BRIGHT
		sb.set_border_width_all(2)
	else:
		sb.bg_color = Color(0.12, 0.11, 0.10, 0.82)
		sb.border_color = Color(0.42, 0.36, 0.22, 0.78)
		sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func style_panel(node: Control) -> void:
	if node == null:
		return
	node.add_theme_stylebox_override("panel", panel_box())


static func style_inner(node: Control) -> void:
	if node == null:
		return
	node.add_theme_stylebox_override("panel", inner_box())


static func style_label(label: Label, title: bool = false, dim: bool = false) -> void:
	if label == null:
		return
	label.add_theme_color_override("font_color", GOLD_BRIGHT if title else (TEXT_DIM if dim else TEXT))
	label.add_theme_font_size_override("font_size", 26 if title else 15)


static func style_tab(btn: Button, active: bool) -> void:
	if btn == null:
		return
	var box := tab_box(active)
	btn.add_theme_stylebox_override("normal", box)
	btn.add_theme_stylebox_override("hover", tab_box(true))
	btn.add_theme_stylebox_override("pressed", tab_box(true))
	btn.add_theme_stylebox_override("focus", tab_box(true))
	btn.add_theme_color_override("font_color", GOLD_BRIGHT if active else TEXT)
	btn.add_theme_font_size_override("font_size", 15)


static func style_action(btn: Button, primary: bool = false) -> void:
	if btn == null:
		return
	var box := action_box(primary)
	btn.add_theme_stylebox_override("normal", box)
	btn.add_theme_stylebox_override("hover", action_box(true))
	btn.add_theme_stylebox_override("pressed", action_box(true))
	btn.add_theme_stylebox_override("focus", action_box(true))
	btn.add_theme_color_override("font_color", GOLD_BRIGHT if primary else TEXT)
	btn.add_theme_font_size_override("font_size", 16)
