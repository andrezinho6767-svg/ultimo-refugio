extends Control
## Painel AR de Habilidades. Mapa v99 §1.2. Não altera sistemas nem save.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Catalog := preload("res://ui/skills/skills_catalog.gd")
const Icons := preload("res://ui/skills/skill_icons.gd")
const V99 := preload("res://ui/skills/skills_v99.gd")

var _overlay_host: Node = null
var _class_id: String = "warrior"
var _selected: int = 0

var _points_lbl: Label
var _class_row: HBoxContainer
var _slots_row: HBoxContainer
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_body: RichTextLabel
var _upgrade_btn: Button
var _status: Label
var _slot_btns: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_class_id = Catalog.current_class(self)
	_build()
	_refresh()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func current_class_id() -> String:
	return _class_id


func slot_count() -> int:
	return _slot_btns.size()


func selected_level() -> int:
	return Catalog.skill_level(_class_id, _selected)


func skill_points_value() -> int:
	return Catalog.skill_points(self)


func select_class(class_id: String) -> void:
	if Catalog.class_ids().has(class_id):
		_class_id = class_id
		_selected = 0
		_refresh()


func select_slot(index: int) -> void:
	_selected = clampi(index, 0, V99.SLOT_COUNT - 1)
	_refresh()


func try_upgrade_selected() -> bool:
	return _on_upgrade()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = ThemeKit.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "Shell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 18
	shell.offset_top = 12
	shell.offset_right = -18
	shell.offset_bottom = -12
	ThemeKit.style_panel(shell)
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root.add_child(head)
	var title := Label.new()
	title.name = "Title"
	title.text = "Habilidades"
	ThemeKit.style_label(title, true)
	head.add_child(title)
	var pts_icon := TextureRect.new()
	pts_icon.name = "PointsIcon"
	pts_icon.custom_minimum_size = Icons.slot_size()
	pts_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pts_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pts_icon.texture = Icons.points_texture()
	head.add_child(pts_icon)
	_points_lbl = Label.new()
	_points_lbl.name = "SkillPoints"
	ThemeKit.style_label(_points_lbl, false)
	head.add_child(_points_lbl)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var back := Button.new()
	back.name = "BackBtn"
	back.text = "Voltar"
	ThemeKit.style_button(back)
	back.pressed.connect(_go_back)
	head.add_child(back)

	_class_row = HBoxContainer.new()
	_class_row.name = "ClassSelector"
	_class_row.add_theme_constant_override("separation", 6)
	root.add_child(_class_row)
	for class_id in Catalog.class_ids():
		var btn := Button.new()
		btn.name = "SkillClass_%s" % class_id
		btn.text = Catalog.class_label(class_id)
		btn.custom_minimum_size = Vector2(148, 40)
		ThemeKit.style_button(btn, class_id == _class_id)
		btn.pressed.connect(select_class.bind(class_id))
		_class_row.add_child(btn)

	_slots_row = HBoxContainer.new()
	_slots_row.name = "SkillSlots"
	_slots_row.add_theme_constant_override("separation", 10)
	root.add_child(_slots_row)

	var detail := PanelContainer.new()
	detail.name = "DetailPanel"
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_stylebox_override("panel", ThemeKit.slot_box(ThemeKit.GOLD, false))
	root.add_child(detail)
	var dcol := VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 8)
	detail.add_child(dcol)
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 10)
	dcol.add_child(drow)
	_detail_icon = TextureRect.new()
	_detail_icon.name = "DetailIcon"
	_detail_icon.custom_minimum_size = Icons.detail_size()
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	drow.add_child(_detail_icon)
	_detail_name = Label.new()
	_detail_name.name = "DetailName"
	_detail_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_label(_detail_name, true)
	drow.add_child(_detail_name)
	_detail_body = RichTextLabel.new()
	_detail_body.name = "DetailBody"
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.bbcode_enabled = true
	_detail_body.add_theme_font_size_override("normal_font_size", Scale.FONT_MIN)
	_detail_body.add_theme_font_size_override("bold_font_size", Scale.FONT_MIN)
	dcol.add_child(_detail_body)
	_upgrade_btn = Button.new()
	_upgrade_btn.name = "UpgradeBtn"
	_upgrade_btn.custom_minimum_size = Vector2(260, 40)
	ThemeKit.style_button(_upgrade_btn)
	_upgrade_btn.pressed.connect(_on_upgrade)
	var HoldAction := preload("res://ui/quantity/hold_action.gd")
	HoldAction.attach(_upgrade_btn, func() -> void: _on_upgrade(), _on_upgrade_hold)
	HoldAction.disconnect_pressed(_upgrade_btn)
	dcol.add_child(_upgrade_btn)

	_status = Label.new()
	_status.name = "StatusLabel"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	_status.text = "ESC ou Voltar fecha o painel. Mapa v99 §1.2."
	root.add_child(_status)


func _refresh() -> void:
	_points_lbl.text = "Pontos de habilidade: %s" % Catalog.skill_points_text(self)
	for child in _class_row.get_children():
		if child is Button:
			ThemeKit.style_button(child as Button, str(child.name) == "SkillClass_%s" % _class_id)
	for child in _slots_row.get_children():
		_slots_row.remove_child(child)
		child.queue_free()
	_slot_btns.clear()
	var skills := Catalog.catalog_skills(_class_id)
	for row in skills:
		var btn := _make_slot(row)
		_slots_row.add_child(btn)
		_slot_btns.append(btn)
	_refresh_detail()


func _make_slot(row: Dictionary) -> Button:
	var index := int(row.get("index", 0))
	var btn := Button.new()
	btn.name = "SkillSlot_%d" % index
	btn.custom_minimum_size = Vector2(168, 148)
	btn.toggle_mode = false
	var selected := index == _selected
	var sb := ThemeKit.slot_box(ThemeKit.GOLD, selected)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 8
	col.offset_top = 6
	col.offset_right = -8
	col.offset_bottom = -6
	btn.add_child(col)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Icons.slot_size()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = Icons.skill_texture(str(row.get("nome", "")), _class_id, index)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(icon)
	var nome := Label.new()
	nome.text = str(row.get("nome", "—"))
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(nome, false)
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nome)
	var nivel := Label.new()
	nivel.name = "Level_%d" % index
	nivel.text = "Nível %d / %d" % [int(row.get("nivel", 0)), V99.MAX_LEVEL]
	nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(nivel, false)
	nivel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nivel)
	btn.tooltip_text = Catalog.tooltip_for(_class_id, index)
	btn.pressed.connect(select_slot.bind(index))
	return btn


func _refresh_detail() -> void:
	var skills := Catalog.catalog_skills(_class_id)
	if _selected < 0 or _selected >= skills.size():
		return
	var row: Dictionary = skills[_selected]
	_detail_icon.texture = Icons.skill_texture(str(row.get("nome", "")), _class_id, _selected)
	_detail_name.text = str(row.get("nome", "—"))
	_detail_body.text = Catalog.tooltip_for(_class_id, _selected).replace("\n", "\n")
	var nivel := int(row.get("nivel", 0))
	_upgrade_btn.text = Catalog.upgrade_label(nivel)
	_upgrade_btn.disabled = not Catalog.can_upgrade(self, _class_id, _selected)
	_upgrade_btn.tooltip_text = Catalog.tooltip_for(_class_id, _selected)
	if not Catalog.json_has_class(_class_id):
		_status.text = "Classe %s está no mapa v99 e falta em data/classes.json." % _class_id
	elif Catalog.upgrade_api_available(self):
		_status.text = "API de upgrade encontrada."
	else:
		_status.text = "TODO: sem API de upgrade. Melhorar só no preview; save intacto. Mapa v99 §1.2."


func _on_upgrade() -> bool:
	if Catalog.upgrade_api_available(self):
		var sys := get_node_or_null("/root/SkillSystem")
		var result: Variant = null
		if sys != null and sys.has_method("upgrade"):
			result = sys.call("upgrade", _class_id, _selected)
		elif sys != null and sys.has_method("upgrade_skill"):
			result = sys.call("upgrade_skill", _class_id, _selected)
		elif sys != null and sys.has_method("invest_skill"):
			result = sys.call("invest_skill", _class_id, _selected)
		if result is Dictionary:
			_status.text = str((result as Dictionary).get("msg", "Habilidade atualizada."))
			_refresh()
			return bool((result as Dictionary).get("ok", result.get("success", false)))
		if result is bool:
			_status.text = "Habilidade atualizada." if bool(result) else "A API recusou o upgrade."
			_refresh()
			return bool(result)
		_status.text = "API de upgrade encontrada, mas o retorno foi inválido."
		return false
	var preview := Catalog.preview_upgrade(self, _class_id, _selected)
	_status.text = str(preview.get("msg", ""))
	_refresh()
	return bool(preview.get("ok", false))


func _on_upgrade_hold() -> void:
	var CatalogScale := preload("res://ui/theme/visual_theme_boot.gd")
	CatalogScale.ensure(get_tree())
	var host := get_node_or_null("/root/VisualThemeBoot/QuantityHost")
	if host != null and host.has_method("panel"):
		var qty: Variant = host.call("panel")
		if qty != null and qty.has_method("open_for"):
			qty.open_for(
				"Melhorar habilidade",
				func() -> int: return Catalog.skill_points(self),
				func(n: int) -> int: return n,
				1,
				"pontos"
			)
			if qty.has_signal("confirmed") and not qty.is_connected("confirmed", _on_upgrade_qty):
				qty.connect("confirmed", _on_upgrade_qty)
			return
	_on_upgrade()


func _on_upgrade_qty(amount: int) -> void:
	for _i in maxi(0, amount):
		if not _on_upgrade():
			break


func _go_back() -> void:
	if _overlay_host != null and is_instance_valid(_overlay_host) and _overlay_host.has_method("close_tab"):
		_overlay_host.call("close_tab")
		queue_free()
		return
	if _overlay_host != null and is_instance_valid(_overlay_host):
		queue_free()
		return
	var target := "res://scenes/lobby/Lobby.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", target, false)
	else:
		get_tree().change_scene_to_file(target)
