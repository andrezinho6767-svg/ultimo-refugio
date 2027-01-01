class_name MochilaFactory
extends RefCounted
## Instancia o painel da Mochila sem ligar o Lobby.
## A aba Mochila do Lobby continua no overlay antigo até a unificação.

const PANEL_SCENE := preload("res://scenes/ui/mochila/MochilaPanel.tscn")
const PANEL_NAME := "MochilaPanel"


static func instantiate_panel() -> Control:
	var packed := PANEL_SCENE
	if packed == null:
		push_warning("MochilaFactory: MochilaPanel.tscn não carregou")
		return null
	var panel := packed.instantiate() as Control
	if panel == null:
		push_warning("MochilaFactory: falha ao instanciar MochilaPanel")
		return null
	panel.name = PANEL_NAME
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	return panel


static func open_overlay(host: Node, items: Array = []) -> Control:
	## Pronto para o Lobby chamar depois. Esta branch não altera lobby_tabs.gd.
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		if not items.is_empty() and existing.has_method("set_items"):
			existing.call("set_items", items)
		return existing as Control
	var panel := instantiate_panel()
	if panel == null:
		return null
	host.add_child(panel)
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	if panel.has_method("set_use_mock_if_empty"):
		panel.call("set_use_mock_if_empty", items.is_empty())
	if not items.is_empty() and panel.has_method("set_items"):
		panel.call("set_items", items)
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
