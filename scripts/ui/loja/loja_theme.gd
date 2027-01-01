extends RefCounted
## Tema próprio do painel Loja/Mercado.
## Alpha 0.70 (~30% de transparência). Recurso isolado: unificar depois com o tema
## compartilhado dos outros painéis (ui/theme/panel_theme.gd), sem editar esse arquivo agora.

const PANEL_ALPHA := 0.70
const CARD_ALPHA := 0.78
const DIM_ALPHA := 0.22
const GOLD := Color(0.86, 0.72, 0.36, 0.95)
const GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 1.0)
const TEXT := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_DIM := Color(0.78, 0.74, 0.66, 0.88)
const PANEL_BG := Color(0.07, 0.08, 0.12, PANEL_ALPHA)
const CARD_BG := Color(0.09, 0.10, 0.15, CARD_ALPHA)
const TAB_IDLE := Color(0.10, 0.11, 0.16, 0.82)
const TAB_ACTIVE := Color(0.22, 0.18, 0.10, 0.92)
const BUY := Color(0.28, 0.42, 0.22, 0.92)
const SELL := Color(0.42, 0.28, 0.16, 0.92)

const FONT_BODY := 16
const FONT_TITLE := 22
const FONT_TAB := 16

const CURRENCY_COLORS := {
	"ouro": Color(1.00, 0.84, 0.32),
	"cristais": Color(0.46, 0.86, 1.00),
	"jade": Color(0.42, 0.92, 0.62),
	"pontos_espirituais": Color(0.78, 0.62, 1.00),
	"frag": Color(0.72, 0.82, 1.00),
	"essencia": Color(0.98, 0.72, 0.42),
	"pb": Color(0.98, 0.78, 0.36),
}


static func currency_color(currency_id: String) -> Color:
	return CURRENCY_COLORS.get(currency_id, GOLD_BRIGHT)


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
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	return sb


static func card_box(selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.13, 0.18, 0.88) if selected else CARD_BG
	sb.border_color = GOLD_BRIGHT if selected else Color(0.55, 0.48, 0.28, 0.80)
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func chip_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, 0.86)
	sb.border_color = Color(0.70, 0.58, 0.28, 0.80)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func button_box(kind: String) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	match kind:
		"hover", "focus":
			sb.bg_color = Color(0.24, 0.20, 0.12, 0.94)
			sb.border_color = GOLD_BRIGHT
		"pressed":
			sb.bg_color = Color(0.16, 0.14, 0.10, 0.96)
			sb.border_color = GOLD
		"disabled":
			sb.bg_color = Color(0.12, 0.12, 0.14, 0.50)
			sb.border_color = Color(0.40, 0.38, 0.32, 0.50)
		"tab":
			sb.bg_color = TAB_IDLE
			sb.border_color = Color(0.50, 0.44, 0.28, 0.70)
		"tab_active":
			sb.bg_color = TAB_ACTIVE
			sb.border_color = GOLD_BRIGHT
		"buy":
			sb.bg_color = BUY
			sb.border_color = Color(0.62, 0.86, 0.42, 0.90)
		"sell":
			sb.bg_color = SELL
			sb.border_color = Color(0.92, 0.70, 0.36, 0.90)
		_:
			sb.bg_color = Color(0.16, 0.15, 0.14, 0.90)
			sb.border_color = GOLD
	return sb


static func style_panel(panel: Control) -> void:
	if panel == null:
		return
	var box := panel_box()
	if panel is Panel:
		(panel as Panel).add_theme_stylebox_override("panel", box)
	elif panel is PanelContainer:
		(panel as PanelContainer).add_theme_stylebox_override("panel", box)


static func style_button(btn: Button, kind: String = "normal") -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", button_box(kind))
	btn.add_theme_stylebox_override("hover", button_box("hover"))
	btn.add_theme_stylebox_override("pressed", button_box("pressed"))
	btn.add_theme_stylebox_override("focus", button_box("focus"))
	btn.add_theme_stylebox_override("disabled", button_box("disabled"))
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_focus_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", TEXT_DIM)
	btn.add_theme_font_size_override("font_size", FONT_BODY)
	btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 44.0), maxf(btn.custom_minimum_size.y, 36.0))


static func style_tab(btn: Button, active: bool) -> void:
	if btn == null:
		return
	var kind := "tab_active" if active else "tab"
	btn.add_theme_stylebox_override("normal", button_box(kind))
	btn.add_theme_stylebox_override("hover", button_box("hover"))
	btn.add_theme_stylebox_override("pressed", button_box("tab_active"))
	btn.add_theme_stylebox_override("focus", button_box("focus"))
	btn.add_theme_color_override("font_color", GOLD_BRIGHT if active else TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	btn.add_theme_font_size_override("font_size", FONT_TAB)
	btn.custom_minimum_size = Vector2(120, 38)


static func style_label(lbl: Label, title: bool = false) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", FONT_TITLE if title else FONT_BODY)
	lbl.add_theme_color_override("font_color", GOLD_BRIGHT if title else TEXT)


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = FONT_BODY
	theme.set_font_size("font_size", "Label", FONT_BODY)
	theme.set_font_size("font_size", "Button", FONT_BODY)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_stylebox("panel", "Panel", panel_box())
	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_stylebox("normal", "Button", button_box("normal"))
	theme.set_stylebox("hover", "Button", button_box("hover"))
	theme.set_stylebox("pressed", "Button", button_box("pressed"))
	theme.set_stylebox("focus", "Button", button_box("focus"))
	theme.set_stylebox("disabled", "Button", button_box("disabled"))
	return theme
