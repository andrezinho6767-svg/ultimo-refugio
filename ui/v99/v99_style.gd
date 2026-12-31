class_name V99Style
extends RefCounted
## Estilo local dos painéis v99. Constantes centralizadas para trocar pelo tema depois.
## Fundo AR translúcido (~30%), bordas douradas sutis, fonte mínima 16 e títulos 20.

const PANEL_ALPHA := 0.30
const INNER_ALPHA := 0.38
const FONT_MIN := 16
const FONT_TITLE := 20
const ICON_SLOT := 48
const ICON_DETAIL := 64

const GOLD := Color(0.92, 0.78, 0.42, 0.72)
const GOLD_STRONG := Color(1.0, 0.88, 0.48, 0.96)
const CYAN := Color(0.46, 0.90, 0.98, 0.70)
const TEXT := Color(0.95, 0.96, 0.98, 1.0)
const MUTED := Color(0.74, 0.80, 0.88, 1.0)
const TITLE := Color(1.0, 0.92, 0.62, 1.0)
const OK := Color(0.48, 0.94, 0.58, 1.0)
const BAD := Color(1.0, 0.52, 0.46, 1.0)
const ACTIVE := Color(0.42, 0.96, 0.72, 1.0)
const DIM := Color(0.02, 0.03, 0.06, 0.45)

const QUALITY_COLORS := {
	"Bronze": Color(0.80, 0.52, 0.28, 1.0),
	"Supremo": Color(1.0, 0.86, 0.38, 1.0),
	"—": Color(0.70, 0.74, 0.80, 1.0),
}


static func panel_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.16, PANEL_ALPHA)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.72, 0.58, 0.22, 0.18)
	sb.shadow_size = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func inner_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.18, INNER_ALPHA)
	sb.border_color = Color(0.92, 0.78, 0.42, 0.42)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func button_box(hover: bool = false, selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if selected:
		sb.bg_color = Color(0.18, 0.14, 0.08, 0.78)
		sb.border_color = GOLD_STRONG
		sb.set_border_width_all(2)
	elif hover:
		sb.bg_color = Color(0.12, 0.14, 0.20, 0.70)
		sb.border_color = GOLD
		sb.set_border_width_all(2)
	else:
		sb.bg_color = Color(0.07, 0.08, 0.12, 0.72)
		sb.border_color = Color(0.55, 0.48, 0.30, 0.70)
		sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func apply_button(btn: Button, selected: bool = false) -> void:
	btn.add_theme_stylebox_override("normal", button_box(false, selected))
	btn.add_theme_stylebox_override("hover", button_box(true, selected))
	btn.add_theme_stylebox_override("pressed", button_box(true, true))
	btn.add_theme_stylebox_override("disabled", button_box(false, false))
	btn.add_theme_stylebox_override("focus", button_box(true, selected))
	btn.add_theme_color_override("font_color", TITLE if selected else TEXT)
	btn.add_theme_color_override("font_hover_color", TITLE)
	btn.add_theme_color_override("font_pressed_color", TITLE)
	btn.add_theme_color_override("font_disabled_color", MUTED)
	btn.add_theme_font_size_override("font_size", FONT_MIN)
	btn.custom_minimum_size.y = 40


static func apply_label(lbl: Label, size: int = FONT_MIN, color: Color = TEXT) -> void:
	lbl.add_theme_font_size_override("font_size", maxi(size, FONT_MIN) if size < FONT_TITLE else size)
	if size >= FONT_TITLE:
		lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)


static func apply_rich(rtl: RichTextLabel) -> void:
	rtl.add_theme_font_size_override("normal_font_size", FONT_MIN)
	rtl.add_theme_font_size_override("bold_font_size", FONT_MIN)
	rtl.add_theme_color_override("default_color", TEXT)
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false


static func quality_color(nome: String) -> Color:
	return QUALITY_COLORS.get(nome, TEXT) as Color
