extends Node
## Injeta a barra de fúria no HUD de combate sem alterar sistemas.

const BAR_SCRIPT := preload("res://ui/hud/barra_furia.gd")
const AURA_SCRIPT := preload("res://ui/hud/metamorfose_aura.gd")
const BAR_NAME := "BarraFuria"
const AURA_NAME := "MetamorfoseAura"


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
	var combat := path.ends_with("Combat.tscn") or scene.get_node_or_null("HUD") != null
	var lobby := path.ends_with("Lobby.tscn") or scene.get_node_or_null("Hero") != null
	if not combat and not lobby:
		return
	if combat:
		var host: Node = scene.get_node_or_null("HUD")
		if host == null:
			host = scene
		if host.find_child(BAR_NAME, true, false) == null:
			var bar: Control = BAR_SCRIPT.new()
			bar.name = BAR_NAME
			host.add_child(bar)
	_sync_aura(scene)


func _sync_aura(scene: Node) -> void:
	var hero := _hero_of(scene)
	if hero == null:
		return
	var aura := hero.get_node_or_null(AURA_NAME)
	if aura == null:
		aura = AURA_SCRIPT.new()
		aura.name = AURA_NAME
		hero.add_child(aura)
	var bar := scene.find_child(BAR_NAME, true, false)
	var on := false
	var evo := 0
	if bar != null and bar.has_method("is_meta_active"):
		on = bool(bar.call("is_meta_active"))
		if bar.has_method("form_evo"):
			evo = int(bar.call("form_evo"))
	if aura.has_method("set_active"):
		aura.call("set_active", on, evo)


func _hero_of(scene: Node) -> Node3D:
	var player := scene.get_node_or_null("Player")
	if player is Node3D:
		return player as Node3D
	var hero := scene.get_node_or_null("Hero")
	if hero is Node3D:
		return hero as Node3D
	return null
