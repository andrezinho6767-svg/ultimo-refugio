extends RefCounted
## Abre o painel da Árvore da Linhagem.

const SCENE_PATH := "res://scenes/ui/Linhagem.tscn"
const PANEL_NAME := "LinhagemPanel"


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		return existing as Control
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var panel := packed.instantiate() as Control
	if panel == null:
		return null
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
