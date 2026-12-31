extends Node
## Sobe o adaptador de ícones para /root e o mantém entre cenas.
## Não exige autoload em project.godot.

const BINDER_SCRIPT := preload("res://ui/icons/icon_panel_binder.gd")
const BOOT_NAME := "IconBinderBoot"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_promote")


func _promote() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var existing := tree.root.get_node_or_null(BOOT_NAME)
	if existing != null and existing != self:
		queue_free()
		return
	if get_parent() != tree.root:
		var parent := get_parent()
		if parent != null:
			parent.remove_child(self)
		tree.root.add_child(self)
	name = BOOT_NAME
	_ensure_binder()


func _ensure_binder() -> void:
	if get_node_or_null("IconPanelBinder") != null:
		return
	var binder: Node = BINDER_SCRIPT.new()
	binder.name = "IconPanelBinder"
	add_child(binder)


static func ensure(tree: SceneTree) -> Node:
	if tree == null:
		return null
	var boot := tree.root.get_node_or_null(BOOT_NAME)
	if boot == null:
		boot = load("res://ui/icons/icon_binder_boot.gd").new()
		boot.name = BOOT_NAME
		tree.root.add_child.call_deferred(boot)
	if boot.is_inside_tree() and boot.has_method("_ensure_binder"):
		boot.call("_ensure_binder")
	var binder := boot.get_node_or_null("IconPanelBinder") if boot.is_inside_tree() else null
	if binder != null and binder.has_method("bind_now"):
		binder.call("bind_now")
	return binder
