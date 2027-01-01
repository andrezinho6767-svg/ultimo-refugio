extends RefCounted
## Instancia o painel de Habilidades sem alterar o Lobby.
## Ligação futura (ainda não aplicada):
##   const Factory := preload("res://scripts/ui/habilidades/habilidades_factory.gd")
##   Factory.open_overlay(host)

const SCENE_PATH := "res://scenes/ui/habilidades/HabilidadesPanel.tscn"
const PANEL_NAME := "HabilidadesPanelNovo"


static func instantiate_panel() -> Control:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Control


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing is Control:
		(existing as Control).visible = true
		if existing.has_method("open_panel"):
			existing.call("open_panel")
		return existing as Control
	var panel := instantiate_panel()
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
		var parent := existing.get_parent()
		if parent != null:
			parent.remove_child(existing)
		existing.queue_free()
