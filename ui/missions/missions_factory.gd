extends RefCounted
## Abre o painel de Missões sem alterar o Lobby.
## Integração futura (NÃO aplicada neste PR):
##   const MissionsFactory := preload("res://ui/missions/missions_factory.gd")
##   MissionsFactory.open_overlay(self)
## Este painel deve prevalecer sobre ui/lobby/lobby_missions_panel.gd do PR #8.

const SCENE_PATH := "res://scenes/ui/Missions.tscn"


static func instantiate_panel() -> Control:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Control


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child("MissionsPanel", true, false)
	if existing != null:
		return existing as Control
	var panel := instantiate_panel()
	if panel == null:
		return null
	panel.name = "MissionsPanel"
	if panel is Control:
		(panel as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(panel)
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	return panel


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var existing := host.find_child("MissionsPanel", true, false)
	if existing != null:
		existing.queue_free()
