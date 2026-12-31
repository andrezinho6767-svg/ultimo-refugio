extends CanvasLayer
## Diálogo de confirmação para sair, vender e gastar cristais.

signal decided(ok: bool)

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Prefs := preload("res://ui/telas/visual_prefs.gd")

var _title: Label
var _body: Label
var _ok: Button
var _cancel: Button
var _resolved: bool = false


func _ready() -> void:
	name = "ConfirmDialog"
	layer = 140
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func setup(title: String, body: String, ok_text: String = "", cancel_text: String = "") -> void:
	if _title == null:
		_build()
	_title.text = title
	_body.text = body
	_ok.text = ok_text if ok_text != "" else Prefs.t("Confirmar", "Confirm")
	_cancel.text = cancel_text if cancel_text != "" else Prefs.t("Cancelar", "Cancel")


func _build() -> void:
	if get_child_count() > 0:
		return
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.07, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "ConfirmPanel"
	panel.custom_minimum_size = Vector2(460, 220)
	ThemeKit.style_panel(panel)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	_title = Label.new()
	_title.name = "ConfirmTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_title, true)
	box.add_child(_title)

	_body = Label.new()
	_body.name = "ConfirmBody"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_body, false)
	box.add_child(_body)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)

	_cancel = Button.new()
	_cancel.name = "ConfirmCancel"
	_cancel.custom_minimum_size = Vector2(150, 40)
	ThemeKit.style_button(_cancel, false)
	_cancel.pressed.connect(func() -> void: _finish(false))
	row.add_child(_cancel)

	_ok = Button.new()
	_ok.name = "ConfirmOk"
	_ok.custom_minimum_size = Vector2(150, 40)
	ThemeKit.style_button(_ok, true)
	_ok.pressed.connect(func() -> void: _finish(true))
	row.add_child(_ok)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_finish(false)
		get_viewport().set_input_as_handled()


func _finish(ok: bool) -> void:
	if _resolved:
		return
	_resolved = true
	decided.emit(ok)
	queue_free()


static func ask(tree: SceneTree, title: String, body: String) -> bool:
	if tree == null:
		return false
	var existing := tree.root.find_child("ConfirmDialog", true, false)
	if existing != null:
		existing.queue_free()
	var dlg: CanvasLayer = load("res://ui/telas/confirm_dialog.gd").new()
	tree.root.add_child.call_deferred(dlg)
	await tree.process_frame
	if not dlg.is_inside_tree():
		await tree.process_frame
	dlg.call("setup", title, body)
	var ok: bool = await dlg.decided
	return ok
