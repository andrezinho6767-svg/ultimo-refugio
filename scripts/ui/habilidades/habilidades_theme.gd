extends RefCounted
## Tema próprio do painel de Habilidades.
## Fundo com alpha 0.70 (~30% de transparência). Recurso: res://themes/habilidades_panel.tres
## Unificar depois com o tema compartilhado dos outros painéis, se a diretriz visual pedir.

const THEME_PATH := "res://themes/habilidades_panel.tres"
const PANEL_ALPHA := 0.70
const GOLD := Color(0.86, 0.72, 0.36, 0.92)
const GOLD_BRIGHT := Color(1.0, 0.90, 0.55, 0.98)
const TEXT := Color(0.96, 0.93, 0.84, 1.0)
const TEXT_DIM := Color(0.78, 0.74, 0.66, 0.88)
const PASSIVE := Color(0.72, 0.52, 0.96, 0.95)
const PASSIVE_BRIGHT := Color(0.86, 0.70, 1.0, 0.98)
const PIP_ON := Color(0.98, 0.84, 0.42, 1.0)
const PIP_OFF := Color(0.28, 0.26, 0.22, 0.85)
const SCENE_DIM := Color(0.03, 0.04, 0.07, 0.28)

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
	return _theme


static func apply(control: Control) -> void:
	if control == null:
		return
	control.theme = shared_theme()


static func panel_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, PANEL_ALPHA)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 4
	return sb


static func slot_box(passive: bool, selected: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if passive:
		sb.bg_color = Color(0.18, 0.10, 0.24, 0.82) if selected else Color(0.12, 0.08, 0.16, 0.72)
		sb.border_color = PASSIVE_BRIGHT if selected else PASSIVE
	else:
		sb.bg_color = Color(0.16, 0.14, 0.08, 0.82) if selected else Color(0.08, 0.09, 0.13, 0.72)
		sb.border_color = GOLD_BRIGHT if selected else GOLD
	sb.set_border_width_all(3 if selected else 2)
	if selected:
		sb.shadow_color = Color(0.86, 0.72, 0.36, 0.35) if not passive else Color(0.72, 0.52, 0.96, 0.40)
		sb.shadow_size = 6
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func detail_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.11, 0.72)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func class_box(selected: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.16, 0.10, 0.90) if selected else Color(0.10, 0.10, 0.12, 0.82)
	sb.border_color = GOLD_BRIGHT if selected else Color(0.42, 0.36, 0.22, 0.70)
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func style_label(label: Label, title: bool = false) -> void:
	if label == null:
		return
	label.add_theme_color_override("font_color", GOLD_BRIGHT if title else TEXT)
	label.add_theme_font_size_override("font_size", 22 if title else 16)


static func style_button(btn: Button, selected: bool = false) -> void:
	if btn == null:
		return
	var box := class_box(selected)
	btn.add_theme_stylebox_override("normal", box)
	btn.add_theme_stylebox_override("hover", class_box(true))
	btn.add_theme_stylebox_override("pressed", class_box(true))
	btn.add_theme_stylebox_override("focus", class_box(true))
	btn.add_theme_color_override("font_color", GOLD_BRIGHT if selected else TEXT)
	btn.add_theme_font_size_override("font_size", 16)
