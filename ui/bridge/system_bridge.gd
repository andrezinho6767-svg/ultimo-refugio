extends RefCounted
## Localiza managers de sistema sem editá-los.
## Se o arquivo ou o parse falhar, a UI fica em preview/indisponível.

static var last_error: Dictionary = {}


static func find(node_name: String, path: String) -> Node:
	last_error[node_name] = ""
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null(node_name)
		if existing != null:
			return existing
	if not ResourceLoader.exists(path):
		last_error[node_name] = "%s ainda não está nesta branch." % node_name
		return null
	var script: Variant = load(path)
	if script == null or not (script is GDScript):
		last_error[node_name] = "%s não carregou." % node_name
		return null
	var gd := script as GDScript
	if not gd.can_instantiate():
		last_error[node_name] = "%s não instancia (parse)." % node_name
		return null
	if gd.has_method("obter"):
		var mgr: Variant = gd.call("obter")
		if mgr is Node:
			_ensure_in_tree(mgr as Node, node_name)
			return mgr as Node
	last_error[node_name] = "%s.obter() indisponível." % node_name
	return null


static func arvore() -> Node:
	return find("ArvoreLinhagem", "res://scripts/systems/ArvoreLinhagem.gd")


static func trajes() -> Node:
	return find("TrajesManager", "res://scripts/systems/TrajesManager.gd")


static func metamorfose() -> Node:
	return find("MetamorfoseManager", "res://scripts/systems/MetamorfoseManager.gd")


static func error_of(node_name: String) -> String:
	return str(last_error.get(node_name, ""))


static func linhagem_api() -> Dictionary:
	var mgr := arvore()
	return {
		"ready": mgr != null,
		"nivel": mgr != null and mgr.has_method("nivel"),
		"upar": mgr != null and mgr.has_method("upar"),
		"bonus": mgr != null and mgr.has_method("bonus_total"),
		"erro": error_of("ArvoreLinhagem"),
	}


static func trajes_api() -> Dictionary:
	var mgr := trajes()
	return {
		"ready": mgr != null,
		"comprar": mgr != null and mgr.has_method("comprar"),
		"equipar": mgr != null and mgr.has_method("equipar"),
		"combo": mgr != null and mgr.has_method("bonus_ativo"),
		"erro": error_of("TrajesManager"),
	}


static func metamorfose_api() -> Dictionary:
	var mgr := metamorfose()
	return {
		"ready": mgr != null,
		"ativar": mgr != null and mgr.has_method("ativar"),
		"furia": mgr != null and "furia" in mgr,
		"erro": error_of("MetamorfoseManager"),
	}


static func pb_balance(host: Node) -> int:
	var eco := _node(host, "EconomyManager")
	if eco != null and eco.has_method("get_balance"):
		return int(eco.get_balance("pb"))
	var save := _node(host, "SaveManager")
	if save != null:
		var sd: Variant = save.get("save_data")
		if sd is Dictionary:
			return int((sd as Dictionary).get("pb", 0))
	return 0


static func crystal_balance(host: Node) -> int:
	var eco := _node(host, "EconomyManager")
	if eco != null and eco.has_method("get_balance"):
		return int(eco.get_balance("cristais"))
	var save := _node(host, "SaveManager")
	if save != null:
		var sd: Variant = save.get("save_data")
		if sd is Dictionary:
			return int((sd as Dictionary).get("cristais", 0))
	return 0


static func _node(host: Node, node_name: String) -> Node:
	if host != null:
		var found := host.get_node_or_null("/root/%s" % node_name)
		if found != null:
			return found
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		return tree.root.get_node_or_null(node_name)
	return null


static func _ensure_in_tree(mgr: Node, node_name: String) -> void:
	if mgr == null or mgr.is_inside_tree():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if tree.root.get_node_or_null(node_name) == null:
		mgr.name = node_name
		tree.root.add_child.call_deferred(mgr)
