extends Control
# TalentsUI — árvore de talentos por classe (4 talentos, até nível 3, 1 ponto por nível).

var _class_label: Label
var _points_label: Label
var _cards_box: VBoxContainer
var _msg_label: Label


func _ready() -> void:
	_build_ui()
	_refresh()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 520)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.11, 0.15, 0.96)
	sb.border_color = Color(0.75, 0.60, 0.30, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "ÁRVORE DE TALENTOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	vb.add_child(title)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 24)
	vb.add_child(header)

	_class_label = Label.new()
	_class_label.add_theme_font_size_override("font_size", 16)
	header.add_child(_class_label)

	_points_label = Label.new()
	_points_label.add_theme_font_size_override("font_size", 16)
	_points_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	header.add_child(_points_label)

	_cards_box = VBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 8)
	_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_cards_box)

	_msg_label = Label.new()
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_label.add_theme_font_size_override("font_size", 14)
	_msg_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))
	vb.add_child(_msg_label)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	vb.add_child(foot)

	var reset_btn := Button.new()
	reset_btn.name = "BtnReset"
	reset_btn.text = "Redistribuir Pontos"
	reset_btn.custom_minimum_size = Vector2(180, 38)
	reset_btn.pressed.connect(_on_reset.bind(reset_btn))
	foot.add_child(reset_btn)

	var back_btn := Button.new()
	back_btn.name = "BtnBack"
	back_btn.text = "Voltar"
	back_btn.custom_minimum_size = Vector2(140, 38)
	back_btn.pressed.connect(_on_back)
	foot.add_child(back_btn)


func _classe_atual() -> String:
	var s := get_node_or_null("/root/SaveManager")
	return str(s.save_data.get("classe", "warrior")) if s else "warrior"


func _refresh() -> void:
	var tal := get_node_or_null("/root/Talents")
	var cls := _classe_atual()
	var nomes := {"warrior": "Guerreiro", "trojan": "Troiano", "archer": "Arqueiro", "taoist": "Taoísta", "ninja": "Ninja"}
	_class_label.text = "Classe: %s" % str(nomes.get(cls, cls.capitalize()))
	var avail: int = tal.available_points(cls) if tal else 0
	_points_label.text = "Pontos disponíveis: %d" % avail

	for c in _cards_box.get_children():
		c.queue_free()

	if tal == null:
		return
	var defs: Array = tal.get_tree_for(cls)
	for t in defs:
		var tid := str(t.id)
		var rank: int = tal.get_rank(tid, cls)
		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.14, 0.16, 0.22, 0.95)
		csb.border_color = Color(0.45, 0.55, 0.75, 0.8) if rank > 0 else Color(0.28, 0.30, 0.38, 0.7)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(6)
		csb.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", csb)
		_cards_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var lbl_name := Label.new()
		lbl_name.text = "%s  [%d/%d]" % [str(t.nome), rank, tal.MAX_RANK]
		lbl_name.add_theme_font_size_override("font_size", 16)
		lbl_name.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65) if rank > 0 else Color(0.92, 0.92, 0.95))
		info.add_child(lbl_name)

		var lbl_desc := Label.new()
		lbl_desc.text = str(t.desc)
		lbl_desc.add_theme_font_size_override("font_size", 13)
		lbl_desc.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
		info.add_child(lbl_desc)

		var btn := Button.new()
		btn.name = "Invest_" + tid
		btn.text = "Máx" if rank >= tal.MAX_RANK else "+1 Ponto"
		btn.custom_minimum_size = Vector2(100, 36)
		btn.disabled = (rank >= tal.MAX_RANK or avail <= 0)
		btn.pressed.connect(func(): _on_invest(tid))
		row.add_child(btn)


func _on_invest(tid: String) -> void:
	var tal := get_node_or_null("/root/Talents")
	if tal and tal.invest(tid, _classe_atual()):
		_msg_label.text = "Talento aprimorado!"
		if has_node("/root/Audio"):
			get_node("/root/Audio").play_sfx("ui")
	else:
		_msg_label.text = "Sem pontos disponíveis ou já no nível máximo."
	_refresh()


var _reset_armed: bool = false

func _on_reset(btn: Button = null) -> void:
	if not _reset_armed:
		_reset_armed = true
		if btn:
			btn.text = "Confirmar?"
		get_tree().create_timer(4.0).timeout.connect(func():
			if _reset_armed:
				_reset_armed = false
				if btn and is_instance_valid(btn):
					btn.text = "Redistribuir Pontos")
		return
	_reset_armed = false
	if btn and is_instance_valid(btn):
		btn.text = "Redistribuir Pontos"
	var tal := get_node_or_null("/root/Talents")
	if tal:
		tal.reset_class(_classe_atual())
		_msg_label.text = "Pontos redistribuídos para esta classe."
	_refresh()


func _on_back() -> void:
	var target := "res://scenes/lobby/Lobby.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("daily_back_target"):
		target = flow.daily_back_target()
	get_tree().change_scene_to_file(target)
