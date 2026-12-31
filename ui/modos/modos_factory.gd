extends RefCounted
## Abre o painel JOGAR > Modos sobre o Lobby.

const PANEL_SCRIPT := preload("res://ui/modos/modos_panel.gd")
const PANEL_NAME := "ModosPanel"


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		return existing as Control
	var panel: Control = PANEL_SCRIPT.new()
	panel.name = PANEL_NAME
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(panel)
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	return panel


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		existing.queue_free()
