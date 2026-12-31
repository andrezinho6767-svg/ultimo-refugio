class_name V99Factory
extends RefCounted
## Abre o hub v99 como overlay, sem alterar lobby_tabs.gd.

const HUB_SCENE := preload("res://scenes/ui/v99/V99Hub.tscn")
const HUB_NAME := "V99HubOverlay"


static func open_overlay(host: Node, panel_id: String = "bencao") -> Control:
	if host == null:
		return null
	var tree: SceneTree = host.get_tree()
	if tree == null:
		return null
	var existing: Node = tree.root.get_node_or_null(HUB_NAME)
	if existing != null:
		existing.queue_free()
	var hub := HUB_SCENE.instantiate() as Control
	if hub == null:
		push_warning("V99Factory: V99Hub.tscn não instanciou")
		return null
	hub.name = HUB_NAME
	if hub.has_method("setup_as_overlay"):
		hub.call("setup_as_overlay")
	tree.root.add_child(hub)
	if hub.has_method("open_panel"):
		hub.call("open_panel", panel_id)
	return hub


static func close_overlay(host: Node) -> void:
	if host == null or host.get_tree() == null:
		return
	var existing: Node = host.get_tree().root.get_node_or_null(HUB_NAME)
	if existing != null:
		existing.queue_free()
