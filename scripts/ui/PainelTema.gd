extends RefCounted
## Tema compartilhado dos painéis Oficina e Herói.
## Fundo do painel com alpha 0.7 (cerca de 30% transparente).

const THEME_PATH := "res://themes/painel_overlay.tres"
const PANEL_ALPHA := 0.70
const GOLD := Color(0.86, 0.72, 0.36, 0.92)
const GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 0.98)
const TEXT := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_DIM := Color(0.78, 0.74, 0.66, 0.88)
const SCENE_DIM := Color(0.04, 0.05, 0.08, 0.18)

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
	var fallback := _make_panel_box(PANEL_ALPHA)
	_theme.set_stylebox("panel", "Panel", fallback)
	_theme.set_stylebox("panel", "PanelContainer", fallback)
	return _theme


static func panel_box(alpha: float = PANEL_ALPHA) -> StyleBoxFlat:
	var theme := shared_theme()
	var stored := theme.get_stylebox("panel", "PanelContainer")
	if stored is StyleBoxFlat and is_equal_approx(alpha, PANEL_ALPHA):
		return (stored as StyleBoxFlat).duplicate() as StyleBoxFlat
	return _make_panel_box(alpha)


static func _make_panel_box(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, alpha)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 4
	return sb


static func inner_box(alpha: float = PANEL_ALPHA) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, alpha)
	sb.border_color = Color(0.86, 0.72, 0.36, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func slot_box(selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.16, 0.10, 0.78) if selected else Color(0.08, 0.09, 0.13, PANEL_ALPHA)
	sb.border_color = GOLD_BRIGHT if selected else Color(0.55, 0.50, 0.38, 0.85)
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func apply_panel(panel: Control) -> void:
	if panel == null:
		return
	panel.theme = shared_theme()
	var box := panel_box()
	if panel is Panel:
		(panel as Panel).add_theme_stylebox_override("panel", box)
	elif panel is PanelContainer:
		(panel as PanelContainer).add_theme_stylebox_override("panel", box)


static func apply_inner(panel: Control) -> void:
	if panel == null:
		return
	var box := inner_box()
	if panel is Panel:
		(panel as Panel).add_theme_stylebox_override("panel", box)
	elif panel is PanelContainer:
		(panel as PanelContainer).add_theme_stylebox_override("panel", box)


static func apply_to_tree(root: Node) -> void:
	if root == null:
		return
	if root is Panel or root is PanelContainer:
		apply_panel(root as Control)
	for child in root.get_children():
		apply_to_tree(child)


static func style_button(btn: Button, selected: bool = false) -> void:
	if btn == null:
		return
	btn.theme = shared_theme()
	if selected:
		btn.add_theme_stylebox_override("normal", slot_box(true))
		btn.add_theme_stylebox_override("hover", slot_box(true))
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	btn.add_theme_font_size_override("font_size", 16)


static func style_label(lbl: Label, title: bool = false) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", 22 if title else 16)
	lbl.add_theme_color_override("font_color", GOLD_BRIGHT if title else TEXT)


static func fmt_int(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		if c > 0 and c % 3 == 0:
			out = "." + out
		out = s[i] + out
		c += 1
	return ("-" if n < 0 else "") + out
