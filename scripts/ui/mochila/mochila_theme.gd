class_name MochilaTheme
extends RefCounted
## Tema próprio do painel Mochila.
## Fundo com ~30% de transparência (alpha 0.70).
## UNIFICAR DEPOIS com o tema compartilhado dos outros painéis
## (`ui/theme/panel_theme.gd` / `themes/main_theme.tres`), quando a frente
## de painéis funcionais fechar o valor comum de transparência.
## Este recurso não altera o tema global nem `themes/main_theme.tres`.

const PANEL_ALPHA := 0.70
const SLOT_ALPHA := 0.70
const DIM_ALPHA := 0.28
const GOLD := Color(0.86, 0.72, 0.36, 0.95)
const GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 1.0)
const TEXT := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_DIM := Color(0.78, 0.74, 0.66, 0.88)
const TEXT_MUTED := Color(0.70, 0.68, 0.62, 0.80)
const PANEL_BG := Color(0.07, 0.08, 0.12, PANEL_ALPHA)
const INNER_BG := Color(0.05, 0.06, 0.10, 0.55)
const SLOT_EMPTY_BG := Color(0.08, 0.09, 0.13, 0.42)
const DANGER := Color(0.91, 0.42, 0.40, 1.0)
const OK := Color(0.46, 0.86, 0.62, 1.0)
const FONT_TITLE := 22
const FONT_BODY := 17
const FONT_MIN := 16
const SLOT_SIZE := Vector2(72, 72)
const GRID_COLUMNS := 8
const MIN_SLOTS := 40

const THEME_PATH := "res://themes/mochila_theme.tres"


static func load_theme() -> Theme:
	if ResourceLoader.exists(THEME_PATH):
		var loaded: Variant = load(THEME_PATH)
		if loaded is Theme:
			return loaded as Theme
	return build_theme()


static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = FONT_MIN
	theme.set_font_size("font_size", "Label", FONT_BODY)
	theme.set_font_size("font_size", "Button", FONT_BODY)
	theme.set_font_size("normal_font_size", "RichTextLabel", FONT_BODY)
	theme.set_font_size("bold_font_size", "RichTextLabel", FONT_BODY)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_pressed_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_disabled_color", "Button", TEXT_DIM)
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_stylebox("panel", "Panel", panel_box())
	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_stylebox("normal", "Button", button_box("normal"))
	theme.set_stylebox("hover", "Button", button_box("hover"))
	theme.set_stylebox("pressed", "Button", button_box("pressed"))
	theme.set_stylebox("focus", "Button", button_box("hover"))
	theme.set_stylebox("disabled", "Button", button_box("disabled"))
	return theme


static func panel_box(alpha: float = PANEL_ALPHA) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, alpha)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = 6
	return sb


static func inner_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = INNER_BG
	sb.border_color = Color(0.86, 0.72, 0.36, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func slot_box(border: Color, selected: bool = false, occupied: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, SLOT_ALPHA if occupied else 0.42)
	sb.border_color = GOLD_BRIGHT if selected else border
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func button_box(kind: String, selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	match kind:
		"hover", "focus":
			sb.bg_color = Color(0.22, 0.20, 0.14, 0.92)
			sb.border_color = GOLD_BRIGHT
		"pressed":
			sb.bg_color = Color(0.16, 0.14, 0.10, 0.95)
			sb.border_color = GOLD
		"disabled":
			sb.bg_color = Color(0.12, 0.12, 0.14, 0.45)
			sb.border_color = Color(0.45, 0.42, 0.36, 0.40)
		"danger":
			sb.bg_color = Color(0.28, 0.10, 0.10, 0.88)
			sb.border_color = Color(0.86, 0.38, 0.34, 0.90)
		"gold":
			sb.bg_color = Color(0.32, 0.24, 0.10, 0.92)
			sb.border_color = GOLD_BRIGHT
		_:
			sb.bg_color = Color(0.14, 0.13, 0.12, 0.88)
			sb.border_color = Color(0.62, 0.54, 0.32, 0.80)
	if selected:
		sb.bg_color = Color(0.24, 0.20, 0.10, 0.92)
		sb.border_color = GOLD_BRIGHT
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func style_panel(panel: Control) -> void:
	if panel == null:
		return
	var box := panel_box()
	if panel is Panel:
		(panel as Panel).add_theme_stylebox_override("panel", box)
	elif panel is PanelContainer:
		(panel as PanelContainer).add_theme_stylebox_override("panel", box)


static func style_inner(panel: Control) -> void:
	if panel == null:
		return
	var box := inner_box()
	if panel is Panel:
		(panel as Panel).add_theme_stylebox_override("panel", box)
	elif panel is PanelContainer:
		(panel as PanelContainer).add_theme_stylebox_override("panel", box)


static func style_button(btn: Button, selected: bool = false, kind: String = "normal") -> void:
	if btn == null:
		return
	var normal_kind := "gold" if selected else kind
	btn.add_theme_stylebox_override("normal", button_box(normal_kind, selected))
	btn.add_theme_stylebox_override("hover", button_box("hover", selected))
	btn.add_theme_stylebox_override("pressed", button_box("pressed", selected))
	btn.add_theme_stylebox_override("focus", button_box("hover", selected))
	btn.add_theme_stylebox_override("disabled", button_box("disabled"))
	btn.add_theme_color_override("font_color", GOLD_BRIGHT if selected else TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_focus_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", TEXT_DIM)
	btn.add_theme_font_size_override("font_size", FONT_BODY)
	btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 44.0), maxf(btn.custom_minimum_size.y, 36.0))


static func style_label(lbl: Label, title: bool = false, dim: bool = false) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", FONT_TITLE if title else FONT_BODY)
	if title:
		lbl.add_theme_color_override("font_color", GOLD_BRIGHT)
	elif dim:
		lbl.add_theme_color_override("font_color", TEXT_DIM)
	else:
		lbl.add_theme_color_override("font_color", TEXT)


static func dim_color() -> Color:
	return Color(0.03, 0.04, 0.07, DIM_ALPHA)
