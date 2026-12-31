class_name VisualCombatResults
extends Node

# ============================================================================
# Último Refúgio 3D — Tela de Resultado de Combate (Vitória & Derrota) (v21)
# - Acoplada não-destrutivamente à Combat.tscn via VisualAutoBoot.
# - Exibe banner Vitória (ouro + 3 estrelas) ou Derrota (carmesim-violeta),
#   resumo da partida (Onda, Inimigos, Combo, Ouro, XP, Recompensas com ícones)
#   e botões "Jogar Novamente" / "Voltar ao Lobby".
# ============================================================================

const _Data := preload("res://scripts/visual/VisualPlaceholderData.gd")
const _Ornaments := preload("res://scripts/visual/VisualUIOrnaments.gd")
const _Sfx := preload("res://scripts/visual/VisualUISound.gd")

var _layer: CanvasLayer = null
var _root: Control = null
var _shown: bool = false


static func attach_to(combat_scene: Node) -> Node:
	if combat_scene == null or combat_scene.has_node("VisualCombatResultsController"):
		return null
	var sc: Script = load("res://scripts/visual/VisualCombatResults.gd") as Script
	var ctrl: Node = sc.new()
	ctrl.name = "VisualCombatResultsController"
	ctrl.process_mode = Node.PROCESS_MODE_ALWAYS
	combat_scene.add_child(ctrl)
	return ctrl


func _process(_delta: float) -> void:
	if _shown or get_parent() == null:
		return
	# Detecta automaticamente se a tela Victory base ficou visível para substitui-la visualmente
	var base_v := get_parent().find_child("Victory", true, false)
	if base_v is CanvasItem and (base_v as CanvasItem).visible:
		(base_v as CanvasItem).visible = false
		show_result(true, _collect_run_summary())


func _collect_run_summary() -> Dictionary:
	var flow := get_node_or_null("/root/GameFlow")
	var wave := 5
	var kills := 32
	var combo := 14
	var gold := 280
	var xp := 190
	var stars := 3
	if flow != null:
		if flow.get("wave_reached") != null: wave = maxi(1, int(flow.get("wave_reached")))
		if flow.get("kills") != null: kills = int(flow.get("kills"))
		if flow.get("max_combo_run") != null: combo = int(flow.get("max_combo_run"))
	return {
		"onda": wave,
		"inimigos": kills,
		"combo": combo,
		"ouro": gold,
		"xp": xp,
		"cristais": 6,
		"estrelas": stars,
	}


func show_result(is_victory: bool, summary: Dictionary = {}) -> void:
	_shown = true
	if summary.is_empty():
		summary = _collect_run_summary()
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()

	_Sfx.play(self, "reward" if is_victory else "close")
	get_tree().paused = true

	_layer = CanvasLayer.new()
	_layer.name = "VisualCombatResultsLayer"
	_layer.layer = 70
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_parent().add_child(_layer)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.04, 0.10, 0.72) if is_victory else Color(0.10, 0.02, 0.06, 0.78)
	_root.add_child(bg)

	var accent := Color(1.0, 0.84, 0.36, 0.98) if is_victory else Color(0.96, 0.36, 0.42, 0.95)
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -270.0; card.offset_top = -225.0
	card.offset_right = 270.0; card.offset_bottom = 225.0
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.06, 0.06, 0.15, 0.94) if is_victory else Color(0.12, 0.04, 0.09, 0.94)
	csb.border_color = accent
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(16)
	csb.content_margin_left = 26; csb.content_margin_right = 26
	csb.content_margin_top = 20; csb.content_margin_bottom = 20
	csb.shadow_color = Color(0.0, 0.0, 0.0, 0.75)
	csb.shadow_size = 24
	card.add_theme_stylebox_override("panel", csb)
	card.add_child(_Ornaments.CornerFiligreeControl.new(accent, 14.0))
	_root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	# Cabeçalho Vitória / Derrota
	var title := Label.new()
	title.text = "✦  VITÓRIA!  ✦" if is_victory else "✦  DERROTA  ✦"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48) if is_victory else Color(1.0, 0.46, 0.50))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.08, 0.96))
	title.add_theme_constant_override("outline_size", 6)
	vb.add_child(title)

	var sub := Label.new()
	if is_victory:
		var stars := clampi(int(summary.get("estrelas", 3)), 1, 3)
		var st := ""
		for i in range(3):
			st += "★ " if i < stars else "☆ "
		sub.text = st.strip_edges() + "  •  Fase Concluída!"
		sub.add_theme_font_size_override("font_size", 22)
		sub.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	else:
		sub.text = "O herói caiu na Onda %d — mas o Santuário aguarda seu retorno." % int(summary.get("onda", 1))
		sub.add_theme_font_size_override("font_size", 14)
		sub.add_theme_color_override("font_color", Color(0.92, 0.78, 0.82))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	# Resumo da Partida (3 métricas)
	var m_panel := PanelContainer.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.04, 0.06, 0.14, 0.78)
	msb.border_color = Color(accent.r, accent.g, accent.b, 0.45)
	msb.set_border_width_all(1)
	msb.set_corner_radius_all(10)
	msb.content_margin_left = 14; msb.content_margin_right = 14; msb.content_margin_top = 10; msb.content_margin_bottom = 10
	m_panel.add_theme_stylebox_override("panel", msb)
	vb.add_child(m_panel)

	var m_row := HBoxContainer.new()
	m_row.alignment = BoxContainer.ALIGNMENT_CENTER
	m_row.add_theme_constant_override("separation", 28)
	m_panel.add_child(m_row)

	for pair in [
		["ONDA", str(int(summary.get("onda", 1)))],
		["INIMIGOS", str(int(summary.get("inimigos", 0)))],
		["MAIOR COMBO", "x%d" % int(summary.get("combo", 0))],
	]:
		var mv := VBoxContainer.new()
		mv.alignment = BoxContainer.ALIGNMENT_CENTER
		m_row.add_child(mv)
		var kl := Label.new()
		kl.text = String(pair[0])
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kl.add_theme_font_size_override("font_size", 11)
		kl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
		mv.add_child(kl)
		var vl := Label.new()
		vl.text = String(pair[1])
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vl.add_theme_font_size_override("font_size", 20)
		vl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
		mv.add_child(vl)

	# Recompensas Obtidas com Ícones Painterly
	var rl_hdr := Label.new()
	rl_hdr.text = "RECOMPENSAS DA BATALHA" if is_victory else "ESPÓLIOS RECUPERADOS"
	rl_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl_hdr.add_theme_font_size_override("font_size", 12)
	rl_hdr.add_theme_color_override("font_color", Color(0.74, 0.94, 1.0))
	vb.add_child(rl_hdr)

	var rew_row := HBoxContainer.new()
	rew_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rew_row.add_theme_constant_override("separation", 14)
	vb.add_child(rew_row)

	var rews := [
		["gold_coins", "+%d Ouro" % int(summary.get("ouro", 120)), Color(1.0, 0.86, 0.36)],
		["spirit_essence", "+%d XP" % int(summary.get("xp", 95)), Color(0.50, 0.96, 0.96)],
		["gem_dragon", "+%d Cristais" % int(summary.get("cristais", 3)), Color(1.0, 0.56, 0.44)],
	]
	if is_victory:
		rews.append(["ore_stone", "+2 Pedra +1", Color(0.46, 0.76, 1.0)])
	for rw in rews:
		var rcard := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.08, 0.09, 0.20, 0.88)
		rsb.border_color = rw[2] as Color
		rsb.set_border_width_all(1)
		rsb.set_corner_radius_all(8)
		rsb.content_margin_left = 8; rsb.content_margin_right = 8; rsb.content_margin_top = 6; rsb.content_margin_bottom = 6
		rcard.add_theme_stylebox_override("panel", rsb)
		rew_row.add_child(rcard)
		var rv := VBoxContainer.new()
		rv.alignment = BoxContainer.ALIGNMENT_CENTER
		rv.add_theme_constant_override("separation", 3)
		rcard.add_child(rv)
		var ic := TextureRect.new()
		ic.texture = _Data.get_icon(String(rw[0]))
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rv.add_child(ic)
		var lb := Label.new()
		lb.text = String(rw[1])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 11)
		lb.add_theme_color_override("font_color", rw[2] as Color)
		rv.add_child(lb)

	# Botões de ação
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var make_cta := func(txt: String, prim: bool) -> Button:
		var b := Button.new()
		b.text = txt
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80) if prim else Color(0.92, 0.94, 0.98))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.40, 0.26, 0.10, 0.96) if prim else Color(0.10, 0.10, 0.22, 0.92)
		sb.border_color = Color(1.0, 0.86, 0.44, 1.0) if prim else Color(0.68, 0.60, 0.36, 0.82)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(9)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		return b

	var retry_btn: Button = make_cta.call("↻  JOGAR NOVAMENTE" if is_victory else "↻  TENTAR NOVAMENTE", false)
	retry_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		_go("res://scenes/combat/Combat.tscn", "Campo de Batalha")
	)
	btn_row.add_child(retry_btn)

	var lobby_btn: Button = make_cta.call("↩  VOLTAR AO LOBBY", true)
	lobby_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		_go("res://scenes/lobby/Lobby.tscn", "Santuário do Refúgio")
	)
	btn_row.add_child(lobby_btn)


func hide_result() -> void:
	_shown = false
	get_tree().paused = false
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
		_layer = null


func _go(path: String, title_hint: String) -> void:
	if has_node("/root/VisualAutoBoot"):
		get_node("/root/VisualAutoBoot").call("transition_to_scene", path, title_hint)
	else:
		get_tree().change_scene_to_file(path)
