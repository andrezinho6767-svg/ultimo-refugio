extends SceneTree
## Abre todas as cenas .tscn e registra erros de carga.
## Erros de parse de sistemas são listados à parte pelo chamador.

var opened := 0
var failed := 0
var paths: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_collect("res://", paths)
	paths.sort()
	for path in paths:
		var packed := load(path) as PackedScene
		if packed == null:
			failed += 1
			print("SCENE_FAIL load ", path)
			continue
		var node := packed.instantiate()
		if node == null:
			failed += 1
			print("SCENE_FAIL instantiate ", path)
			continue
		root.add_child(node)
		await _wait(2)
		opened += 1
		print("SCENE_OK ", path, " root=", node.name)
		root.remove_child(node)
		node.free()
		await _wait(1)
	print("SCENES opened=%d failed=%d total=%d" % [opened, failed, paths.size()])
	quit(0 if failed == 0 else 1)


func _collect(dir_path: String, out: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var child := dir_path.path_join(name)
		if dir.current_is_dir():
			if name != ".godot":
				_collect(child, out)
		elif name.ends_with(".tscn"):
			out.append(child)
		name = dir.get_next()
	dir.list_dir_end()
