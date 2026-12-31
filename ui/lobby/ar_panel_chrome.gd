extends RefCounted
## Paleta, StyleBoxes e widgets AR translúcidos dos painéis do lobby.

const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

const GOLD := Color(1.0, 0.90, 0.56)
const CYAN := Color(0.46, 0.92, 0.98)
const TEXT := Color(0.92, 0.95, 1.0)
const MUTED := Color(0.70, 0.78, 0.88)
const OK := Color(0.70, 0.96, 0.86)
const WARN := Color(1.0, 0.78, 0.42)
const DANGER := Color(1.0, 0.55, 0.55)
const IDLE_ALPHA := 0.80
const HOVER_ALPHA := 1.0

const ITEM_PT := {
	"pedra": "Pedra +1",
	"broca": "Broca Estelar",
	"frag": "Fragmento Espiritual",
	"perola": "Pérola do Dragão",
	"essencia": "Essência",
	"jade": "Jade",
	"ouro": "Ouro",
	"cristais": "Cristais",
	"energia": "Energia",
	"item_raro": "Relíquia da Loteria",
	"pocao_vida": "Poção de Vida",
	"pocao_mana": "Poção de Mana",
	"selo": "Selo",
}


static func item_label(id: String) -> String:
	return String(ITEM_PT.get(id, id.capitalize()))


static func panel_box(alpha: float = 0.86) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.16, alpha)
	sb.border_color = Color(0.46, 0.92, 0.98, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.20, 0.70, 0.90, 0.28)
	sb.shadow_size = 10
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


static func card_box(hot: bool = false, selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.14, 0.24, 0.78 if hot or selected else 0.58)
	sb.border_color = Color(1.0, 0.88, 0.46, 0.96) if selected else Color(0.46, 0.90, 0.98, 0.88 if hot else 0.62)
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.20, 0.70, 0.90, 0.22 if hot or selected else 0.10)
	sb.shadow_size = 8 if hot or selected else 4
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func style_button(btn: Button) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.08, 0.16, 0.26, 0.72)
	n.border_color = Color(0.46, 0.90, 0.98, 0.82)
	n.set_border_width_all(1)
	n.set_corner_radius_all(8)
	n.content_margin_left = 10
	n.content_margin_right = 10
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.16, 0.28, 0.40, 0.88)
	h.border_color = Color(1.0, 0.88, 0.46, 0.96)
	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(0.08, 0.10, 0.16, 0.45)
	d.border_color = Color(0.40, 0.48, 0.58, 0.50)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.68, 0.76))
	btn.add_theme_font_size_override("font_size", 13)
	btn.modulate = Color(1, 1, 1, IDLE_ALPHA)
	if not btn.mouse_entered.is_connected(_on_btn_hover.bind(btn, true)):
		btn.mouse_entered.connect(_on_btn_hover.bind(btn, true))
		btn.mouse_exited.connect(_on_btn_hover.bind(btn, false))


static func _on_btn_hover(btn: Button, on: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	btn.modulate = Color(1, 1, 1, HOVER_ALPHA if on or btn.has_focus() else IDLE_ALPHA)


static func style_progress(bar: ProgressBar) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.16, 0.26, 0.92)
	bg.border_color = Color(0.46, 0.90, 0.98, 0.55)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.42, 0.92, 0.98, 0.95)
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL


static func make_progress(value: float, max_value: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.theme = Theme.new()
	bar.max_value = maxf(1.0, max_value)
	bar.value = value
	style_progress(bar)
	return bar


static func label(text: String, size: int = 14, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func rich(text: String = "") -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = false
	r.scroll_active = true
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", 14)
	r.add_theme_color_override("default_color", TEXT)
	r.text = text
	return r


static func make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 32)
	b.focus_mode = Control.FOCUS_ALL
	style_button(b)
	return b


static func make_icon(glyph: String, accent: Color = CYAN, gold: Color = GOLD) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(52, 52)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.10, 0.20, 0.42)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.88)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(gold.r, gold.g, gold.b, 0.22)
	sb.shadow_size = 6
	plate.add_theme_stylebox_override("panel", sb)
	plate.modulate = Color(1, 1, 1, IDLE_ALPHA)
	var g := Label.new()
	g.text = glyph
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.add_theme_font_size_override("font_size", 22)
	g.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	g.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16, 0.9))
	g.add_theme_constant_override("outline_size", 4)
	plate.add_child(g)
	return plate


static func bind_card_hover(card: Control) -> void:
	card.modulate = Color(1, 1, 1, IDLE_ALPHA)
	card.mouse_entered.connect(func() -> void:
		if is_instance_valid(card):
			card.modulate = Color(1, 1, 1, HOVER_ALPHA)
	)
	card.mouse_exited.connect(func() -> void:
		if is_instance_valid(card):
			card.modulate = Color(1, 1, 1, IDLE_ALPHA)
	)


static func save_data(host: Node) -> Dictionary:
	return Catalog.save_data(host)


static func gold_of(host: Node) -> int:
	return int(save_data(host).get("ouro", 0))


static func clear_children(node: Node) -> void:
	if node == null:
		return
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func request_close(host: Node) -> void:
	var n: Node = host
	while n != null:
		if n.has_method("close_tab") and n.has_method("open_tab"):
			n.call("close_tab")
			return
		n = n.get_parent()
	var tree := host.get_tree() if host != null else null
	if tree == null:
		return
	var flow := host.get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", Catalog.LOBBY, true)
		return
	tree.change_scene_to_file(Catalog.LOBBY)


static func handle_escape(host: Node, event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		request_close(host)
		if host.get_viewport() != null:
			host.get_viewport().set_input_as_handled()
		return true
	return false
