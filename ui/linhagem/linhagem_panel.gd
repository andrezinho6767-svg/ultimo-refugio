extends Control
## Painel AR da Árvore da Linhagem: nós, níveis, custo em PB e conexões.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Catalog := preload("res://ui/linhagem/linhagem_catalog.gd")
const TreeDraw := preload("res://ui/linhagem/linhagem_tree.gd")
const Bridge := preload("res://ui/bridge/system_bridge.gd")
const HoldAction := preload("res://ui/quantity/hold_action.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")

var _overlay_host: Node = null
var _standalone: bool = true
var _selected: String = "raiz"
var _tree: Control
var _detail: Label
var _status: Label
var _pb: Label
var _upgrade: Button
var _nodes: Dictionary = {}


func _ready() -> void:
	name = "LinhagemPanel"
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


func select_node(id: String) -> void:
	_selected = id
	refresh()


func try_upgrade_selected() -> bool:
	var result := Catalog.try_upgrade(self, _selected)
	_status.text = str(result.get("msg", "Nó atualizado." if bool(result.get("ok", false)) else "Não foi possível upar."))
	if _tree != null:
		_tree.queue_redraw()
	refresh()
	return bool(result.get("ok", false))


func refresh() -> void:
	if _pb != null:
		_pb.text = "PB: %d" % Bridge.pb_balance(self)
	if _tree != null:
		_tree.host = self
		_tree.queue_redraw()
	_layout_nodes()
	var row := Catalog.node_by_id(_selected)
	var lv := Catalog.level_of(self, _selected)
	var state := Catalog.state_of(self, _selected)
	if _detail != null:
		_detail.text = "%s  ·  nível %d/%d  ·  %s  ·  próximo %d PB\n%s" % [
			str(row.get("nome", "")), lv, int(row.get("max", 10)), state, Catalog.cost_of(self, _selected), Catalog.bonus_text(self)
		]
	if _upgrade != null:
		_upgrade.text = "Subir %s" % str(row.get("nome", ""))
		_upgrade.disabled = state == "bloqueado" or lv >= int(row.get("max", 10))
		ThemeKit.style_button(_upgrade, true)
	if _status != null and (_status.text == "" or _status.text.begins_with("Árvore")):
		if Bridge.arvore() != null:
			_status.text = "Árvore ligada a ArvoreLinhagem. Segure para subir vários níveis."
		else:
			_status.text = "Árvore em preview. %s" % Bridge.error_of("ArvoreLinhagem")


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = ThemeKit.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "LinhagemShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 20
	shell.offset_top = 12
	shell.offset_right = -20
	shell.offset_bottom = -12
	ThemeKit.style_panel(shell)
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = Icons.texture_for_material("pb")
	head.add_child(icon)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	var title := Label.new()
	title.name = "Title"
	title.text = "Árvore da Linhagem"
	ThemeKit.style_label(title, true)
	titles.add_child(title)
	_pb = Label.new()
	_pb.name = "PbBalance"
	ThemeKit.style_label(_pb, false)
	titles.add_child(_pb)
	var back := Button.new()
	back.text = "Voltar"
	back.pressed.connect(_go_back)
	ThemeKit.style_button(back, false)
	head.add_child(back)

	var canvas := Control.new()
	canvas.name = "TreeCanvas"
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.custom_minimum_size = Vector2(0, 360)
	root.add_child(canvas)
	_tree = TreeDraw.new()
	_tree.name = "TreeLinks"
	canvas.add_child(_tree)
	for row in Catalog.NOS:
		var btn := Button.new()
		var id := str(row.get("id", ""))
		btn.name = "Node_%s" % id
		btn.custom_minimum_size = Vector2(108, 72)
		btn.pressed.connect(select_node.bind(id))
		canvas.add_child(btn)
		_nodes[id] = btn

	_detail = Label.new()
	_detail.name = "NodeDetail"
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_detail, false)
	root.add_child(_detail)
	_upgrade = Button.new()
	_upgrade.name = "UpgradeNode"
	ThemeKit.style_button(_upgrade, true)
	root.add_child(_upgrade)
	HoldAction.attach(_upgrade, func() -> void: try_upgrade_selected(), _on_hold)
	HoldAction.disconnect_pressed(_upgrade)
	_status = Label.new()
	_status.name = "LinhagemStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	root.add_child(_status)
	canvas.resized.connect(_layout_nodes)


func _layout_nodes() -> void:
	var canvas := find_child("TreeCanvas", true, false) as Control
	if canvas == null:
		return
	for row in Catalog.NOS:
		var id := str(row.get("id", ""))
		var btn := _nodes.get(id) as Button
		if btn == null:
			continue
		var pos: Vector2 = row.get("pos", Vector2(0.5, 0.5))
		btn.position = Vector2(pos.x * canvas.size.x - 54, pos.y * canvas.size.y - 36)
		var state := Catalog.state_of(self, id)
		var lv := Catalog.level_of(self, id)
		btn.text = "%s\n%d/%d" % [str(row.get("nome", id)), lv, int(row.get("max", 10))]
		btn.icon = Catalog.icon_for(id)
		btn.expand_icon = true
		var selected := id == _selected
		ThemeKit.style_button(btn, selected)
		if selected:
			btn.pivot_offset = btn.size * 0.5
			var tw := create_tween()
			tw.tween_property(btn, "scale", Vector2(1.04, 1.04), 0.08)
			tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
		if state == "bloqueado":
			btn.modulate = Color(0.62, 0.62, 0.66, 0.85)
		elif state == "disponivel":
			btn.modulate = Color(0.85, 0.95, 1.0, 1.0)
		else:
			btn.modulate = Color(1.0, 0.94, 0.72, 1.0)


func _on_hold() -> void:
	for _i in 10:
		if not try_upgrade_selected():
			break


func _go_back() -> void:
	closed.emit()
	if _standalone:
		get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		return
	queue_free()
