extends CanvasLayer
const _NumFmt := preload("res://scripts/core/NumberFormat.gd")
const _Diag := preload("res://scripts/core/DiagnosticService.gd")
# CombatDirector — HUD e fluxo completo do combate:
#   - painel de status (vida/escudo, mana, nível/XP, ouro, onda, fase, combo, ATK/DEF/CRIT, esquiva)
#   - ícones/pílulas de buffs ativos com timer
#   - barra de vida do chefe no topo (com nome e aviso de FÚRIA)
#   - contador de combo + multiplicador + barra de tempo
#   - poções (Q vida, E mana, Enter vida) com contagem, recarga e avisos
#   - popup de recompensa entre ondas / Baú do Chefe (ouro, XP, materiais, item, poção)
#   - popup de subir de nível e toast de conquista desbloqueada
#   - textos flutuantes de ouro
#   - menu de pausa (Esc): Continuar / Voltar ao lobby
#   - tela de resultados (vitória / derrota / encerrado) com estrelas e desbloqueio de fase

const LOBBY := "res://scenes/lobby/Lobby.tscn"
const HP_PER_LEVEL := 6.0
const ATK_PER_LEVEL := 1.0

var finished: bool = false
var _tutorial_layer: Control
var _result: String = ""

var _ui_root: Control
var _status: PanelContainer
var _hp_bar: ProgressBar
var _hp_label: Label
var _mana_bar: ProgressBar
var _mana_label: Label
var _xp_bar: ProgressBar
var _info: Label
var _low_hp_overlay: ColorRect = null
var _low_hp_t: float = 0.0
var _stats_line: Label
var _buffs_row: HBoxContainer
var _boss_panel: PanelContainer
var _boss_label: Label
var _boss_bar: ProgressBar
var _combo_box: VBoxContainer
var _combo_label: Label
var _combo_bar: ProgressBar
var _potions: Label
var _potion_msg: Label
var _potion_msg_timer: float = 0.0
var _wave_popup: PanelContainer
var _wave_popup_label: Label
var _wave_popup_timer: float = 0.0
var _level_popup: PanelContainer
var _level_popup_label: Label
var _level_popup_timer: float = 0.0
var _ach_popup: PanelContainer
var _ach_popup_label: Label
var _ach_popup_timer: float = 0.0
var _popup_queue: Array[Dictionary] = []
var _active_popup_kind: String = ""
var _active_popup_timer: float = 0.0
var _float_box: VBoxContainer
var _pause: Control
var _results: Control
var _results_label: Label
var _results_title: Label

var _connections: Array = []
var _last_gold: int = -1


func _ready() -> void:
	add_to_group("combat_director")
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_status()
	_build_boss_bar()
	_build_combo()
	_build_potions()
	_build_popups()
	_build_tutorial_overlay()
	_build_pause()
	_build_results()
	_connect_signals()
	call_deferred("_record_combat_diagnostic")
	call_deferred("_apply_level_stats")
	call_deferred("_record_unlocks")


func _exit_tree() -> void:
	for c in _connections:
		var sig: Signal = c[0]
		var cb: Callable = c[1]
		if sig.is_connected(cb):
			sig.disconnect(cb)
	_connections.clear()
	if get_tree() and get_tree().paused and not finished:
		get_tree().paused = false


func _connect(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)
		_connections.append([sig, cb])


func _connect_signals() -> void:
	var combo := get_node_or_null("/root/Combo")
	if combo and combo.has_signal("combo_changed"):
		_connect(combo.combo_changed, _on_combo_changed)
	var prog := get_node_or_null("/root/Progression")
	if prog and prog.has_signal("leveled_up"):
		_connect(prog.leveled_up, _on_leveled_up)
	var cons := get_node_or_null("/root/Consumables")
	if cons:
		if cons.has_signal("potion_used"):
			_connect(cons.potion_used, _on_potion_used)
		if cons.has_signal("potion_failed"):
			_connect(cons.potion_failed, _on_potion_failed)
	var ach := get_node_or_null("/root/Achievements")
	if ach and ach.has_signal("achievement_unlocked"):
		_connect(ach.achievement_unlocked, _on_achievement_unlocked)
	call_deferred("_connect_waves")


func _connect_waves() -> void:
	if not is_inside_tree():
		return
	for w in get_tree().get_nodes_in_group("wave_manager"):
		if w.has_signal("wave_reward"):
			_connect(w.wave_reward, _on_wave_reward)
		if w.has_signal("affix_changed"):
			_connect(w.affix_changed, _on_affix_changed)


func _on_affix_changed(affix: Dictionary) -> void:
	if affix.is_empty() or finished:
		return
	enqueue_popup("wave", "Afixo do Infinito: %s\n%s" % [str(affix.get("nome", "")), str(affix.get("desc", ""))], 2.2)


# ---------------------------------------------------------------- construção

func _panel_style(border: Color = Color(0.55, 0.45, 0.25, 0.9)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.09, 0.84)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	return sb


func _make_panel(node_name: String, border: Color = Color(0.55, 0.45, 0.25, 0.9)) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = node_name
	p.add_theme_stylebox_override("panel", _panel_style(border))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _bar(color: Color, height: float = 16.0, width: float = 220.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(width, height)
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.15, 0.18, 0.9)
	bg.set_corner_radius_all(3)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	return b


func _label(text: String = "", size: int = 14) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _ui() -> Control:
	if _ui_root == null:
		_ui_root = Control.new()
		_ui_root.name = "Root"
		_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_ui_root)
	return _ui_root


func _build_status() -> void:
	_status = _make_panel("StatusPanel")
	_status.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_status.anchor_top = 1.0
	_status.anchor_bottom = 1.0
	_status.offset_left = 12.0
	_status.offset_right = 285.0
	_status.offset_top = -235.0
	_status.offset_bottom = -12.0
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ui().add_child(_status)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	_status.add_child(box)
	_info = _label("", 13)
	box.add_child(_info)
	_hp_bar = _bar(Color(0.75, 0.18, 0.18))
	box.add_child(_hp_bar)
	_hp_label = _label("", 12)
	_hp_bar.add_child(_hp_label)
	_mana_bar = _bar(Color(0.2, 0.4, 0.85))
	box.add_child(_mana_bar)
	_mana_label = _label("", 12)
	_mana_bar.add_child(_mana_label)
	_xp_bar = _bar(Color(0.85, 0.7, 0.25), 8.0)
	box.add_child(_xp_bar)
	_stats_line = _label("", 12)
	_stats_line.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92))
	box.add_child(_stats_line)
	_buffs_row = HBoxContainer.new()
	_buffs_row.name = "BuffsRow"
	_buffs_row.add_theme_constant_override("separation", 4)
	box.add_child(_buffs_row)


func _build_boss_bar() -> void:
	_boss_panel = _make_panel("BossBarPanel", Color(0.9, 0.25, 0.25, 0.95))
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -200.0
	_boss_panel.offset_right = 200.0
	_boss_panel.offset_top = 74.0
	_boss_panel.offset_bottom = 128.0
	_boss_panel.visible = false
	_ui().add_child(_boss_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(box)
	_boss_label = _label("", 15)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.35))
	box.add_child(_boss_label)
	_boss_bar = _bar(Color(0.85, 0.15, 0.2), 14.0, 360.0)
	box.add_child(_boss_bar)


func _build_combo() -> void:
	var panel := _make_panel("ComboPanel")
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -120.0
	panel.offset_right = 120.0
	panel.offset_top = 10.0
	panel.offset_bottom = 66.0
	_ui().add_child(panel)
	_combo_box = VBoxContainer.new()
	panel.add_child(_combo_box)
	_combo_label = _label("", 20)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_box.add_child(_combo_label)
	_combo_bar = _bar(Color(0.95, 0.55, 0.15), 6.0, 200.0)
	_combo_box.add_child(_combo_bar)
	panel.visible = false
	_combo_box.set_meta("panel", panel)


func _build_potions() -> void:
	var panel := _make_panel("PotionPanel")
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -265.0
	panel.offset_right = -12.0
	panel.offset_top = -110.0
	panel.offset_bottom = -12.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ui().add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_potions = _label("", 13)
	box.add_child(_potions)
	_potion_msg = _label("", 12)
	box.add_child(_potion_msg)


func _center_popup(node_name: String, top: float, border: Color = Color(0.55, 0.45, 0.25, 0.9)) -> Array:
	var p := _make_panel(node_name, border)
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -210.0
	p.offset_right = 210.0
	p.offset_top = top
	p.offset_bottom = top + 96.0
	p.visible = false
	_ui().add_child(p)
	var l := _label("", 15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return [p, l]


func _build_popups() -> void:
	var a := _center_popup("WaveRewardPopup", 132.0, Color(0.95, 0.8, 0.3))
	_wave_popup = a[0]
	_wave_popup_label = a[1]
	var b := _center_popup("LevelUpPopup", 132.0, Color(0.45, 0.9, 1.0))
	_level_popup = b[0]
	_level_popup_label = b[1]
	var c := _center_popup("AchievementPopup", 132.0, Color(1.0, 0.85, 0.25))
	_ach_popup = c[0]
	_ach_popup_label = c[1]

	_float_box = VBoxContainer.new()
	_float_box.name = "LootFeed"
	_float_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_float_box.anchor_left = 1.0
	_float_box.anchor_right = 1.0
	_float_box.anchor_top = 0.5
	_float_box.anchor_bottom = 0.5
	_float_box.offset_left = -260.0
	_float_box.offset_right = -12.0
	_float_box.offset_top = -40.0
	_float_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_float_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui().add_child(_float_box)


func _build_pause() -> void:
	_pause = Control.new()
	_pause.name = "PauseMenu"
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause.visible = false
	_ui().add_child(_pause)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(bg)
	var panel := _make_panel("Panel")
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -150.0
	panel.offset_right = 150.0
	panel.offset_top = -110.0
	panel.offset_bottom = 110.0
	_pause.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var t := _label("Pausado", 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var resume := Button.new()
	resume.name = "Resume"
	resume.text = "Continuar"
	resume.custom_minimum_size = Vector2(0, 40)
	resume.pressed.connect(resume_game)
	box.add_child(resume)
	var lobby := Button.new()
	lobby.name = "Lobby"
	lobby.text = "Voltar ao lobby"
	lobby.custom_minimum_size = Vector2(0, 40)
	lobby.pressed.connect(func(): finish("encerrado"))
	box.add_child(lobby)
	var hint := _label("Esc: continuar · Espaço: esquiva", 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


func _build_tutorial_overlay() -> void:
	_tutorial_layer = ColorRect.new()
	_tutorial_layer.name = "TutorialOverlay"
	_tutorial_layer.color = Color(0.0, 0.0, 0.0, 0.72)
	_tutorial_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tutorial_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_tutorial_layer.visible = false
	# Acima do HUD, mas abaixo da Pausa e dos Resultados (criados depois).
	_ui().add_child(_tutorial_layer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tutorial_layer.add_child(center)

	var box := _make_panel("TutorialBox", Color(0.92, 0.76, 0.35, 0.96))
	box.custom_minimum_size = Vector2(520, 0)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	var title := _label("GUIA RÁPIDO DE COMBATE", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	vb.add_child(title)

	var body := _label(
		"• Movimento: WASD ou Setas\n"
		+ "• Ataque Básico: [1] ou Clique\n"
		+ "• Habilidades da Classe: [2], [3], [4]\n"
		+ "• Esquiva (invulnerável): Espaço ou Shift\n"
		+ "• Poções: [Q] Vida  |  [E] Mana\n"
		+ "• Pausar: ESC\n\n"
		+ "Dica: Derrote ondas e chefes para ganhar ouro, XP, itens e materiais de forja!",
		15
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(body)

	var btn := Button.new()
	btn.name = "BtnFecharTutorial"
	btn.text = "Entendi — Vamos Lutar!"
	btn.custom_minimum_size = Vector2(240, 42)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(dismiss_tutorial)
	vb.add_child(btn)

	var s := get_node_or_null("/root/SaveManager")
	if s != null and not bool(s.save_data.get("tutorial_visto", false)):
		_tutorial_layer.visible = true


func dismiss_tutorial() -> void:
	if _tutorial_layer != null:
		_tutorial_layer.visible = false
	var s := get_node_or_null("/root/SaveManager")
	if s != null:
		s.save_data["tutorial_visto"] = true
		s.store()


func _build_results() -> void:
	_results = Control.new()
	_results.name = "ResultsScreen"
	_results.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results.process_mode = Node.PROCESS_MODE_ALWAYS
	_results.visible = false
	_ui().add_child(_results)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results.add_child(bg)
	var panel := _make_panel("Panel")
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var rcenter := CenterContainer.new()
	rcenter.name = "ResultsCenter"
	rcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	rcenter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_results.add_child(rcenter)
	panel.custom_minimum_size = Vector2(450, 0)
	rcenter.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_results_title = _label("", 30)
	_results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_results_title)
	_results_label = _label("", 16)
	_results_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_results_label)
	var back := Button.new()
	back.name = "BackToLobby"
	back.text = "Voltar ao lobby"
	back.custom_minimum_size = Vector2(0, 42)
	back.pressed.connect(return_to_lobby)
	box.add_child(back)


# ---------------------------------------------------------------- pausa / fim

func _unhandled_input(event: InputEvent) -> void:
	var pad_start: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	if event.is_action_pressed("ui_cancel") or pad_start:
		if finished:
			return
		if _pause.visible:
			resume_game()
		else:
			pause_game()
		get_viewport().set_input_as_handled()


func pause_game() -> void:
	if finished:
		return
	if _tutorial_layer != null:
		_tutorial_layer.modulate.a = 0.0
	_set_popups_alpha(0.0)
	_pause.visible = true
	get_tree().paused = true
	var cont := _pause.find_child("Continue", true, false) as Button
	if cont != null:
		cont.grab_focus()


func resume_game() -> void:
	if _tutorial_layer != null:
		_tutorial_layer.modulate.a = 1.0
	_set_popups_alpha(1.0)
	_pause.visible = false
	get_tree().paused = false


func is_paused() -> bool:
	return _pause != null and _pause.visible


func _stars_str(n: int) -> String:
	var s := ""
	for i in 3:
		s += "★" if i < n else "☆"
	return s


func finish(result: String) -> void:
	if finished:
		return
	finished = true
	_result = result
	_pause.visible = false
	if _tutorial_layer: _tutorial_layer.visible = false
	_popup_queue.clear()
	_active_popup_kind = ""
	_active_popup_timer = 0.0
	if _ach_popup: _ach_popup.visible = false
	if _wave_popup: _wave_popup.visible = false
	if _level_popup: _level_popup.visible = false
	get_tree().paused = false
	var stats := {}
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("finish_combat"):
		stats = flow.finish_combat(result)
	var save := get_node_or_null("/root/SaveManager")
	if save:
		save.store()
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("victory" if result == "vitoria" else "defeat")
	var endless_now := bool(flow and flow.endless_mode)
	match result:
		"vitoria":
			_results_title.text = "Vitória!"
			_results_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		"derrota":
			_results_title.text = "Fim da Jornada" if endless_now else "Derrota"
			_results_title.add_theme_color_override("font_color", Color(0.95, 0.35, 0.3))
		_:
			_results_title.text = "Combate encerrado"
	var is_endless_run := bool(flow and flow.endless_mode)
	var header_line := ("Modo Infinito · %d afixos superados" % maxi(0, int(int(stats.get("onda", 1)) / 3))) if is_endless_run else ("Fase %d%s" % [int(stats.get("fase", 1)), ("  " + _stars_str(int(stats.get("estrelas", 0)))) if result == "vitoria" else ""])
	var lines := [
		header_line,
		"Onda alcançada: %d  (concluídas: %d)" % [int(stats.get("onda", 1)), int(stats.get("ondas_concluidas", 0))],
		"Inimigos derrotados: %d  (habilidade: %d)   Chefes: %d   Elites: %d" % [int(stats.get("mortes", 0)), int(stats.get("abates_habilidade", 0)), int(stats.get("chefes", 0)), int(stats.get("elites", 0))],
		"Maior combo: x%d   Ouro ganho: %d" % [int(stats.get("max_combo", 0)), int(stats.get("ouro", 0))],
		"Melhor onda: %d%s" % [int(stats.get("melhor_onda", 0)), "  (novo recorde!)" if stats.get("novo_recorde", false) else ""],
	]
	var unlocked_next := int(stats.get("fase_desbloqueada", 0))
	if unlocked_next > 0:
		lines.append("Fase %d desbloqueada!" % unlocked_next)
	_results_label.text = "
".join(lines)
	_results.visible = true
	get_tree().paused = true
	var rb := _results.find_child("BackToLobby", true, false) as Button
	if rb != null:
		rb.grab_focus()
	_results.process_mode = Node.PROCESS_MODE_ALWAYS


func return_to_lobby() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(LOBBY)


# ---------------------------------------------------------------- progressão

func _player() -> Node:
	var players := get_tree().get_nodes_in_group("player")
	return players[0] if not players.is_empty() else null


func _level() -> int:
	var p := get_node_or_null("/root/Progression")
	return int(p.level) if p and "level" in p else 1


func _apply_level_stats() -> void:
	if not is_inside_tree():
		return
	var p := _player()
	if p == null or p.has_meta("level_bonus_applied"):
		return
	p.set_meta("level_bonus_applied", true)
	var bonus := maxi(0, _level() - 1)
	if "max_health" in p:
		p.max_health += HP_PER_LEVEL * bonus
		p.health = p.max_health
	if "atk" in p:
		p.atk += ATK_PER_LEVEL * bonus


func _record_unlocks() -> void:
	var sys := get_node_or_null("/root/SkillSystem")
	if sys and sys.has_method("is_unlocked"):
		for i in 3:
			if sys.is_unlocked(i) and sys.has_method("_record_unlock"):
				sys._record_unlock(i)


func _on_leveled_up(level: int) -> void:
	if not is_inside_tree():
		return
	var p := _player()
	if p:
		if "max_health" in p:
			p.max_health += HP_PER_LEVEL
			if not ("is_dead" in p and p.is_dead):
				p.health = minf(p.max_health, p.health + HP_PER_LEVEL)
		if "atk" in p:
			p.atk += ATK_PER_LEVEL
	var sys := get_node_or_null("/root/SkillSystem")
	var extra := ""
	if sys and sys.has_method("unlock_level"):
		for i in 3:
			if int(sys.unlock_level(i)) == level:
				var sk: Dictionary = sys.get_skill(sys.get_current_class(), i)
				extra = "
Habilidade desbloqueada: [%d] %s" % [i + 2, sk.get("nome", "")]
				sys.is_unlocked(i)
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("level_up")
	var lvl_txt := "Nível %d!\n+%d vida máx.  +%d ataque%s" % [level, int(HP_PER_LEVEL), int(ATK_PER_LEVEL), extra]
	enqueue_popup("level", lvl_txt, 2.8)
	_record_unlocks()


# ---------------------------------------------------------------- eventos

func _on_combo_changed(_count: int, _mult: float) -> void:
	pass


func _on_achievement_unlocked(_id: String, nome: String, ouro: int) -> void:
	if not is_inside_tree() or _ach_popup == null:
		return
	var ach_txt := "🏆 Conquista desbloqueada!\n%s (+%d ouro na tela Conquistas)" % [nome, ouro]
	enqueue_popup("achievement", ach_txt, 2.6)


func _on_wave_reward(reward: Dictionary) -> void:
	if not is_inside_tree() or finished:
		return
	var is_chest: bool = bool(reward.get("bau_chefe", false))
	var header := "🎁 Baú do Chefe — Onda %d!" % int(reward.get("onda", 0)) if is_chest else "Onda %d concluída!" % int(reward.get("onda", 0))
	if bool(reward.get("marco", false)):
		header = "MARCO DO INFINITO — Onda %d!" % int(reward.get("onda", 0))
	var lines := [header]
	lines.append("+%d ouro    +%d XP" % [int(reward.get("ouro", 0)), int(reward.get("xp", 0))])
	var mats = reward.get("materiais", {})
	if mats is Dictionary and not mats.is_empty():
		var mparts: Array[String] = []
		for mk in mats:
			var mnames := {"pedra": "Pedra", "frag": "Fragmento", "perola": "Pérola", "selo": "Selo", "essencia": "Essência", "broca": "Broca", "cristais": "Cristais"}
			mparts.append("+%d %s" % [int(mats[mk]), str(mnames.get(str(mk), str(mk)))])
		lines.append("Materiais: " + ", ".join(mparts))
	var itens: Array = reward.get("itens", [])
	if not itens.is_empty():
		lines.append("Item: " + ", ".join(PackedStringArray(itens)))
	var pocao := str(reward.get("pocao", ""))
	if pocao != "":
		lines.append("Poção de %s" % ("mana" if pocao == "mana" else "vida"))
	enqueue_popup("wave", "\n".join(lines), 2.5 if is_chest else 2.0)


func _on_potion_used(kind: String, amount: float) -> void:
	_show_potion_msg("Poção de %s: +%d" % ["mana" if kind == "mana" else "vida", int(amount)], Color(0.6, 1.0, 0.6))


func _on_potion_failed(kind: String, reason: String) -> void:
	var txt := ""
	match reason:
		"recarga":
			txt = "Poção em recarga"
		"vida_cheia":
			txt = "Vida já está cheia"
		"mana_cheia":
			txt = "Mana já está cheia"
		"sem_pocao":
			txt = "Sem poção de %s" % ("mana" if kind == "mana" else "vida")
		_:
			txt = "Não foi possível usar"
	_show_potion_msg(txt, Color(1.0, 0.55, 0.5))


func _show_potion_msg(text: String, color: Color) -> void:
	if _potion_msg == null:
		return
	_potion_msg.text = text
	_potion_msg.add_theme_color_override("font_color", color)
	_potion_msg_timer = 1.8


func float_text(text: String, color: Color = Color(1, 0.9, 0.5)) -> void:
	if _float_box == null:
		return
	var l := _label(text, 15)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_float_box.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	while _float_box.get_child_count() > 5:
		var c := _float_box.get_child(0)
		_float_box.remove_child(c)
		c.queue_free()


# ---------------------------------------------------------------- atualização

func _update_low_hp(delta: float) -> void:
	if _low_hp_overlay == null:
		var layer := CanvasLayer.new()
		layer.name = "LowHpLayer"
		layer.layer = 5
		add_child(layer)
		_low_hp_overlay = ColorRect.new()
		_low_hp_overlay.name = "LowHpVignette"
		_low_hp_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_low_hp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nuniform float strength = 0.0;\nvoid fragment() {\n\tvec2 d = abs(UV - vec2(0.5)) * 2.0;\n\tfloat edge = smoothstep(0.55, 1.05, max(d.x, d.y));\n\tCOLOR = vec4(0.85, 0.03, 0.05, edge * strength);\n}\n"
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("strength", 0.0)
		_low_hp_overlay.material = mat
		_low_hp_overlay.color = Color(1, 1, 1, 1)
		layer.add_child(_low_hp_overlay)
	var ratio := 1.0
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and "health" in players[0] and "max_health" in players[0] and float(players[0].max_health) > 0.0:
		ratio = float(players[0].health) / float(players[0].max_health)
	var target_a := 0.0
	if not finished and ratio < 0.30 and ratio > 0.0:
		_low_hp_t += delta
		var pulse := 0.5 + 0.5 * sin(_low_hp_t * 5.0)
		target_a = (0.45 + 0.30 * pulse) * clampf((0.30 - ratio) / 0.30, 0.35, 1.0)
	var mat2 := _low_hp_overlay.material as ShaderMaterial
	if mat2:
		var cur := float(mat2.get_shader_parameter("strength"))
		mat2.set_shader_parameter("strength", lerpf(cur, target_a, clampf(delta * 6.0, 0.0, 1.0)))


func _process(delta: float) -> void:
	_update_low_hp(delta)
	if not is_inside_tree():
		return
	_update_status()
	_update_boss_bar()
	_update_combo()
	_update_potions()
	_update_gold_feed()
	_tick_popup_queue(delta)
	if _potion_msg_timer > 0.0:
		_potion_msg_timer -= delta
		if _potion_msg_timer <= 0.0:
			_potion_msg.text = ""


func enqueue_popup(kind: String, text: String, duration: float = 2.4) -> void:
	if finished or not is_inside_tree():
		return
	_popup_queue.append({"kind": kind, "text": text, "duration": duration})
	if _active_popup_kind == "":
		_show_next_popup()


func get_popup_queue_size() -> int:
	return _popup_queue.size()


func get_active_popup_kind() -> String:
	return _active_popup_kind


func _set_popups_alpha(a: float) -> void:
	for p in [_wave_popup, _level_popup, _ach_popup]:
		if p != null and is_instance_valid(p):
			p.modulate.a = a


func _hide_all_popups() -> void:
	if _wave_popup: _wave_popup.visible = false
	if _level_popup: _level_popup.visible = false
	if _ach_popup: _ach_popup.visible = false


func _show_next_popup() -> void:
	_hide_all_popups()
	_active_popup_kind = ""
	_active_popup_timer = 0.0
	if _popup_queue.is_empty() or finished:
		return
	var item: Dictionary = _popup_queue.pop_front()
	var kind := str(item.get("kind", "wave"))
	var txt := str(item.get("text", ""))
	var dur := float(item.get("duration", 2.4))
	_active_popup_kind = kind
	_active_popup_timer = dur
	match kind:
		"level":
			if _level_popup and _level_popup_label:
				_level_popup_label.text = txt
				_level_popup.visible = true
		"achievement":
			if _ach_popup and _ach_popup_label:
				_ach_popup_label.text = txt
				_ach_popup.visible = true
		_:
			if _wave_popup and _wave_popup_label:
				_wave_popup_label.text = txt
				_wave_popup.visible = true


func _tick_popup_queue(delta: float) -> void:
	if get_tree().paused or finished:
		return
	if _active_popup_kind != "":
		_active_popup_timer -= delta
		if _active_popup_timer <= 0.0:
			_show_next_popup()
	elif not _popup_queue.is_empty():
		_show_next_popup()


func _update_status() -> void:
	var p := _player()
	if p and "health" in p and "max_health" in p:
		_hp_bar.max_value = p.max_health
		_hp_bar.value = p.health
		var extra := ""
		if "shield" in p and p.shield > 0.0:
			extra = "  escudo %d" % int(p.shield)
		_hp_label.text = "Vida %d/%d%s" % [int(p.health), int(p.max_health), extra]
	var sys := get_node_or_null("/root/SkillSystem")
	if sys:
		_mana_bar.max_value = sys.max_mana
		_mana_bar.value = sys.mana
		_mana_label.text = "Mana %d/%d" % [int(sys.mana), int(sys.max_mana)]
	var prog := get_node_or_null("/root/Progression")
	var save := get_node_or_null("/root/SaveManager")
	var wave := 1
	var waves := get_tree().get_nodes_in_group("wave_manager")
	if not waves.is_empty() and "wave" in waves[0]:
		wave = int(waves[0].wave)
	var flow := get_node_or_null("/root/GameFlow")
	var fase := int(flow.current_stage()) if flow else 1
	var combo := get_node_or_null("/root/Combo")
	var combo_txt := "Combo x%d (%s)" % [int(combo.count), _NumFmt.fmt_mult(combo.get_multiplier())] if combo and int(combo.count) > 0 else "Combo: —"
	if prog:
		_xp_bar.max_value = maxi(1, int(prog.xp_to_next))
		_xp_bar.value = int(prog.xp)
		var stage_txt := "Fase %d" % fase
		if flow and flow.endless_mode:
			stage_txt = "Infinito"
			var wm_affix := ""
			if not waves.is_empty() and "active_affix" in waves[0]:
				var af: Dictionary = waves[0].active_affix
				if not af.is_empty():
					wm_affix = " · [%s]" % str(af.get("nome", ""))
			stage_txt += wm_affix
		_info.text = "Nível %d   XP %d/%d   Ouro: %d
Onda %d · %s · %s" % [
			int(prog.level), int(prog.xp), int(prog.xp_to_next),
			int(save.save_data.get("ouro", 0)) if save else 0,
			wave, stage_txt, combo_txt
		]
	if p:
		var dodge_txt := "pronta" if float(p.dodge_cooldown) <= 0.0 else _NumFmt.fmt_cooldown(float(p.dodge_cooldown))
		var eff_crit := float(p.crit_chance)
		var b_node := get_node_or_null("/root/Buffs")
		if b_node and b_node.has_method("get_bonus"):
			eff_crit = clampf(eff_crit + float(b_node.get_bonus("crit")), 0.0, 0.95)
		_stats_line.text = "ATK %d · DEF %d%% · CRIT %d%% · [Espaço] %s" % [
			int(p.atk), int(roundf(float(p.defense) * 100.0)), int(roundf(eff_crit * 100.0)), dodge_txt
		]
	_update_buff_pills(p)


func _update_buff_pills(p: Node) -> void:
	if _buffs_row == null:
		return
	for c in _buffs_row.get_children():
		_buffs_row.remove_child(c)
		c.queue_free()
	var pills: Array = []
	var buffs := get_node_or_null("/root/Buffs")
	if buffs and "active" in buffs:
		var seen_group: Dictionary = {}
		for id in buffs.active:
			var b: Dictionary = buffs.active[id]
			var label_id := str(id).split(":")[0]
			if seen_group.has(label_id):
				continue
			seen_group[label_id] = true
			pills.append(["⚔ %s %s" % [label_id, _NumFmt.fmt_cooldown(float(b.get("restante", 0.0)))], Color(0.95, 0.55, 0.2)])
	if p and "defense_buff" in p and p.defense_buff > 0.0:
		pills.append(["🛡 DEF +%d%% %s" % [int(roundf(p.defense_buff * 100.0)), _NumFmt.fmt_cooldown(p.defense_buff_timer)], Color(0.35, 0.75, 1.0)])
	if p and "shield" in p and p.shield > 0.0:
		pills.append(["✦ Escudo %d" % int(p.shield), Color(0.55, 0.85, 1.0)])
	if p and "invuln_timer" in p and p.invuln_timer > 0.0:
		pills.append(["💨 Esquiva", Color(0.6, 1.0, 0.8)])
	if pills.is_empty():
		var none := _label("Buffs: —", 11)
		none.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
		_buffs_row.add_child(none)
		return
	for pl in pills:
		var badge := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.12, 0.16, 0.92)
		sb.border_color = pl[1]
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		sb.set_content_margin_all(3)
		badge.add_theme_stylebox_override("panel", sb)
		var l := _label(str(pl[0]), 11)
		l.add_theme_color_override("font_color", pl[1])
		badge.add_child(l)
		_buffs_row.add_child(badge)


func _update_boss_bar() -> void:
	if _boss_panel == null:
		return
	var active_boss: Node = null
	for b in get_tree().get_nodes_in_group("bosses"):
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			active_boss = b
			break
	if active_boss == null:
		_boss_panel.visible = false
		return
	_boss_panel.visible = true
	var nome := str(active_boss.boss_name) if "boss_name" in active_boss and str(active_boss.boss_name) != "" else "Chefe"
	var fury := "  [FÚRIA]" if ("enraged" in active_boss and active_boss.enraged) else ""
	if "_final_fury" in active_boss and active_boss._final_fury:
		fury = "  [FÚRIA FINAL]"
	_boss_label.text = "%s%s — %d/%d" % [nome, fury, int(active_boss.health), int(active_boss.max_health)]
	_boss_bar.max_value = maxf(1.0, float(active_boss.max_health))
	_boss_bar.value = maxf(0.0, float(active_boss.health))


func _update_combo() -> void:
	var combo := get_node_or_null("/root/Combo")
	var panel: PanelContainer = _combo_box.get_meta("panel")
	if combo == null or int(combo.count) < 2:
		panel.visible = false
		return
	panel.visible = true
	var mult: float = combo.get_multiplier()
	_combo_label.text = "COMBO x%d   dano %s" % [int(combo.count), _NumFmt.fmt_mult(mult)]
	if mult >= 1.5:
		_combo_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.3))
	elif mult >= 1.25:
		_combo_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.25))
	elif mult >= 1.1:
		_combo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	else:
		_combo_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_combo_bar.max_value = maxf(0.01, float(combo.window))
	_combo_bar.value = maxf(0.0, float(combo.timer))


func _update_potions() -> void:
	var c := get_node_or_null("/root/Consumables")
	if c == null or not c.has_method("count_health_potions"):
		return
	var hv := " (%s)" % _NumFmt.fmt_cooldown(c.cd_vida) if c.cd_vida > 0.0 else ""
	var mv := " (%s)" % _NumFmt.fmt_cooldown(c.cd_mana) if c.cd_mana > 0.0 else ""
	_potions.text = "[Q] Poção de vida: %d%s
[E] Poção de mana: %d%s" % [c.count_health_potions(), hv, c.count_mana_potions(), mv]


func _update_gold_feed() -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return
	var g := int(save.save_data.get("ouro", 0))
	if _last_gold >= 0 and g > _last_gold and not finished:
		float_text("+%d ouro" % (g - _last_gold))
	_last_gold = g


func _record_combat_diagnostic() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	var save := get_node_or_null("/root/SaveManager")
	var stg := int(flow.current_stage()) if flow and flow.has_method("current_stage") else 1
	var end_m := bool(flow.endless_mode) if flow and "endless_mode" in flow else false
	var cls := str(save.save_data.get("classe", "warrior")) if save and save.save_data is Dictionary else "warrior"
	var pl := get_tree().get_nodes_in_group("player")
	_Diag.record_combat_start(stg, end_m, cls, pl.size() > 0)
