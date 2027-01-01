extends RefCounted
## Instancia o painel Loja/Mercado. Não liga o Lobby neste PR.

const SCENE_PATH := "res://scenes/ui/loja/LojaMercadoPanel.tscn"
const PANEL_NAME := "LojaMercadoPanel"


static func instantiate_panel() -> Control:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Control


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		return existing as Control
	var panel := instantiate_panel()
	if panel == null:
		return null
	panel.name = PANEL_NAME
	if panel is Control:
		(panel as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(panel)
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	return panel


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		var parent := existing.get_parent()
		if parent != null:
			parent.remove_child(existing)
		existing.queue_free()
