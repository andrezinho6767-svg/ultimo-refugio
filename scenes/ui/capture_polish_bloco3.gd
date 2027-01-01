extends SceneTree
## Captura Lobby e combate em 1280x720 e 2560x1440.

var out_dir: String = "/opt/cursor/artifacts"
var prefix: String = "bloco3"


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _snap(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute(out_dir)
		img.save_png(out_dir.path_join(fname))
		print("SNAP: " + fname + " " + str(img.get_width()) + "x" + str(img.get_height()))
	else:
		print("SNAP_FAIL: " + fname)


func _set_size(w: int, h: int) -> void:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)
	await _wait(4)


func _run() -> void:
	if OS.get_environment("BLOCO3_PREFIX") != "":
		prefix = OS.get_environment("BLOCO3_PREFIX")
	var save := root.get_node_or_null("SaveManager")
	if save != null:
		save.save_data["tutorial_visto"] = true
	await _set_size(1280, 720)
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	await _snap(prefix + "_lobby_1280.png")
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "mochila")
		await _wait(12)
		await _snap(prefix + "_mochila_1280.png")
		tabs.call("close_tab")
		tabs.call("open_tab", "ferreiro")
		await _wait(12)
		await _snap(prefix + "_forja_1280.png")
		tabs.call("close_tab")
		tabs.call("open_tab", "contas")
		await _wait(8)
		await _snap(prefix + "_contas_1280.png")
		tabs.call("close_tab")
	await _set_size(2560, 1440)
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	await _snap(prefix + "_lobby_2560.png")
	tabs = current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "habilidades")
		await _wait(12)
		await _snap(prefix + "_habilidades_2560.png")
	await _set_size(1280, 720)
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(18)
	await _snap(prefix + "_combate_1280.png")
	await _set_size(2560, 1440)
	await _wait(6)
	await _snap(prefix + "_combate_2560.png")
	print("CAPTURE_DONE")
	quit(0)
