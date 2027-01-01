extends RefCounted
## Abre o painel Herói isolado. O Lobby pode chamar isto depois, sem este arquivo alterar as abas.

const PANEL_SCENE := preload("res://scenes/ui/HeroPanel.tscn")
const PANEL_NAME := "HeroPanel"


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	close_overlay(host)
	var panel := PANEL_SCENE.instantiate() as Control
	panel.name = PANEL_NAME
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(panel)
	panel.name = PANEL_NAME
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	if panel.has_method("open"):
		panel.call("open")
	return panel


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var panel := host.find_child(PANEL_NAME, true, false)
	if panel != null:
		var parent := panel.get_parent()
		if parent != null:
			parent.remove_child(panel)
		panel.queue_free()
