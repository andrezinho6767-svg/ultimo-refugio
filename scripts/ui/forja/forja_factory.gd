class_name ForjaFactory
extends RefCounted
## Instancia o Painel Forja. Não abre sozinho no Lobby: o integrador chama daqui.

const SCENE_PATH := "res://scenes/ui/forja/ForjaPanel.tscn"
const PANEL_NAME := "ForjaPanel"


static func instantiate_panel() -> Control:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Control


static func open_overlay(host: Node, section: String = "aprimorar") -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		if existing.has_method("open"):
			existing.call("open", section)
		return existing as Control
	var panel := instantiate_panel()
	if panel == null:
		return null
	panel.name = PANEL_NAME
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(panel)
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	if panel.has_method("open"):
		panel.call("open", section)
	return panel


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		if existing.has_method("close"):
			existing.call("close")
		var parent := existing.get_parent()
		if parent != null:
			parent.remove_child(existing)
		existing.queue_free()
