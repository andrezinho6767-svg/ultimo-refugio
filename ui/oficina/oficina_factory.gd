extends RefCounted
## Abre a Oficina v99 sobre o Lobby.

const PANEL_NAME := "OficinaPanel"
const PanelScript := preload("res://ui/oficina/oficina_panel.gd")


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		return existing as Control
	var panel: Control = PanelScript.new()
	panel.name = PANEL_NAME
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var altar := host.find_child("ForgeAltarPanel", true, false) as CanvasItem
	if altar != null:
		altar.visible = false
		panel.set_meta("restore_altar", true)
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
	var altar := host.find_child("ForgeAltarPanel", true, false) as CanvasItem
	if altar != null:
		altar.visible = true
