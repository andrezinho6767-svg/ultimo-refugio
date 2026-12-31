class_name PanelTheme
extends RefCounted
## Tema compartilhado dos painéis (Mochila, Forja, Equipamentos, Consumíveis).
## Fundo translúcido alpha 0.3, borda dourada sutil, botão em gradiente escuro.

const Scale := preload("res://ui/theme/ui_scale.gd")

const PANEL_ALPHA := 0.30
const SLOT_ALPHA := 0.30
const GOLD := Color(0.86, 0.72, 0.36, 0.92)
const GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 0.98)
const TEXT := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_DIM := Color(0.78, 0.74, 0.66, 0.78)
const PANEL_BG := Color(0.07, 0.08, 0.12, PANEL_ALPHA)
const SCENE_DIM := Color(0.04, 0.05, 0.08, 0.16)

static var _theme: Theme
static var _grad_normal: Texture2D
static var _grad_hover: Texture2D
static var _grad_pressed: Texture2D
static var _grad_disabled: Texture2D


static func shared_theme() -> Theme:
	if _theme != null:
		return _theme
	if ResourceLoader.exists("res://ui/theme/panel_theme.tres"):
		var loaded: Variant = load("res://ui/theme/panel_theme.tres")
		if loaded is Theme:
			_theme = loaded as Theme
			_ensure_theme_styles(_theme)
			return _theme
	_theme = Theme.new()
	_ensure_theme_styles(_theme)
	return _theme


static func panel_box(alpha: float = PANEL_ALPHA) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, alpha)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 4
	return sb


static func slot_box(border: Color, selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, SLOT_ALPHA)
	sb.border_color = GOLD_BRIGHT if selected else border
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func button_box(kind: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	match kind:
		"hover", "focus":
			sb.texture = _gradient(_grad_hover, Color(0.22, 0.20, 0.16, 0.92), Color(0.12, 0.11, 0.10, 0.92))
			_grad_hover = sb.texture
			sb.modulate_color = Color(1, 1, 1, 1)
		"pressed":
			sb.texture = _gradient(_grad_pressed, Color(0.16, 0.14, 0.10, 0.95), Color(0.08, 0.07, 0.06, 0.95))
			_grad_pressed = sb.texture
		"disabled":
			sb.texture = _gradient(_grad_disabled, Color(0.12, 0.12, 0.14, 0.45), Color(0.08, 0.08, 0.10, 0.45))
			_grad_disabled = sb.texture
		_:
			sb.texture = _gradient(_grad_normal, Color(0.16, 0.15, 0.14, 0.88), Color(0.07, 0.07, 0.08, 0.88))
			_grad_normal = sb.texture
	sb.texture_margin_left = 6
	sb.texture_margin_right = 6
	sb.texture_margin_top = 6
	sb.texture_margin_bottom = 6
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


static func apply_lobby_chrome(panel: Control) -> void:
	## Aplica o tema 30% e as fontes do Lobby em um painel já montado.
	if panel == null:
		return
	style_panel(panel)
	if panel is Control:
		(panel as Control).theme = shared_theme()
	Scale.apply_fonts(panel)


static func style_button(btn: Button, selected: bool = false) -> void:
	if btn == null:
		return
	var hover := button_box("hover")
	var normal := button_box("normal")
	if selected:
		normal = hover
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", button_box("pressed"))
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", button_box("disabled"))
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_focus_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.86, 0.82, 0.72, 0.88))
	btn.add_theme_font_size_override("font_size", Scale.FONT_BODY)
	btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 44.0), maxf(btn.custom_minimum_size.y, 36.0))
	if selected:
		btn.add_theme_stylebox_override("normal", _gold_selected_box())


static func style_label(lbl: Label, title: bool = false) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", Scale.FONT_TITLE if title else Scale.FONT_BODY)
	if title:
		lbl.add_theme_color_override("font_color", GOLD_BRIGHT)


static func apply_scene_dim(host: Node, dim_name: String) -> void:
	if host == null:
		return
	var bg := host.get_node_or_null(dim_name) as ColorRect
	if bg == null:
		for child in host.get_children():
			if child is ColorRect:
				var rect := child as ColorRect
				if is_equal_approx(rect.anchor_left, 0.0) and is_equal_approx(rect.anchor_top, 0.0) and is_equal_approx(rect.anchor_right, 1.0) and is_equal_approx(rect.anchor_bottom, 1.0):
					bg = rect
					break
	if bg != null:
		bg.color = SCENE_DIM


static func _gold_selected_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.16, 0.10, 0.72)
	sb.border_color = GOLD_BRIGHT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func _gradient(existing: Texture2D, top: Color, bottom: Color) -> Texture2D:
	if existing != null:
		return existing
	var g := Gradient.new()
	g.set_color(0, top)
	g.set_color(1, bottom)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 16
	tex.height = 48
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex


static func _ensure_theme_styles(theme: Theme) -> void:
	theme.default_font_size = Scale.FONT_MIN
	theme.set_font_size("font_size", "Label", Scale.FONT_MIN)
	theme.set_font_size("font_size", "Button", Scale.FONT_MIN)
	theme.set_font_size("font_size", "ItemList", Scale.FONT_MIN)
	theme.set_font_size("normal_font_size", "RichTextLabel", Scale.FONT_MIN)
	theme.set_font_size("bold_font_size", "RichTextLabel", Scale.FONT_MIN)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_disabled_color", "Button", TEXT_DIM)
	theme.set_stylebox("panel", "Panel", panel_box())
	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_stylebox("normal", "Button", button_box("normal"))
	theme.set_stylebox("hover", "Button", button_box("hover"))
	theme.set_stylebox("pressed", "Button", button_box("pressed"))
	theme.set_stylebox("focus", "Button", button_box("focus"))
	theme.set_stylebox("disabled", "Button", button_box("disabled"))
