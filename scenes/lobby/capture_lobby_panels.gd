extends SceneTree
## Captura screenshots offscreen dos 5 painéis dedicados do lobby.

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
		save.save_data["cristais"] = 45
		save.save_data["jade"] = 50
		save.save_data["nivel"] = 8
		save.save_data["pb"] = 2400
		save.save_data["melhor_onda"] = 16
		save.save_data["endless_ranking"] = [
			{"onda": 22, "mortes": 80, "classe": "ninja", "nivel": 12, "afixos": 7},
			{"onda": 16, "mortes": 55, "classe": str(save.save_data.get("classe", "warrior")), "nivel": 8, "afixos": 5},
			{"onda": 9, "mortes": 31, "classe": "archer", "nivel": 5, "afixos": 3},
		]
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "loja")
		await _wait(8)
		await _snap("lobby_painel_loja.png")
		tabs.call("open_tab", "loteria")
		await _wait(8)
		await _snap("lobby_painel_loteria.png")
		tabs.call("open_tab", "missoes")
		await _wait(8)
		await _snap("lobby_painel_missoes.png")
		tabs.call("open_tab", "ranking")
		await _wait(8)
		await _snap("lobby_painel_ranking.png")
		tabs.call("open_tab", "contas")
		await _wait(8)
		await _snap("lobby_painel_contas.png")
	quit(0)
