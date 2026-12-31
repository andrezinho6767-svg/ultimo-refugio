extends Node
## Injeta a barra de fúria no HUD de combate sem alterar sistemas.

const BAR_SCRIPT := preload("res://ui/hud/barra_furia.gd")
const BAR_NAME := "BarraFuria"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(_delta: float) -> void:
	_ensure()


func _ensure() -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var scene := tree.current_scene
	var path := str(scene.scene_file_path)
	if not path.ends_with("Combat.tscn") and scene.get_node_or_null("HUD") == null:
		return
	var host: Node = scene.get_node_or_null("HUD")
	if host == null:
		host = scene
	if host.find_child(BAR_NAME, true, false) != null:
		return
	var bar: Control = BAR_SCRIPT.new()
	bar.name = BAR_NAME
	host.add_child(bar)
