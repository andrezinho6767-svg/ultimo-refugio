class_name VisualLobbyHub
extends Node

# ============================================================================
# Último Refúgio 3D — Hub AR-Glasses / Holográfico Unificado do Lobby (v21)
# - Oculta de forma não-destrutiva TODOS os botões/labels antigos do LobbyUI
#   (LobbyLinks, StageBar, MissionsButton, AchievementsButton, CareerStatsButton)
#   eliminando 100% das sobreposições.
# - Barra Superior AR com Herói, Fase Atual clicável (com estrelas) e Moedas.
# - 6 Medalhões Holográficos Orbitais (Bolsa, Equipamentos, Loja, Forja,
#   Forja Espiritual, Missões) + 5 Medalhões AR Secundários (Fases, Talentos,
#   Conquistas, Estatísticas, Configurações) — 100% das funções alcançáveis!
# - Parallax leve com o mouse, flutuação senoidal e Toast AR flutuante.
# ============================================================================

const _UITheme := preload("res://scripts/visual/VisualUITheme.gd")
const _Data := preload("res://scripts/visual/VisualPlaceholderData.gd")
const _Sfx := preload("res://scripts/visual/VisualUISound.gd")
const _Ornaments := preload("res://scripts/visual/VisualUIOrnaments.gd")

const _HOLO_SHADER_PATH := "res://shaders/ar_holo_panel.gdshader"

var _canvas: CanvasLayer = null
var _root_ctrl: Control = null
var _float_buttons: Array[Dictionary] = []
var _currency_labels: Dictionary = {}
var _badge_labels: Dictionary = {}
var _hero_badge_lbl: Label = null
var _stage_pill_btn: Button = null
var _last_cls_shown: String = ""
var _active_window_id: String = ""
var _window_host: Control = null
var _windows_controller: Node = null
var _toast_panel: Control = null
var _toast_label: Label = null
var _toast_tween: Tween = null
var _time: float = 0.0
var _sync_acc: float = 0.0
var _parallax_offset: Vector2 = Vector2.ZERO


static func make_ar_holo_material(tint: Color, edge: Color, gold: Color = Color(0.98, 0.84, 0.42, 0.92), radius: float = 0.032, bwidth: float = 0.0045, tilt_x: float = 0.0) -> ShaderMaterial:
	if not ResourceLoader.exists(_HOLO_SHADER_PATH):
		return null
	var sm := ShaderMaterial.new()
	sm.shader = load(_HOLO_SHADER_PATH) as Shader
	sm.set_shader_parameter("tint_color", tint)
	sm.set_shader_parameter("edge_color", edge)
	sm.set_shader_parameter("gold_accent", gold)
	sm.set_shader_parameter("corner_radius", radius)
	sm.set_shader_parameter("border_width", bwidth)
	sm.set_shader_parameter("tilt_x", tilt_x)
	return sm


static func attach_to(lobby_scene: Node) -> Node:
	if lobby_scene == null or lobby_scene.has_node("VisualLobbyHubController"):
		return null
	var sc: Script = load("res://scripts/visual/VisualLobbyHub.gd") as Script
	var ctrl: Node = sc.new()
	ctrl.name = "VisualLobbyHubController"
	lobby_scene.add_child(ctrl)
	ctrl.call_deferred("_build", lobby_scene)
	return ctrl


func _build(lobby_scene: Node) -> void:
	if not is_instance_valid(lobby_scene):
		return

	if has_node("/root/SaveManager"):
		_Data.ensure_beta_sample_items(get_node("/root/SaveManager"))

	# 1. Oculta TODOS os botões/barras legados do LobbyUI sem destruir lógica de gameplay
	_hide_legacy_lobby_overlays(lobby_scene)
	_wire_existing_lobby_buttons(lobby_scene)

	_canvas = CanvasLayer.new()
	_canvas.name = "VisualLobbyHubCanvas"
	_canvas.layer = 15
	lobby_scene.add_child(_canvas)

	_root_ctrl = Control.new()
	_root_ctrl.name = "LobbyHubRoot"
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.theme = _UITheme.get_or_build_theme()
	_canvas.add_child(_root_ctrl)

	# 2. Barra Superior AR (Santuário + Herói + Fase Atual clicável + Moedas)
	_build_top_ar_bar(_root_ctrl)

	# 3. 6 Medalhões AR Orbitais + 5 Medalhões AR Secundários (zero sobreposição!)
	_build_floating_ar_medallions(_root_ctrl)

	# 4. Host das janelas flutuantes AR (sem dim de tela inteira — mantém o cenário 3D visível!)
	_window_host = Control.new()
	_window_host.name = "FloatingWindowHost"
	_window_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_window_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_window_host)

	# 5. Toast AR Flutuante (notificações suaves no topo-centro)
	_build_toast_host(_root_ctrl)

	# Conecta controlador de janelas AR
	if ResourceLoader.exists("res://scripts/visual/VisualLobbyWindows.gd"):
		var wsc: Script = load("res://scripts/visual/VisualLobbyWindows.gd") as Script
		if wsc != null:
			_windows_controller = wsc.new()
			_windows_controller.name = "VisualLobbyWindowsController"
			add_child(_windows_controller)
			if _windows_controller.has_method("setup"):
				_windows_controller.call("setup", _window_host, self)

	_layout_medallions()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_layout_medallions):
		get_viewport().size_changed.connect(_layout_medallions)
	refresh_currencies()


func _hide_legacy_lobby_overlays(lobby_scene: Node) -> void:
	var legacy_names := ["MissionsButton", "AchievementsButton", "CareerStatsButton", "LobbyLinks", "StageBar"]
	for lname in legacy_names:
		var found := lobby_scene.find_child(lname, true, false)
		if found is CanvasItem:
			(found as CanvasItem).visible = false
	for n in get_tree().root.find_children("*", "Label", true, false):
		var lb := n as Label
		if lb != null and lb.text.begins_with("Nível") and lb.global_position.y < 60.0:
			lb.visible = false


func _wire_existing_lobby_buttons(lobby_scene: Node) -> void:
	var start_btn := lobby_scene.find_child("StartCombat", true, false) as Button
	if start_btn == null:
		for n in lobby_scene.find_children("*", "Button", true, false):
			var b := n as Button
			if b != null and ("Iniciar" in b.text or "Combate" in b.text):
				start_btn = b
				break
	if start_btn != null:
		if not start_btn.has_meta("v21_wired"):
			start_btn.set_meta("v21_wired", true)
			for conn in start_btn.pressed.get_connections():
				start_btn.pressed.disconnect(conn["callable"])
			start_btn.pressed.connect(func() -> void:
				_Sfx.play(self, "click")
				var flow := get_node_or_null("/root/GameFlow")
				if flow != null:
					flow.set("endless_mode", false)
				_transition("res://scenes/combat/Combat.tscn", "Campo de Batalha")
			)
		start_btn.text = "⚔  INICIAR COMBATE"
		start_btn.add_theme_font_size_override("font_size", 15)
		start_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80))
		start_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.90))
		var cta_n := StyleBoxFlat.new()
		cta_n.bg_color = Color(0.42, 0.27, 0.10, 0.92)
		cta_n.border_color = Color(1.0, 0.86, 0.44, 0.98)
		cta_n.set_border_width_all(2)
		cta_n.set_corner_radius_all(9)
		cta_n.shadow_color = Color(0.98, 0.76, 0.28, 0.36)
		cta_n.shadow_size = 8
		var cta_h := cta_n.duplicate() as StyleBoxFlat
		cta_h.bg_color = Color(0.54, 0.36, 0.14, 0.96)
		cta_h.border_color = Color(1.0, 0.94, 0.64, 1.0)
		start_btn.add_theme_stylebox_override("normal", cta_n)
		start_btn.add_theme_stylebox_override("hover", cta_h)
		start_btn.add_theme_stylebox_override("pressed", cta_n)

		# Estiliza o painel inferior de seleção de classe em VIDRO AR-GLASSES HOLOGRÁFICO (zero caixa opaca!)
		var p_node: Node = start_btn.get_parent()
		while p_node != null and not (p_node is Panel or p_node is PanelContainer):
			p_node = p_node.get_parent()
		if p_node is Control:
			var pc := p_node as Control
			pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			if not pc.has_node("V21BottomARGlass"):
				var ar_bg := ColorRect.new()
				ar_bg.name = "V21BottomARGlass"
				ar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
				ar_bg.offset_left = -8.0; ar_bg.offset_top = -6.0
				ar_bg.offset_right = 8.0; ar_bg.offset_bottom = 6.0
				ar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var bmat := make_ar_holo_material(Color(0.04, 0.09, 0.18, 0.24), Color(0.46, 0.94, 1.0, 0.94), Color(1.0, 0.86, 0.44, 0.96), 0.06, 0.008, 0.0)
				if bmat != null:
					ar_bg.material = bmat
				else:
					ar_bg.color = Color(0.04, 0.09, 0.18, 0.34)
				pc.add_child(ar_bg)
				pc.move_child(ar_bg, 0)
			# Estiliza botões internos (<, >, Voltar) em vidro AR translúcido nítido
			for cb in pc.find_children("*", "Button", true, false):
				var btn_c := cb as Button
				if btn_c == null or btn_c == start_btn:
					continue
				var b_n := StyleBoxFlat.new()
				b_n.bg_color = Color(0.06, 0.12, 0.22, 0.46)
				b_n.border_color = Color(0.46, 0.92, 0.98, 0.78)
				b_n.set_border_width_all(1)
				b_n.set_corner_radius_all(8)
				var b_h := b_n.duplicate() as StyleBoxFlat
				b_h.bg_color = Color(0.14, 0.26, 0.38, 0.72)
				b_h.border_color = Color(1.0, 0.88, 0.46, 0.98)
				btn_c.add_theme_stylebox_override("normal", b_n)
				btn_c.add_theme_stylebox_override("hover", b_h)
				btn_c.add_theme_stylebox_override("pressed", b_h)
				btn_c.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))

	var back_btn := lobby_scene.find_child("Back", true, false) as Button
	if back_btn == null:
		for n in lobby_scene.find_children("*", "Button", true, false):
			var b := n as Button
			if b != null and b.text.strip_edges() == "Voltar":
				back_btn = b
				break
	if back_btn != null and not back_btn.has_meta("v21_wired"):
		back_btn.set_meta("v21_wired", true)
		for conn in back_btn.pressed.get_connections():
			back_btn.pressed.disconnect(conn["callable"])
		back_btn.pressed.connect(func() -> void:
			_Sfx.play(self, "close")
			_transition("res://scenes/MainMenu.tscn", "Menu Principal")
		)


func _transition(path: String, dest_label: String = "") -> void:
	if has_node("/root/VisualAutoBoot"):
		var ab := get_node("/root/VisualAutoBoot")
		if ab.has_method("transition_to_scene"):
			ab.call("transition_to_scene", path, dest_label)
			return
	get_tree().change_scene_to_file(path)


func _build_top_ar_bar(parent: Control) -> void:
	var bar_wrap := Control.new()
	bar_wrap.name = "TopARBar"
	bar_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar_wrap.offset_left = 18.0; bar_wrap.offset_top = 10.0
	bar_wrap.offset_right = -18.0; bar_wrap.offset_bottom = 56.0
	parent.add_child(bar_wrap)

	var holo_bg := ColorRect.new()
	holo_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	holo_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hmat := make_ar_holo_material(Color(0.04, 0.09, 0.17, 0.26), Color(0.44, 0.94, 1.00, 0.95), Color(1.00, 0.86, 0.44, 0.96), 0.14, 0.022, 0.0)
	if hmat != null:
		holo_bg.material = hmat
	else:
		holo_bg.color = Color(0.05, 0.08, 0.16, 0.62)
	bar_wrap.add_child(holo_bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	bar_wrap.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	margin.add_child(hbox)

	var title := Label.new()
	title.text = "✦ SANTUÁRIO DO REFÚGIO"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	hbox.add_child(title)

	_hero_badge_lbl = Label.new()
	_hero_badge_lbl.text = "• Nv. 1 • Guerreiro"
	_hero_badge_lbl.add_theme_font_size_override("font_size", 13)
	_hero_badge_lbl.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	hbox.add_child(_hero_badge_lbl)

	# Pílula clicável da Fase Atual (integra o antigo StageBar sem vazar atrás da barra!)
	_stage_pill_btn = Button.new()
	_stage_pill_btn.name = "TopStagePill"
	_stage_pill_btn.text = "⚔ Fase 1 — Floresta ☆☆☆"
	_stage_pill_btn.tooltip_text = "Clique para abrir a Seleção de Fases"
	_stage_pill_btn.custom_minimum_size = Vector2(215, 30)
	_stage_pill_btn.add_theme_font_size_override("font_size", 12)
	_stage_pill_btn.add_theme_color_override("font_color", Color(0.76, 0.98, 1.0))
	var sp_n := StyleBoxFlat.new()
	sp_n.bg_color = Color(0.08, 0.16, 0.26, 0.62)
	sp_n.border_color = Color(0.46, 0.90, 0.98, 0.80)
	sp_n.set_border_width_all(1)
	sp_n.set_corner_radius_all(10)
	var sp_h := sp_n.duplicate() as StyleBoxFlat
	sp_h.bg_color = Color(0.14, 0.26, 0.38, 0.80)
	sp_h.border_color = Color(1.0, 0.88, 0.46, 0.96)
	_stage_pill_btn.add_theme_stylebox_override("normal", sp_n)
	_stage_pill_btn.add_theme_stylebox_override("hover", sp_h)
	_stage_pill_btn.add_theme_stylebox_override("pressed", sp_h)
	_stage_pill_btn.pressed.connect(func() -> void: toggle_window("stages"))
	hbox.add_child(_stage_pill_btn)

	# Pílula AR de Recompensa Diária (7 Dias)
	var daily_btn := Button.new()
	daily_btn.name = "TopDailyPill"
	daily_btn.text = "✦ Diário"
	daily_btn.tooltip_text = "Abrir Recompensa Diária de 7 Dias"
	daily_btn.custom_minimum_size = Vector2(92, 30)
	daily_btn.add_theme_font_size_override("font_size", 12)
	daily_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	var dp_n := StyleBoxFlat.new()
	dp_n.bg_color = Color(0.28, 0.18, 0.06, 0.52)
	dp_n.border_color = Color(1.0, 0.84, 0.36, 0.90)
	dp_n.set_border_width_all(1)
	dp_n.set_corner_radius_all(10)
	var dp_h := dp_n.duplicate() as StyleBoxFlat
	dp_h.bg_color = Color(0.42, 0.26, 0.10, 0.78)
	daily_btn.add_theme_stylebox_override("normal", dp_n)
	daily_btn.add_theme_stylebox_override("hover", dp_h)
	daily_btn.add_theme_stylebox_override("pressed", dp_h)
	daily_btn.pressed.connect(func() -> void: toggle_window("daily_login"))
	hbox.add_child(daily_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	var chips := [
		{"key": "ouro", "icon": "gold_coins", "col": Color(1.0, 0.88, 0.42)},
		{"key": "cristais", "icon": "gem_dragon", "col": Color(1.0, 0.58, 0.46)},
		{"key": "jade", "icon": "spirit_essence", "col": Color(0.48, 0.98, 0.94)},
	]
	for ch in chips:
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 5)
		hbox.add_child(chip)
		var ic := TextureRect.new()
		ic.texture = _Data.get_icon(String(ch["icon"]))
		ic.custom_minimum_size = Vector2(24, 24)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		chip.add_child(ic)
		var lbl := Label.new()
		lbl.text = "0"
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", ch["col"] as Color)
		chip.add_child(lbl)
		_currency_labels[String(ch["key"])] = lbl


func _build_floating_ar_medallions(parent: Control) -> void:
	# 6 Medalhões AR Primários em arco ao redor do Herói + 5 Medalhões AR Secundários no rodapé lateral (ZERO colisão!)
	var specs := [
		# Arco Esquerdo (Primários)
		{"id": "bag",          "label": "Mochila",          "icon": "menu_bag",          "pos": Vector2(  24, 134), "sz": 76.0, "phase": 0.0, "accent": Color(0.56, 0.92, 0.98), "gold": Color(0.98, 0.84, 0.42), "tip": "Abrir Mochila / Inventário"},
		{"id": "equipment",    "label": "Equipamentos",     "icon": "menu_equip",        "pos": Vector2(  16, 268), "sz": 76.0, "phase": 1.1, "accent": Color(0.46, 0.84, 1.00), "gold": Color(0.98, 0.84, 0.42), "tip": "Boneco de Equipamentos & Poder"},
		{"id": "shop",         "label": "Loja",             "icon": "menu_shop",         "pos": Vector2(  24, 402), "sz": 76.0, "phase": 2.2, "accent": Color(0.96, 0.82, 0.40), "gold": Color(0.54, 0.92, 0.98), "tip": "Mercador do Refúgio"},
		# Arco Direito (Primários)
		{"id": "forge",        "label": "Forja",            "icon": "menu_forge",        "pos": Vector2(1152, 134), "sz": 76.0, "phase": 0.7, "accent": Color(1.00, 0.66, 0.26), "gold": Color(1.00, 0.88, 0.46), "tip": "Forja do Ferreiro (Aprimoramento)"},
		{"id": "spirit_forge", "label": "Forja Espiritual", "icon": "menu_spirit_forge", "pos": Vector2(1160, 268), "sz": 76.0, "phase": 1.9, "accent": Color(0.46, 0.96, 0.98), "gold": Color(0.76, 0.46, 1.00), "tip": "Forja Espiritual Astral (Infusões)"},
		{"id": "missions",     "label": "Missões",          "icon": "menu_missions",     "pos": Vector2(1152, 402), "sz": 76.0, "phase": 3.1, "accent": Color(0.98, 0.84, 0.42), "gold": Color(0.52, 0.94, 0.96), "tip": "Missões Diárias & Contratos"},
		# Docagem AR Secundária Inferior Esquerda (sistemas unificados do Lobby base)
		{"id": "stages",       "label": "Fases",            "icon": "menu_stages",       "pos": Vector2(  24, 606), "sz": 62.0, "phase": 0.5, "accent": Color(0.46, 0.94, 0.98), "gold": Color(0.98, 0.84, 0.42), "tip": "Seleção de Fases & Modo Infinito"},
		{"id": "talents",      "label": "Talentos",         "icon": "menu_talents",      "pos": Vector2( 116, 606), "sz": 62.0, "phase": 1.5, "accent": Color(0.58, 0.86, 1.00), "gold": Color(0.98, 0.84, 0.42), "tip": "Árvore de Talentos da Classe"},
		# Docagem AR Secundária Inferior Direita
		{"id": "achievements", "label": "Conquistas",       "icon": "menu_achievements", "pos": Vector2( 972, 606), "sz": 62.0, "phase": 2.1, "accent": Color(1.00, 0.84, 0.36), "gold": Color(0.52, 0.94, 0.98), "tip": "Conquistas & Recompensas"},
		{"id": "stats",        "label": "Estatísticas",     "icon": "menu_stats",        "pos": Vector2(1066, 606), "sz": 62.0, "phase": 2.9, "accent": Color(0.54, 0.88, 1.00), "gold": Color(0.98, 0.84, 0.42), "tip": "Códice de Atributos & Carreira"},
		{"id": "settings",     "label": "Config.",          "icon": "menu_settings",     "pos": Vector2(1160, 606), "sz": 62.0, "phase": 3.7, "accent": Color(0.76, 0.86, 0.96), "gold": Color(0.98, 0.84, 0.42), "tip": "Opções de Gráficos, Áudio & Controles"},
	]

	for sp in specs:
		var sz: float = float(sp["sz"])
		var holder := VBoxContainer.new()
		holder.name = "FloatIcon_" + String(sp["id"])
		holder.position = sp["pos"] as Vector2
		holder.custom_minimum_size = Vector2(maxf(sz + 24.0, 88.0), sz + 26.0)
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
		holder.add_theme_constant_override("separation", 3)
		parent.add_child(holder)

		var accent: Color = sp["accent"] as Color
		var gold: Color = sp["gold"] as Color
		var btn_wrap := CenterContainer.new()
		holder.add_child(btn_wrap)

		var btn := Button.new()
		btn.name = "Btn_" + String(sp["id"])
		btn.custom_minimum_size = Vector2(sz, sz)
		btn.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
		btn.tooltip_text = String(sp["tip"])
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		# Fundo holográfico translúcido (AR Glass!) em vez de caixa opaca
		var holo_plate := ColorRect.new()
		holo_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
		holo_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m_mat := make_ar_holo_material(Color(0.04, 0.09, 0.18, 0.28), accent, gold, 0.16, 0.026, 0.0)
		if m_mat != null:
			holo_plate.material = m_mat
		else:
			holo_plate.color = Color(0.05, 0.09, 0.18, 0.54)
		btn.add_child(holo_plate)

		var empty_sb := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", empty_sb)
		btn.add_theme_stylebox_override("pressed", empty_sb)
		btn.add_theme_stylebox_override("focus", empty_sb)

		var ic := TextureRect.new()
		ic.texture = _Data.get_icon(String(sp["icon"]))
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		var pad := 9.0 if sz >= 70.0 else 7.0
		ic.offset_left = pad; ic.offset_top = pad; ic.offset_right = -pad; ic.offset_bottom = -pad
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ic)

		# Badge de notificação AR (Bolsa, Missões, Talentos, Conquistas)
		var wid := String(sp["id"])
		if wid in ["missions", "bag", "talents", "achievements"]:
			var badge := Label.new()
			badge.name = "Badge_" + wid
			badge.visible = false
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			badge.position = Vector2(sz - 22.0, -5.0)
			badge.custom_minimum_size = Vector2(24, 20)
			badge.add_theme_font_size_override("font_size", 11)
			badge.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Color(0.88, 0.24, 0.24, 0.96) if wid in ["missions", "achievements"] else Color(0.14, 0.44, 0.66, 0.95)
			bsb.border_color = Color(1.0, 0.90, 0.56, 0.96)
			bsb.set_border_width_all(1)
			bsb.set_corner_radius_all(10)
			badge.add_theme_stylebox_override("normal", bsb)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(badge)
			_badge_labels[wid] = badge

		btn_wrap.add_child(btn)

		# Etiqueta holográfica legível abaixo do medalhão
		var lbl := Label.new()
		lbl.text = String(sp["label"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12 if sz >= 70.0 else 11)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.10, 0.94))
		lbl.add_theme_constant_override("outline_size", 3)
		var lsb := StyleBoxFlat.new()
		lsb.bg_color = Color(0.04, 0.07, 0.14, 0.58)
		lsb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
		lsb.set_border_width_all(1)
		lsb.set_corner_radius_all(6)
		lsb.content_margin_left = 7.0; lsb.content_margin_right = 7.0
		lsb.content_margin_top = 1.0; lsb.content_margin_bottom = 1.0
		lbl.add_theme_stylebox_override("normal", lsb)
		holder.add_child(lbl)

		var entry := {
			"id": wid,
			"holder": holder,
			"btn": btn,
			"base_pos": sp["pos"] as Vector2,
			"phase": float(sp["phase"]),
			"hovered": false,
			"amp": 4.2 if sz >= 70.0 else 2.2,
		}
		_float_buttons.append(entry)

		btn.mouse_entered.connect(func() -> void:
			entry["hovered"] = true
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(1.12, 1.12), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func() -> void:
			entry["hovered"] = false
			var tw := btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_SINE)
		)
		btn.pressed.connect(func() -> void: toggle_window(wid))


func _build_toast_host(parent: Control) -> void:
	var wrap := Control.new()
	wrap.name = "ARToastHost"
	wrap.position = Vector2(440, 64)
	wrap.size = Vector2(400, 36)
	wrap.visible = false
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(wrap)
	_toast_panel = wrap

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := make_ar_holo_material(Color(0.05, 0.10, 0.18, 0.72), Color(0.46, 0.96, 0.94, 0.95), Color(1.0, 0.86, 0.44, 0.95), 0.28, 0.035)
	if mat != null:
		bg.material = mat
	else:
		bg.color = Color(0.05, 0.10, 0.18, 0.82)
	wrap.add_child(bg)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 11)
	_toast_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_toast_label.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	wrap.add_child(_toast_label)


func show_toast(msg: String, col: Color = Color(0.56, 0.98, 0.84)) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = msg
	_toast_label.add_theme_color_override("font_color", col)
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	_toast_panel.position.y = 54.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.16)
	_toast_tween.parallel().tween_property(_toast_panel, "position:y", 64.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(2.1)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.28)
	_toast_tween.tween_callback(func() -> void: _toast_panel.visible = false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		if _active_window_id != "":
			close_active_window()
			get_viewport().set_input_as_handled()


func toggle_window(window_id: String) -> void:
	if _active_window_id == window_id:
		close_active_window()
		return
	open_window(window_id)


func open_window(window_id: String) -> void:
	_Sfx.play(self, "open")
	# Mochila e Forja usam as cenas dedicadas (grid, tooltip, fusão e soquetes).
	if window_id == "bag" or window_id == "forge":
		var flow := get_node_or_null("/root/GameFlow")
		if flow != null and flow.has_method("open_daily_from"):
			flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
		var path := "res://scenes/ui/Bag.tscn" if window_id == "bag" else "res://scenes/forge/Forge.tscn"
		_transition(path, "Mochila" if window_id == "bag" else "Forja")
		return
	_active_window_id = window_id
	if _windows_controller != null and _windows_controller.has_method("open_window"):
		_windows_controller.call("open_window", window_id)
	refresh_currencies()


func close_active_window() -> void:
	_Sfx.play(self, "close")
	_active_window_id = ""
	if _windows_controller != null and _windows_controller.has_method("close_all"):
		_windows_controller.call("close_all")


func refresh_currencies() -> void:
	if not has_node("/root/SaveManager"):
		return
	var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
	_set_currency_lbl("ouro", int(sd.get("ouro", 0)))
	_set_currency_lbl("cristais", int(sd.get("cristais", 0)))
	_set_currency_lbl("jade", int(sd.get("jade", 0)))
	_sync_hero_and_stage()
	_refresh_badges(sd)


func _sync_hero_and_stage() -> void:
	if _hero_badge_lbl != null and has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
		var lvl := int(sd.get("nivel", 1))
		var cls_key := String(sd.get("classe", "warrior")).to_lower()
		var par := get_parent()
		if par != null:
			for n in par.find_children("*", "Label", true, false):
				var lb := n as Label
				if lb != null and lb.name == "ClassLabel" and lb.text.strip_edges() != "":
					var t := lb.text.strip_edges().to_lower()
					if "arque" in t: cls_key = "archer"
					elif "ninj" in t: cls_key = "ninja"
					elif "tao" in t: cls_key = "taoist"
					elif "troj" in t or "troi" in t: cls_key = "trojan"
					elif "guerr" in t: cls_key = "warrior"
					break
		var pt_names := {"warrior": "Guerreiro", "archer": "Arqueiro", "ninja": "Ninja", "taoist": "Taoísta", "trojan": "Troiano"}
		var cname := String(pt_names.get(cls_key, cls_key.capitalize()))
		_hero_badge_lbl.text = "• Nv. %d • %s" % [lvl, cname]
		_last_cls_shown = cls_key

	if _stage_pill_btn != null:
		var flow := get_node_or_null("/root/GameFlow")
		var st := 1
		var stars := 0
		var sname := "Fase 1 — Floresta"
		if flow != null:
			if flow.has_method("current_stage"):
				st = int(flow.call("current_stage"))
			if flow.has_method("stage_name"):
				sname = String(flow.call("stage_name", st))
			if flow.has_method("get_stage_progress"):
				var pr: Dictionary = flow.call("get_stage_progress", st)
				stars = int(pr.get("estrelas", 0))
		var star_txt := ""
		for i in range(3):
			star_txt += "★" if i < stars else "☆"
		_stage_pill_btn.text = "⚔ %s %s" % [sname, star_txt]


func _refresh_badges(sd: Dictionary) -> void:
	if _badge_labels.has("bag"):
		var b_bag: Label = _badge_labels["bag"] as Label
		var cnt: int = (sd.get("inv", []) as Array).size()
		b_bag.text = "99+" if cnt > 99 else str(cnt)
		b_bag.visible = cnt > 0
	if _badge_labels.has("missions"):
		var b_mis: Label = _badge_labels["missions"] as Label
		var ready_cnt := 0
		if _windows_controller != null:
			var pms = _windows_controller.get("_placeholder_missions_state")
			if pms is Array:
				for m in pms:
					if int(m.get("progresso", 0)) >= int(m.get("alvo", 1)) and not bool(m.get("resgatada", false)):
						ready_cnt += 1
		b_mis.text = str(ready_cnt)
		b_mis.visible = ready_cnt > 0
	if _badge_labels.has("talents"):
		var b_tal: Label = _badge_labels["talents"] as Label
		var pts := 0
		var tal_node := get_node_or_null("/root/Talents")
		if tal_node != null and tal_node.has_method("available_points"):
			pts = int(tal_node.call("available_points", _last_cls_shown))
		b_tal.text = str(pts)
		b_tal.visible = pts > 0
	if _badge_labels.has("achievements"):
		var b_ach: Label = _badge_labels["achievements"] as Label
		var unl := 0
		var ach_node := get_node_or_null("/root/Achievements")
		if ach_node != null and ach_node.has_method("get_all"):
			for a in (ach_node.call("get_all") as Array):
				if bool(a.get("desbloqueada", false)) and not bool(a.get("coletada", false)):
					unl += 1
		b_ach.text = str(unl)
		b_ach.visible = unl > 0


func _set_currency_lbl(key: String, val: int) -> void:
	if not _currency_labels.has(key):
		return
	var lbl: Label = _currency_labels[key] as Label
	var s := str(val)
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		if c > 0 and c % 3 == 0:
			out = "." + out
		out = s[i] + out
		c += 1
	lbl.text = out


func _process(delta: float) -> void:
	_time += delta
	_sync_acc += delta
	if _sync_acc >= 0.30:
		_sync_acc = 0.0
		_sync_hero_and_stage()
		if get_parent() != null:
			_hide_legacy_lobby_overlays(get_parent())

	# Parallax holográfico sutil acompanhando o ponteiro do mouse
	var vp := get_viewport()
	if vp != null:
		var mpos := vp.get_mouse_position()
		var norm := (mpos / Vector2(1280.0, 720.0) - Vector2(0.5, 0.5)) * 2.0
		var target := norm * Vector2(-5.5, -3.5)
		_parallax_offset = _parallax_offset.lerp(target, minf(delta * 5.0, 1.0))

	for entry in _float_buttons:
		var holder: Control = entry["holder"] as Control
		if holder == null or not is_instance_valid(holder):
			continue
		var base_p: Vector2 = entry["base_pos"] as Vector2
		var phase: float = float(entry["phase"])
		var amp: float = float(entry["amp"])
		var bob_y := sin(_time * 2.0 + phase) * amp
		holder.position = base_p + Vector2(_parallax_offset.x * 0.55, bob_y + _parallax_offset.y * 0.55)
		var is_active := (_active_window_id == String(entry["id"]))
		holder.modulate = Color(1.16, 1.14, 1.06, 1.0) if is_active else Color(1.0, 1.0, 1.0, 0.94 if _active_window_id == "" else 0.72)

	if _windows_controller != null and _windows_controller.has_method("set_parallax_offset"):
		_windows_controller.call("set_parallax_offset", _parallax_offset)

func _layout_medallions() -> void:
	if _root_ctrl == null or not is_instance_valid(_root_ctrl):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		vp = Vector2(1280, 720)
	var w := vp.x
	var h := vp.y
	# Coordenadas responsivas em função do viewport (funciona limpo em 1280x720, 1600x900 e 1920x1080!)
	var left_x := 18.0
	var right_x := w - 122.0
	var row1_y := h * 0.175
	var row2_y := h * 0.365
	var row3_y := h * 0.555
	var dock_y := h - 102.0
	var pos_map := {
		"bag":          Vector2(left_x + 4.0, row1_y),
		"equipment":    Vector2(left_x,       row2_y),
		"shop":         Vector2(left_x + 4.0, row3_y),
		"forge":        Vector2(right_x - 4.0, row1_y),
		"spirit_forge": Vector2(right_x,       row2_y),
		"missions":     Vector2(right_x - 4.0, row3_y),
		"stages":       Vector2(18.0,          dock_y),
		"talents":      Vector2(114.0,         dock_y),
		"achievements": Vector2(w - 306.0,     dock_y),
		"stats":        Vector2(w - 210.0,     dock_y),
		"settings":     Vector2(w - 114.0,     dock_y),
	}
	for fb in _float_buttons:
		var wid := String(fb["id"])
		if pos_map.has(wid):
			var p: Vector2 = pos_map[wid]
			fb["base_pos"] = p
			var holder: Control = fb["holder"]
			if holder != null and is_instance_valid(holder):
				holder.position = p
	# Reposiciona também janela ativa caso o viewport tenha mudado
	if _windows_controller != null and _windows_controller.has_method("relayout_active"):
		_windows_controller.call("relayout_active")
