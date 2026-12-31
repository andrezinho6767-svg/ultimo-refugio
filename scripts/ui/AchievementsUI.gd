extends Control
# Tela de Conquistas — lista, progresso, estado e coleta de recompensas.

var _box: VBoxContainer
var _msg: Label
var _summary: Label
var _ach_connected: Node = null


func _ready() -> void:
	_build()
	var ach := _ach()
	if ach and ach.has_signal("achievements_changed"):
		ach.achievements_changed.connect(_refresh)
		_ach_connected = ach
	if ach and ach.has_method("check_all"):
		ach.check_all()
	_refresh()


func _exit_tree() -> void:
	if _ach_connected != null and is_instance_valid(_ach_connected):
		if _ach_connected.achievements_changed.is_connected(_refresh):
			_ach_connected.achievements_changed.disconnect(_refresh)
	_ach_connected = null


func _ach() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Achievements")


func _panel_style(border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.1, 0.94)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.08, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.65, 0.52, 0.25)))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -420.0
	panel.offset_right = 420.0
	panel.offset_top = -270.0
	panel.offset_bottom = 270.0
	add_child(panel)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	panel.add_child(root_box)

	var title := Label.new()
	title.text = "Conquistas"
	title.add_theme_font_size_override("font_size", 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_box.add_child(title)

	_summary = Label.new()
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_font_size_override("font_size", 13)
	root_box.add_child(_summary)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 360)
	root_box.add_child(scroll)

	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_box)

	_msg = Label.new()
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	root_box.add_child(_msg)

	var back := Button.new()
	back.name = "Back"
	back.text = "Voltar"
	back.custom_minimum_size = Vector2(120, 36)
	back.pressed.connect(_back)
	root_box.add_child(back)


func _back() -> void:
	var target := "res://scenes/MainMenu.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("daily_back_target"):
		target = flow.daily_back_target()
	get_tree().change_scene_to_file(target)


func _refresh() -> void:
	if _box == null or not is_inside_tree():
		return
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var ach := _ach()
	if ach == null or not ach.has_method("get_all"):
		return
	var items: Array = ach.get_all()
	var unl := 0
	var claimed := 0
	for it in items:
		var is_unl: bool = bool(it.get("desbloqueada", false))
		var is_clm: bool = bool(it.get("coletada", false))
		if is_unl:
			unl += 1
		if is_clm:
			claimed += 1
		var border := Color(0.3, 0.3, 0.35)
		if is_clm:
			border = Color(0.3, 0.65, 0.35)
		elif is_unl:
			border = Color(0.95, 0.8, 0.3)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style(border))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(240, 0)
		var prog := int(it.get("progresso", 0))
		var alvo := int(it.get("alvo", 1))
		lbl.text = "%s — %s  (%d/%d)" % [it.get("nome", "?"), it.get("desc", ""), prog, alvo]
		row.add_child(lbl)

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(90, 16)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = alvo
		bar.value = prog
		bar.show_percentage = false
		row.add_child(bar)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 0)
		btn.focus_mode = Control.FOCUS_ALL
		if is_clm:
			btn.text = "Coletada ✓"
			btn.disabled = true
		elif is_unl:
			var extra := " +%d %s" % [int(it.get("mat_qtd", 0)), str(it.get("mat", ""))] if int(it.get("mat_qtd", 0)) > 0 else ""
			btn.text = "Coletar +%d%s" % [int(it.get("ouro", 0)), extra]
			btn.pressed.connect(_on_claim.bind(str(it.get("id", ""))))
		else:
			btn.text = "Bloqueada"
			btn.disabled = true
		row.add_child(btn)
		_box.add_child(card)
	if _summary:
		_summary.text = "%d/%d desbloqueadas · %d coletadas" % [unl, items.size(), claimed]


func _on_claim(id: String) -> void:
	var ach := _ach()
	if ach and ach.has_method("claim"):
		var text: String = ach.claim(id)
		_refresh()
		if _msg:
			_msg.text = text
