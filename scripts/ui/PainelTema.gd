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
const TRANSICAO := 0.15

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


static func tocar_ui(host: Node, tipo: String) -> void:
	## Não há arquivos de clique, hover, abrir ou fechar. O gancho usa o som procedural já existente.
	if tipo == "hover":
		return
	var som := load("res://scripts/visual/VisualUISound.gd")
	if som == null or host == null:
		return
	var kind := "click"
	if tipo == "open" or tipo == "abrir":
		kind = "open"
	elif tipo == "close" or tipo == "fechar":
		kind = "close"
	som.play(host, kind)


static func encaixar(painel: Control) -> void:
	if painel == null or painel.get_viewport() == null:
		return
	var vp := painel.get_viewport().get_visible_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		return
	var margem_x := 28.0 if vp.x < 1100.0 else (56.0 if vp.x < 1400.0 else 72.0)
	var margem_topo := 32.0 if vp.y < 640.0 else 52.0
	var margem_base := 6.0 if vp.y < 640.0 else 12.0
	var shell := _casco(painel)
	if shell == null:
		return
	var max_w := maxf(280.0, vp.x - margem_x * 2.0)
	var max_h := maxf(220.0, vp.y - margem_topo - margem_base)
	if shell.anchor_left == 0.5 and shell.anchor_right == 0.5:
		var pedido := shell.get_combined_minimum_size()
		var w := minf(maxf(shell.offset_right - shell.offset_left, pedido.x), max_w)
		var h := minf(maxf(shell.offset_bottom - shell.offset_top, pedido.y), max_h)
		shell.offset_left = -w * 0.5
		shell.offset_right = w * 0.5
		shell.offset_top = -h * 0.5
		shell.offset_bottom = h * 0.5
		return
	if shell.anchor_right < 0.99 or shell.anchor_bottom < 0.99:
		var w := minf(shell.size.x, max_w)
		var h := minf(shell.size.y, max_h)
		shell.size = Vector2(w, h)
		shell.position = Vector2((vp.x - w) * 0.5, margem_topo)
		return
	shell.offset_left = margem_x
	shell.offset_right = -margem_x
	shell.offset_top = margem_topo
	shell.offset_bottom = -margem_base


static func _casco(painel: Control) -> Control:
	if painel is Panel or painel is PanelContainer:
		return painel
	for filho in painel.get_children():
		if not (filho is Control):
			continue
		var nome := str(filho.name)
		if nome.ends_with("Shell") or nome in ["TabPanel", "Panel", "Shell"]:
			return filho as Control
	return painel.find_child("TabPanel", true, false) as Control


static func entrar(painel: Control) -> void:
	if painel == null:
		return
	if painel.has_meta("overlay_saindo"):
		painel.remove_meta("overlay_saindo")
	painel.pivot_offset = painel.size * 0.5
	painel.modulate.a = 0.0
	painel.scale = Vector2(0.96, 0.96)
	var tw := painel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(painel, "modulate:a", 1.0, TRANSICAO)
	tw.tween_property(painel, "scale", Vector2.ONE, TRANSICAO).set_trans(Tween.TRANS_SINE)
	tocar_ui(painel, "open")


static func sair(painel: Control, ao_fim: Callable) -> void:
	if painel == null or not is_instance_valid(painel):
		if ao_fim.is_valid():
			ao_fim.call()
		return
	if painel.has_meta("overlay_saindo"):
		return
	painel.set_meta("overlay_saindo", true)
	painel.pivot_offset = painel.size * 0.5
	var tw := painel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(painel, "modulate:a", 0.0, TRANSICAO)
	tw.tween_property(painel, "scale", Vector2(0.96, 0.96), TRANSICAO).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(painel) and painel.has_meta("overlay_saindo"):
			painel.remove_meta("overlay_saindo")
		if ao_fim.is_valid():
			ao_fim.call()
	)
	tocar_ui(painel, "close")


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
