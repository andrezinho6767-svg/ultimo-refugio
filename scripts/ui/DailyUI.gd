extends Control
# Tela "Missões" (Daily.tscn): recompensa diária de login + abas "Missões Diárias" e "Missões de Fase".
# Voltar retorna para a tela de onde foi aberta (lobby ou menu), via GameFlow.
# No Lobby o mesmo painel abre como overlay, sem trocar de cena.

signal closed

const PainelTema := preload("res://scripts/ui/PainelTema.gd")

var _overlay: bool = false
var _tab: String = "diarias"   # "diarias" | "fase"
var _missions_box: VBoxContainer
var _missions_msg: Label
var _summary: Label
var _tab_daily_btn: Button
var _tab_phase_btn: Button
var _tab_weekly_btn: Button
var _dm_connected: Node = null
var _flow_connected: Node = null


func setup_as_overlay(_host: Node) -> void:
	_overlay = true


func _ready() -> void:
	_overlay = _overlay or has_meta("overlay_lobby")
	var bg := ColorRect.new()
	bg.name = "Dim"
	bg.color = PainelTema.SCENE_DIM if _overlay else Color(0.05, 0.06, 0.09, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	move_child(bg, 0)
	$Panel.set_anchors_preset(Control.PRESET_CENTER)
	$Panel.offset_left = -460.0
	$Panel.offset_right = -100.0
	$Panel.offset_top = -120.0
	$Panel.offset_bottom = 120.0
	if _overlay:
		theme = PainelTema.shared_theme()
		$Panel.add_theme_stylebox_override("panel", PainelTema.panel_box())
		var fechar := $Panel/Back as Button
		fechar.name = "CloseBtn"
		fechar.text = "Fechar"
	else:
		$Panel.add_theme_stylebox_override("panel", _panel_style(Color(0.78, 0.63, 0.30, 0.92)))
	$Panel/Claim.pressed.connect(_claim)
	var voltar := $Panel.find_child("CloseBtn", false, false) as Button
	if voltar == null:
		voltar = $Panel.find_child("Back", false, false) as Button
	if voltar != null:
		voltar.pressed.connect(_back)
	_build_missions_panel()
	if _overlay:
		_por_fechar_no_topo()
	var dm := _dm()
	if dm and dm.has_signal("missions_changed"):
		dm.missions_changed.connect(_refresh_missions)
		_dm_connected = dm
	var flow := _flow()
	if flow and flow.has_signal("phase_missions_changed"):
		flow.phase_missions_changed.connect(_refresh_missions)
		_flow_connected = flow
	_refresh_missions()


func _exit_tree() -> void:
	if _dm_connected != null and is_instance_valid(_dm_connected):
		if _dm_connected.missions_changed.is_connected(_refresh_missions):
			_dm_connected.missions_changed.disconnect(_refresh_missions)
	_dm_connected = null
	if _flow_connected != null and is_instance_valid(_flow_connected):
		if _flow_connected.phase_missions_changed.is_connected(_refresh_missions):
			_flow_connected.phase_missions_changed.disconnect(_refresh_missions)
	_flow_connected = null


func _unhandled_input(event: InputEvent) -> void:
	if not _overlay:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _back() -> void:
	if _overlay:
		closed.emit()
		return
	var target := "res://scenes/MainMenu.tscn"
	var flow := _flow()
	if flow and flow.has_method("daily_back_target"):
		target = flow.daily_back_target()
	get_tree().change_scene_to_file(target)


func _claim() -> void:
	var daily := get_node_or_null("/root/Daily")
	if daily == null:
		daily = get_node_or_null("/root/DailyReward")
	if daily and daily.has_method("claim"):
		$Panel/Msg.text = daily.claim()


func _dm() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/DailyMissions")


func _flow() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/GameFlow")


func _panel_style(border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.1, 0.92)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb


func _por_fechar_no_topo() -> void:
	var antigo := $Panel.find_child("CloseBtn", true, false) as Button
	if antigo != null:
		antigo.visible = false
		antigo.name = "DailyBackOculto"
	var missoes := find_child("DailyMissionsPanel", true, false) as PanelContainer
	if missoes == null or missoes.get_child_count() == 0:
		return
	var outer := missoes.get_child(0) as VBoxContainer
	if outer == null:
		return
	var head := HBoxContainer.new()
	head.name = "DailyHeader"
	var titulo := Label.new()
	titulo.text = "Diário"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PainelTema.style_label(titulo, true)
	head.add_child(titulo)
	var fechar := Button.new()
	fechar.name = "CloseBtn"
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(96, 32)
	PainelTema.style_button(fechar)
	fechar.pressed.connect(_back)
	head.add_child(fechar)
	outer.add_child(head)
	outer.move_child(head, 0)


func _build_missions_panel() -> void:
	var panel := PanelContainer.new()
	panel.name = "DailyMissionsPanel"
	panel.add_theme_stylebox_override("panel", PainelTema.panel_box() if _overlay else _panel_style(Color(0.55, 0.45, 0.25)))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -70.0
	panel.offset_top = -240.0
	panel.offset_right = 460.0
	panel.offset_bottom = 240.0
	add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)

	var tabs := GridContainer.new()
	tabs.name = "Tabs"
	tabs.columns = 3
	tabs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tabs.add_theme_constant_override("h_separation", 8)
	outer.add_child(tabs)

	_tab_daily_btn = Button.new()
	_tab_daily_btn.name = "TabDiarias"
	_tab_daily_btn.text = "Missões Diárias"
	_tab_daily_btn.focus_mode = Control.FOCUS_ALL
	_tab_daily_btn.pressed.connect(func(): switch_tab("diarias"))
	tabs.add_child(_tab_daily_btn)

	_tab_phase_btn = Button.new()
	_tab_phase_btn.name = "TabFase"
	_tab_phase_btn.text = "Missões de Fase"
	_tab_phase_btn.focus_mode = Control.FOCUS_ALL
	_tab_phase_btn.pressed.connect(func(): switch_tab("fase"))
	tabs.add_child(_tab_phase_btn)

	_tab_weekly_btn = Button.new()
	_tab_weekly_btn.name = "TabSemanais"
	_tab_weekly_btn.text = "Semanais"
	_tab_weekly_btn.focus_mode = Control.FOCUS_ALL
	_tab_weekly_btn.pressed.connect(func(): switch_tab("semanais"))
	tabs.add_child(_tab_weekly_btn)

	_summary = Label.new()
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_font_size_override("font_size", 13)
	outer.add_child(_summary)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 320)
	outer.add_child(scroll)

	_missions_box = VBoxContainer.new()
	_missions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missions_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_missions_box)

	_missions_msg = Label.new()
	_missions_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_missions_msg.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	outer.add_child(_missions_msg)


func switch_tab(tab_name: String) -> void:
	_tab = tab_name
	if _missions_msg:
		_missions_msg.text = ""
	_refresh_missions()


func _refresh_missions() -> void:
	if _missions_box == null or not is_inside_tree():
		return
	for c in _missions_box.get_children():
		_missions_box.remove_child(c)
		c.queue_free()
	if _tab_daily_btn and _tab_phase_btn and _tab_weekly_btn:
		_tab_daily_btn.disabled = (_tab == "diarias")
		_tab_phase_btn.disabled = (_tab == "fase")
		_tab_weekly_btn.disabled = (_tab == "semanais")
	if _tab == "fase":
		_build_phase_list()
	elif _tab == "semanais":
		_build_weekly_list()
	else:
		_build_daily_list()


func _build_daily_list() -> void:
	var dm := _dm()
	if dm == null:
		return
	var done := 0
	var claimed := 0
	for i in dm.missions.size():
		var m: Dictionary = dm.missions[i]
		var state := "andamento"
		if m.get("coletada", false):
			state = "coletada"
			claimed += 1
			done += 1
		elif m.get("concluida", false):
			state = "completa"
			done += 1
		_add_mission_row(
			str(m.get("texto", "?")),
			int(m.get("progresso", 0)),
			int(m.get("alvo", 1)),
			state,
			"+%d" % int(m.get("recompensa", 0)),
			_on_claim_mission.bind(i)
		)
	if _summary:
		_summary.text = "Diárias: %d/%d concluídas · %d coletadas" % [done, dm.missions.size(), claimed]


func _build_phase_list() -> void:
	var flow := _flow()
	if flow == null or not flow.has_method("get_phase_missions"):
		return
	var total := 0
	var done := 0
	var claimed := 0
	for st in [1, 2, 3, 4]:
		var hdr := Label.new()
		hdr.text = flow.stage_name(st)
		hdr.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
		_missions_box.add_child(hdr)
		var lst: Array = flow.get_phase_missions(st)
		for idx in lst.size():
			total += 1
			var m: Dictionary = lst[idx]
			var state := "andamento"
			if m.get("coletada", false):
				state = "coletada"
				claimed += 1
				done += 1
			elif m.get("concluida", false):
				state = "completa"
				done += 1
			var extra := " +%d %s" % [int(m.get("mat_qtd", 0)), str(m.get("mat", ""))] if int(m.get("mat_qtd", 0)) > 0 else ""
			_add_mission_row(
				str(m.get("texto", "?")),
				int(m.get("progresso", 0)),
				int(m.get("alvo", 1)),
				state,
				"+%d%s" % [int(m.get("ouro", 0)), extra],
				_on_claim_phase.bind(st, idx)
			)
	if _summary:
		_summary.text = "Fases: %d/%d concluídas · %d coletadas" % [done, total, claimed]


func _add_mission_row(texto: String, prog: int, alvo: int, state: String, reward_txt: String, on_claim: Callable) -> void:
	var border := Color(0.3, 0.3, 0.35)
	if state == "completa":
		border = Color(0.95, 0.8, 0.3)
	elif state == "coletada":
		border = Color(0.3, 0.6, 0.35)
	var row_panel := PanelContainer.new()
	row_panel.add_theme_stylebox_override("panel", _panel_style(border))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row_panel.add_child(row)
	var label := Label.new()
	label.custom_minimum_size = Vector2(180, 0)
	label.add_theme_font_size_override("font_size", 12)
	label.text = "%s
%d/%d" % [texto, prog, alvo]
	row.add_child(label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(75, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = alvo
	bar.value = prog
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.7, 0.4) if state != "andamento" else Color(0.85, 0.7, 0.25)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(120, 0)
	btn.focus_mode = Control.FOCUS_ALL
	if state == "coletada":
		btn.text = "Coletada ✓"
		btn.disabled = true
	elif state == "completa":
		btn.text = "Coletar %s" % reward_txt
		btn.pressed.connect(on_claim)
	else:
		btn.text = "Em andamento"
		btn.disabled = true
	row.add_child(btn)
	_missions_box.add_child(row_panel)


func _on_claim_mission(index: int) -> void:
	var dm := _dm()
	if dm and dm.has_method("claim"):
		var text: String = dm.claim(index)
		_refresh_missions()
		if _missions_msg:
			_missions_msg.text = text


func _on_claim_phase(stage: int, index: int) -> void:
	var flow := _flow()
	if flow and flow.has_method("claim_phase_mission"):
		var text: String = flow.claim_phase_mission(stage, index)
		_refresh_missions()
		if _missions_msg:
			_missions_msg.text = text


func _build_weekly_list() -> void:
	var dm := _dm()
	if dm == null or not ("weekly_challenges" in dm):
		return
	var done := 0
	var claimed := 0
	for i in dm.weekly_challenges.size():
		var w: Dictionary = dm.weekly_challenges[i]
		var state := "andamento"
		if w.get("coletada", false):
			state = "coletada"
			claimed += 1
			done += 1
		elif w.get("concluida", false):
			state = "completa"
			done += 1
		_add_mission_row(
			str(w.get("texto", "?")),
			int(w.get("progresso", 0)),
			int(w.get("alvo", 1)),
			state,
			"+%d ouro +%d cr." % [int(w.get("ouro", 0)), int(w.get("cristais", 0))],
			_on_claim_weekly.bind(i)
		)
	if _summary:
		_summary.text = "Semanais: %d/%d concluídos · %d coletados" % [done, dm.weekly_challenges.size(), claimed]


func _on_claim_weekly(index: int) -> void:
	var dm := _dm()
	if dm and dm.has_method("claim_weekly") and _missions_msg:
		_missions_msg.text = dm.claim_weekly(index)
