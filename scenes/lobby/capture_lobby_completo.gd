extends SceneTree
## Captura os painéis principais do Lobby após o polimento visual.

var out_dir: String = "/opt/cursor/artifacts"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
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
		print("SNAP: " + fname)
	else:
		print("SNAP_FAIL: " + fname)


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	if save != null:
		save.save_data["tutorial_visto"] = true
		save.save_data["ouro"] = 1850
		save.save_data["cristais"] = 800
		save.save_data["jade"] = 50
		save.save_data["nivel"] = 8
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	await _snap("lobby_completo_abas.png")
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "moedas")
		await _wait(8)
		await _snap("lobby_completo_moedas.png")
		tabs.call("open_tab", "loteria")
		await _wait(8)
		await _snap("lobby_completo_loteria.png")
		tabs.call("open_tab", "habilidades")
		await _wait(8)
		await _snap("lobby_completo_habilidades.png")
		tabs.call("open_tab", "missoes")
		await _wait(8)
		await _snap("lobby_completo_missoes.png")
		tabs.call("close_tab")
		await _wait(4)
		tabs.call("open_tab", "mochila")
		await _wait(14)
		await _snap("lobby_completo_mochila.png")
		if current_scene != null and current_scene.has_method("_go_back"):
			current_scene.call("_go_back")
			await _wait(12)
		tabs = current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
		if tabs != null:
			tabs.call("open_tab", "ferreiro")
			await _wait(14)
			await _snap("lobby_completo_forja.png")
	print("CAPTURE_DONE")
	quit(0)
