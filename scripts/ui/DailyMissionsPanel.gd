extends CanvasLayer
# Painel compacto de missões diárias para o combate (canto superior direito).
# Mostra progresso com barra, estados "completa"/"coletada" e permite coletar
# a recompensa sem sair do combate, com retorno do ouro recebido.

var _panel: PanelContainer
var _box: VBoxContainer
var _msg: Label
var _refresh_timer: float = 0.0
var _dm_connected: Node = null
var _toggle: Button
var _last_snapshot: String = ""


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.09, 0.82)
	sb.border_color = Color(0.55, 0.45, 0.25, 0.9)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -350.0
	_panel.offset_right = -10.0
	_panel.offset_top = 10.0
	_panel.offset_bottom = 200.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 3)
	_panel.add_child(_box)
	var dm := _dm()
	if dm and dm.has_signal("missions_changed"):
		dm.missions_changed.connect(_refresh)
		_dm_connected = dm
	_refresh()


func _exit_tree() -> void:
	if _dm_connected != null and is_instance_valid(_dm_connected):
		if _dm_connected.missions_changed.is_connected(_refresh):
			_dm_connected.missions_changed.disconnect(_refresh)
	_dm_connected = null


func _process(delta: float) -> void:
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.5
		var dm := _dm()
		# Reconstruir os botões a cada meio segundo cancela cliques entre
		# pressionar e soltar o mouse. Só reconstrói quando os dados mudam.
		if dm != null and var_to_str(dm.missions) != _last_snapshot:
			_refresh()


func _dm() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/DailyMissions")


func _refresh() -> void:
	var dm := _dm()
	if dm == null or _box == null:
		return
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_last_snapshot = var_to_str(dm.missions)
	var done := 0
	for m in dm.missions:
		if m.get("concluida", false):
			done += 1
	var title := Label.new()
	title.text = "Missões Diárias  %d/%d" % [done, dm.missions.size()]
	title.add_theme_font_size_override("font_size", 15)
	_box.add_child(title)
	for i in dm.missions.size():
		var m: Dictionary = dm.missions[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var label := Label.new()
		label.custom_minimum_size = Vector2(170, 0)
		label.add_theme_font_size_override("font_size", 12)
		var prog := int(m.get("progresso", 0))
		var alvo := int(m.get("alvo", 1))
		label.text = str(m.get("texto", "?"))
		row.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(60, 12)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = alvo
		bar.value = prog
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.35, 0.7, 0.4) if m.get("concluida", false) else Color(0.85, 0.7, 0.25)
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(bar)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(76, 0)
		if m.get("coletada", false):
			btn.text = "Coletada ✓"
			btn.disabled = true
			label.add_theme_color_override("font_color", Color(0.6, 0.8, 0.6))
		elif m.get("concluida", false):
			btn.text = "Coletar +%d" % int(m.get("recompensa", 0))
			btn.pressed.connect(_claim.bind(i))
			label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		else:
			btn.text = "%d/%d" % [prog, alvo]
			btn.disabled = true
		row.add_child(btn)
		_box.add_child(row)
	_msg = Label.new()
	_msg.add_theme_font_size_override("font_size", 12)
	_box.add_child(_msg)


func _claim(index: int) -> void:
	var dm := _dm()
	if dm and dm.has_method("claim"):
		var text: String = dm.claim(index)
		_refresh()
		if _msg:
			_msg.text = text
			_msg.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
