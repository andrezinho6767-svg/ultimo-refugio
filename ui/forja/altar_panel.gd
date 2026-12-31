extends Control
## Forja do Altar: item ao centro, grade de pedras e materiais, slots de entrada.
## Layout baseado no mapa v99 (protótipo HTML não encontrado no repositório).

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Catalog := preload("res://ui/forja/altar_catalog.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")
const HoldAction := preload("res://ui/quantity/hold_action.gd")
const Motion := preload("res://ui/theme/panel_motion.gd")
const Vfx := preload("res://ui/vfx/vfx_efeitos.gd")

var _overlay_host: Node = null
var _standalone: bool = true
var _selected_id: String = "pedra_1"
var _input_a: String = ""
var _input_b: String = ""
var _stone_grid: GridContainer
var _mat_grid: GridContainer
var _slot_a: Button
var _slot_b: Button
var _detail: Label
var _status: Label
var _item_label: Label
var _forge_btn: Button


func _ready() -> void:
	name = "ForgeAltarPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = ThemeKit.shared_theme()
	ThemeBoot.ensure(get_tree())
	_build()
	refresh()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func select_material(id: String) -> void:
	_selected_id = id
	refresh()


func place_selected(slot: String) -> void:
	if slot == "a":
		_input_a = _selected_id
	else:
		_input_b = _selected_id
	refresh()


func selected_id() -> String:
	return _selected_id


func input_slots() -> Dictionary:
	return {"a": _input_a, "b": _input_b}


func try_forge() -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("forge"):
		var result: Variant = forge.call("forge", 0)
		if result is Dictionary:
			var payload := result as Dictionary
			var ok := bool(payload.get("success", payload.get("ok", false)))
			_status.text = str(payload.get("msg", "Forja concluída."))
			Motion.pulse(_forge_btn, ok)
			Motion.flash_label(_status, ok)
			Vfx.clarao(self, ok)
			refresh()
			return payload
	_status.text = "Preview: ForjaSys indisponível nesta base. Pedras e materiais só leitura. Save intacto."
	Motion.pulse(_forge_btn, false)
	Motion.flash_label(_status, false)
	Vfx.clarao(self, false)
	return {"ok": false, "preview": true, "msg": _status.text}


func refresh() -> void:
	_fill_grid(_stone_grid, Catalog.STONES)
	_fill_grid(_mat_grid, Catalog.MATERIALS + Catalog.gem_grade_rows(self))
	_paint_slot(_slot_a, _input_a, "Entrada A")
	_paint_slot(_slot_b, _input_b, "Entrada B")
	var qty := Catalog.qty(self, _selected_id)
	if _detail != null:
		_detail.text = "%s\nQuantidade: %d\nToque numa pedra ou material e envie para um slot de entrada." % [_label_of(_selected_id), qty]
	var arma := Catalog.equipped_weapon(self)
	if _item_label != null:
		if arma.is_empty():
			_item_label.text = "Altar\nNenhuma arma equipada"
		else:
			_item_label.text = "Altar\n%s +%d" % [str(arma.get("nome", "Arma")), int(arma.get("plus", arma.get("forge", 0)))]
	if _status != null and _status.text == "":
		_status.text = "Forja do Altar. O Lobby 3D continua visível atrás do painel."


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.04, 0.05, 0.08, 0.16)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "ForgeAltarShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 24
	shell.offset_top = 64
	shell.offset_right = -24
	shell.offset_bottom = -16
	ThemeKit.style_panel(shell)
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.name = "Title"
	title.text = "Forja"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_label(title, true)
	head.add_child(title)
	var oficina := Button.new()
	oficina.name = "AbrirOficina"
	oficina.text = "Oficina v99"
	oficina.pressed.connect(_abrir_oficina)
	ThemeKit.style_button(oficina, false)
	head.add_child(oficina)
	var back := Button.new()
	back.text = "Voltar"
	back.pressed.connect(_go_back)
	ThemeKit.style_button(back, false)
	head.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.3
	body.add_child(left)
	var stone_title := Label.new()
	stone_title.text = "Pedras +1 a +12"
	ThemeKit.style_label(stone_title, true)
	left.add_child(stone_title)
	var stone_scroll := ScrollContainer.new()
	stone_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(stone_scroll)
	_stone_grid = GridContainer.new()
	_stone_grid.name = "StoneGrid"
	_stone_grid.columns = 4
	_stone_grid.add_theme_constant_override("h_separation", 6)
	_stone_grid.add_theme_constant_override("v_separation", 6)
	stone_scroll.add_child(_stone_grid)

	var center := VBoxContainer.new()
	center.custom_minimum_size = Vector2(220, 0)
	body.add_child(center)
	_item_label = Label.new()
	_item_label.name = "AltarItem"
	_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_label.custom_minimum_size = Vector2(0, 120)
	ThemeKit.style_label(_item_label, true)
	center.add_child(_item_label)
	var slots := HBoxContainer.new()
	slots.name = "InputSlots"
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 8)
	center.add_child(slots)
	_slot_a = _make_slot("InputSlotA", "a")
	_slot_b = _make_slot("InputSlotB", "b")
	slots.add_child(_slot_a)
	slots.add_child(_slot_b)
	_detail = Label.new()
	_detail.name = "MaterialDetail"
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_detail, false)
	center.add_child(_detail)
	_forge_btn = Button.new()
	_forge_btn.name = "AltarForgeBtn"
	_forge_btn.text = "Forjar"
	ThemeKit.style_button(_forge_btn, true)
	center.add_child(_forge_btn)
	HoldAction.attach(_forge_btn, func() -> void: try_forge(), func() -> void: try_forge())
	HoldAction.disconnect_pressed(_forge_btn)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var mat_title := Label.new()
	mat_title.text = "Materiais e gemas"
	ThemeKit.style_label(mat_title, true)
	right.add_child(mat_title)
	var mat_scroll := ScrollContainer.new()
	mat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(mat_scroll)
	_mat_grid = GridContainer.new()
	_mat_grid.name = "MaterialGrid"
	_mat_grid.columns = 2
	_mat_grid.add_theme_constant_override("h_separation", 6)
	_mat_grid.add_theme_constant_override("v_separation", 6)
	mat_scroll.add_child(_mat_grid)

	_status = Label.new()
	_status.name = "AltarStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	root.add_child(_status)


func _make_slot(node_name: String, slot: String) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.custom_minimum_size = Vector2(96, 72)
	btn.pressed.connect(place_selected.bind(slot))
	ThemeKit.style_button(btn, false)
	return btn


func _fill_grid(grid: GridContainer, rows: Array) -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	for row in rows:
		var id := str(row.get("id", ""))
		var btn := Button.new()
		btn.name = "Mat_%s" % id
		btn.custom_minimum_size = Vector2(108, 78)
		btn.icon = Catalog.icon_for(str(row.get("icon", id)))
		btn.expand_icon = true
		var amount := int(row.get("qty", Catalog.qty(self, id)))
		btn.text = "%s\nx%d" % [str(row.get("nome", id)), amount]
		btn.pressed.connect(select_material.bind(id))
		ThemeKit.style_button(btn, id == _selected_id)
		grid.add_child(btn)


func _paint_slot(btn: Button, id: String, empty_label: String) -> void:
	if btn == null:
		return
	if id == "":
		btn.text = empty_label
		btn.icon = null
	else:
		btn.text = "%s\nx%d" % [_label_of(id), Catalog.qty(self, id)]
		btn.icon = Catalog.icon_for(_icon_of(id))
		btn.expand_icon = true
	ThemeKit.style_button(btn, id != "")


func _label_of(id: String) -> String:
	for row in Catalog.STONES + Catalog.MATERIALS + Catalog.GEMS + Catalog.gem_grade_rows(self):
		if str(row.get("id", "")) == id:
			return str(row.get("nome", id))
	return id


func _icon_of(id: String) -> String:
	for row in Catalog.STONES + Catalog.MATERIALS + Catalog.GEMS + Catalog.gem_grade_rows(self):
		if str(row.get("id", "")) == id:
			return str(row.get("icon", id))
	return id


func _abrir_oficina() -> void:
	var host := _overlay_host if _overlay_host != null else self
	var Factory := load("res://ui/oficina/oficina_factory.gd")
	if Factory != null:
		Factory.open_overlay(host)


func _go_back() -> void:
	closed.emit()
	if _standalone:
		get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		return
	queue_free()
