extends RefCounted
## Tema isolado do painel de Modos de Jogo.
## Fundo com ~30% de transparência (alpha 0.70). Unificar depois com o tema compartilhado do Lobby.

const THEME_PATH := "res://themes/modos_jogo_theme.tres"

const PANEL_ALPHA := 0.70
const CARD_ALPHA := 0.78
const DIM_ALPHA := 0.22

const GOLD := Color(0.86, 0.72, 0.36, 0.94)
const GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 1.0)
const TEXT := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_DIM := Color(0.80, 0.76, 0.68, 0.92)
const PANEL_BG := Color(0.07, 0.08, 0.12, PANEL_ALPHA)
const CARD_BG := Color(0.09, 0.10, 0.14, CARD_ALPHA)
const DIM := Color(0.03, 0.04, 0.07, DIM_ALPHA)

static var _theme: Theme


static func shared_theme() -> Theme:
	if _theme != null:
		return _theme
	if ResourceLoader.exists(THEME_PATH):
		var loaded: Variant = load(THEME_PATH)
		if loaded is Theme:
			_theme = loaded as Theme
			_ensure_styles(_theme)
			return _theme
	_theme = Theme.new()
	_ensure_styles(_theme)
	return _theme


static func panel_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = 8
	return sb


static func card_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARD_BG
	sb.border_color = Color(0.62, 0.52, 0.28, 0.88)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func button_box(kind: String) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	match kind:
		"hover", "focus":
			sb.bg_color = Color(0.22, 0.19, 0.12, 0.94)
			sb.border_color = GOLD_BRIGHT
			sb.set_border_width_all(2)
		"pressed":
			sb.bg_color = Color(0.14, 0.12, 0.09, 0.96)
			sb.border_color = GOLD
			sb.set_border_width_all(2)
		"disabled":
			sb.bg_color = Color(0.10, 0.10, 0.12, 0.45)
			sb.border_color = Color(0.36, 0.34, 0.30, 0.40)
			sb.set_border_width_all(1)
		_:
			sb.bg_color = Color(0.13, 0.12, 0.11, 0.90)
			sb.border_color = Color(0.48, 0.40, 0.24, 0.80)
			sb.set_border_width_all(1)
	return sb


static func style_panel(panel: Control) -> void:
	if panel == null:
		return
	var box := panel_box()
	if panel is Panel:
		(panel as Panel).add_theme_stylebox_override("panel", box)
	elif panel is PanelContainer:
		(panel as PanelContainer).add_theme_stylebox_override("panel", box)


static func style_card(card: PanelContainer) -> void:
	if card == null:
		return
	card.add_theme_stylebox_override("panel", card_box())


static func style_button(btn: Button) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", button_box("normal"))
	btn.add_theme_stylebox_override("hover", button_box("hover"))
	btn.add_theme_stylebox_override("pressed", button_box("pressed"))
	btn.add_theme_stylebox_override("focus", button_box("focus"))
	btn.add_theme_stylebox_override("disabled", button_box("disabled"))
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_focus_color", GOLD_BRIGHT)
	btn.add_theme_font_size_override("font_size", 16)
	btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 108.0), maxf(btn.custom_minimum_size.y, 40.0))


static func style_title(lbl: Label) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", GOLD_BRIGHT)


static func style_body(lbl: Label, dim: bool = false) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", TEXT_DIM if dim else TEXT)


static func _ensure_styles(theme: Theme) -> void:
	theme.default_font_size = 16
	theme.set_font_size("font_size", "Label", 16)
	theme.set_font_size("font_size", "Button", 16)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	theme.set_stylebox("panel", "Panel", panel_box())
	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_stylebox("normal", "Button", button_box("normal"))
	theme.set_stylebox("hover", "Button", button_box("hover"))
	theme.set_stylebox("pressed", "Button", button_box("pressed"))
	theme.set_stylebox("focus", "Button", button_box("focus"))
	theme.set_stylebox("disabled", "Button", button_box("disabled"))
