class_name VisualUITheme
extends RefCounted

# ============================================================================
# Último Refúgio 3D — Tema de UI Élfico Painterly (v7)
# - Aplica visual de RPG de fantasia (painéis índigo-translúcidos, bordas
#   douradas, barras de Vida/XP estilizadas, botões com hover/pressed, fonte
#   serifada com sombra suave) em runtime, sem editar scripts de UI/gameplay.
# - 100% opt-out: VisualAutoBoot.set_ui_theme_enabled(false) ou
#   VisualSceneBootstrap.enable_ui_theme = false.
# ============================================================================

const META_STYLED := &"ur3d_ui_styled"
const BACKDROP_NAME := "VisualHUDCardBackdrop"

static var _cached_theme: Theme = null
static var _cached_font: Font = null


static func get_or_build_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t := Theme.new()
	var font := _get_fantasy_font()
	t.default_font = font
	t.default_font_size = 15

	# Cores base da cidadela élfica
	var bg_dark := Color(0.06, 0.06, 0.14, 0.89)
	var bg_btn := Color(0.11, 0.10, 0.22, 0.93)
	var bg_btn_hover := Color(0.22, 0.17, 0.34, 0.97)
	var bg_btn_press := Color(0.08, 0.07, 0.16, 0.99)
	var gold := Color(0.90, 0.72, 0.32, 0.95)
	var gold_bright := Color(1.0, 0.86, 0.48, 1.0)
	var ivory := Color(0.97, 0.93, 0.84, 1.0)
	var shadow := Color(0.04, 0.03, 0.08, 0.85)

	# Panel / PanelContainer
	var panel_sb := _make_box(bg_dark, gold, 2, 10, 12, 8)
	panel_sb.shadow_color = Color(0.02, 0.01, 0.05, 0.55)
	panel_sb.border_width_bottom = 3
	panel_sb.border_width_top = 2
	panel_sb.shadow_size = 10
	panel_sb.shadow_offset = Vector2(0, 4)
	t.set_stylebox("panel", "Panel", panel_sb)
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Button states
	var btn_n := _make_box(bg_btn, gold, 2, 8, 12, 6)
	btn_n.shadow_color = Color(0.02, 0.01, 0.06, 0.45)
	btn_n.border_width_bottom = 3
	btn_n.border_width_top = 2
	btn_n.shadow_size = 5
	btn_n.shadow_offset = Vector2(0, 2)
	var btn_h := _make_box(bg_btn_hover, gold_bright, 2, 8, 12, 6)
	var btn_p := _make_box(bg_btn_press, gold, 2, 8, 12, 6)
	var btn_d := _make_box(Color(0.09, 0.08, 0.12, 0.55), Color(0.45, 0.40, 0.32, 0.5), 1, 8, 12, 6)
	t.set_stylebox("normal", "Button", btn_n)
	t.set_stylebox("hover", "Button", btn_h)
	t.set_stylebox("pressed", "Button", btn_p)
	t.set_stylebox("focus", "Button", btn_h)
	t.set_stylebox("disabled", "Button", btn_d)
	t.set_color("font_color", "Button", ivory)
	t.set_color("font_hover_color", "Button", gold_bright)
	t.set_color("font_pressed_color", "Button", gold)
	t.set_color("font_outline_color", "Button", shadow)
	t.set_constant("outline_size", "Button", 2)

	# Label
	t.set_color("font_color", "Label", ivory)
	t.set_color("font_shadow_color", "Label", shadow)
	t.set_color("font_outline_color", "Label", Color(0.05, 0.04, 0.10, 0.90))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_constant("outline_size", "Label", 2)

	# ProgressBar padrão (dourado)
	var pb_bg := _make_box(Color(0.05, 0.04, 0.10, 0.88), gold, 2, 6, 0, 0)
	var pb_fill := _make_box(Color(0.86, 0.64, 0.22, 0.96), Color(1.0, 0.88, 0.52, 0.65), 1, 5, 0, 0)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	t.set_color("font_color", "ProgressBar", ivory)
	t.set_color("font_outline_color", "ProgressBar", shadow)
	t.set_constant("outline_size", "ProgressBar", 2)

	_cached_theme = t
	return t


static func apply_to_scene(scene_root: Node, enabled: bool = true) -> void:
	if not is_instance_valid(scene_root):
		return
	var theme := get_or_build_theme() if enabled else null

	for ctrl in scene_root.find_children("*", "Control", true, false):
		var c := ctrl as Control
		if c == null or c.name == "VisualDuskVignette":
			continue
		if enabled:
			if c.theme == null or c.has_meta(META_STYLED):
				c.theme = theme
				c.set_meta(META_STYLED, true)
			_polish_specific_control(c)
		else:
			if c.has_meta(META_STYLED):
				c.theme = null
				c.remove_meta(META_STYLED)
			var card := c.get_node_or_null(BACKDROP_NAME)
			if card != null:
				card.queue_free()


static func style_floating_label(lbl: Label) -> void:
	if not is_instance_valid(lbl) or lbl.has_meta(META_STYLED):
		return
	lbl.set_meta(META_STYLED, true)
	lbl.add_theme_font_override("font", _get_fantasy_font())
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.04, 0.04, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)


static func _polish_specific_control(c: Control) -> void:
	var n_low := c.name.to_lower()

	# Barras específicas: Vida = rubi/dourado, Mana = safira, XP = âmbar/dourado
	if c is ProgressBar:
		var pb := c as ProgressBar
		if "health" in n_low or "hp" in n_low or "vida" in n_low:
			pb.add_theme_stylebox_override("fill", _make_box(Color(0.82, 0.15, 0.20, 0.98), Color(1.0, 0.82, 0.46, 0.82), 1, 5, 0, 0))
		elif "mana" in n_low or "mp" in n_low:
			pb.add_theme_stylebox_override("fill", _make_box(Color(0.16, 0.38, 0.82, 0.96), Color(0.55, 0.82, 1.0, 0.70), 1, 5, 0, 0))
		elif "xp" in n_low or "exp" in n_low:
			pb.add_theme_stylebox_override("fill", _make_box(Color(0.84, 0.62, 0.18, 0.96), Color(1.0, 0.90, 0.56, 0.70), 1, 5, 0, 0))

	# Card élfico translúcido atrás do bloco superior esquerdo do HUD (Nível/Ouro/XP/Onda/Barras)
	if c.name == "HUD" and c.get_node_or_null(BACKDROP_NAME) == null:
		var card := Panel.new()
		card.name = BACKDROP_NAME
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.position = Vector2(10.0, 8.0)
		card.size = Vector2(264.0, 162.0)
		card.theme = get_or_build_theme()
		c.add_child(card)
		c.move_child(card, 0)

	# Card élfico sutil atrás do StatsPanel (ATK/VEL/VIDA)
	if c.name == "StatsPanel" and c.get_node_or_null(BACKDROP_NAME) == null:
		var scard := Panel.new()
		scard.name = BACKDROP_NAME
		scard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scard.position = Vector2(-10.0, -8.0)
		scard.size = Vector2(168.0, 96.0)
		scard.theme = get_or_build_theme()
		c.add_child(scard)
		c.move_child(scard, 0)

	# Destaque de cor para labels importantes
	if c is Label:
		var lbl := c as Label
		if n_low == "level" or "classe" in n_low or "title" in n_low:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
			lbl.add_theme_font_size_override("font_size", 17)
		elif n_low == "gold" or "ouro" in n_low:
			lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.36))
		elif n_low == "wave" or "onda" in n_low:
			lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 0.54))


static func _make_box(bg: Color, border: Color, bw: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func _get_fantasy_font() -> Font:
	if _cached_font != null:
		return _cached_font
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif", "Times New Roman", "serif"])
	sf.font_weight = 600
	sf.antialiasing = TextServer.FONT_ANTIALIASING_LCD
	_cached_font = sf
	return sf
