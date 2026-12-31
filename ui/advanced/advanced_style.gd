extends RefCounted
## Paleta e StyleBoxes das telas novas de Mochila/Forja.

const BG := Color(0.05, 0.06, 0.09, 1.0)
const PANEL_BG := Color(0.09, 0.10, 0.14, 0.96)
const PANEL_BORDER := Color(0.78, 0.63, 0.30, 0.92)
const TITLE := Color(1.0, 0.90, 0.60, 1.0)
const GOLD := Color(0.95, 0.85, 0.55, 1.0)
const TEXT := Color(0.92, 0.90, 0.84, 1.0)
const MUTED := Color(0.70, 0.72, 0.78, 1.0)
const OK := Color(0.55, 0.95, 0.60, 1.0)
const BAD := Color(1.0, 0.55, 0.45, 1.0)
const SLOT_BG := Color(0.07, 0.07, 0.10, 0.96)


static func panel_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = PANEL_BORDER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func inner_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.10, 0.94)
	sb.border_color = Color(0.42, 0.38, 0.28, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func button_box(hover: bool = false, active: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.14, 0.10, 0.96) if active else Color(0.12, 0.12, 0.16, 0.96)
	sb.border_color = Color(1.0, 0.88, 0.48, 0.95) if active or hover else Color(0.55, 0.48, 0.32, 0.90)
	sb.set_border_width_all(2 if active else 1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func apply_button(btn: Button, active: bool = false) -> void:
	btn.add_theme_stylebox_override("normal", button_box(false, active))
	btn.add_theme_stylebox_override("hover", button_box(true, active))
	btn.add_theme_stylebox_override("pressed", button_box(true, true))
	btn.add_theme_stylebox_override("disabled", button_box(false, false))
	btn.add_theme_stylebox_override("focus", button_box(true, active))
	btn.add_theme_color_override("font_color", TITLE if active else TEXT)
	btn.add_theme_color_override("font_hover_color", TITLE)
	btn.add_theme_color_override("font_pressed_color", TITLE)
	btn.add_theme_color_override("font_disabled_color", MUTED)


static func apply_label(lbl: Label, size: int, color: Color) -> void:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
