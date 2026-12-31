extends RefCounted
## Factory para abrir o painel de Consumíveis sem alterar o Lobby.
## Integração futura (NÃO aplicada neste PR):
##   const ConsumablesFactory := preload("res://ui/consumables/consumables_factory.gd")
##   ConsumablesFactory.open_overlay(self)  # a partir da Mochila ou de uma aba própria

const SCENE_PATH := "res://scenes/ui/Consumables.tscn"


static func instantiate_panel() -> Control:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Control


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child("ConsumablesPanel", true, false)
	if existing != null:
		return existing as Control
	var panel := instantiate_panel()
	if panel == null:
		return null
	panel.name = "ConsumablesPanel"
	if panel is Control:
		(panel as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(panel)
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	return panel


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var existing := host.find_child("ConsumablesPanel", true, false)
	if existing != null:
		existing.queue_free()
