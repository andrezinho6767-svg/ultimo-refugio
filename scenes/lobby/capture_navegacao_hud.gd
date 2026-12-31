extends SceneTree
## Captura o Lobby com HUD e o painel JOGAR > Modos, com o altar visível.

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
		save.save_data["nivel"] = 55
		save.save_data["energia"] = 10
		save.save_data["fase"] = 38
		save.save_data["classe"] = "archer"
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	await _snap("nav_lobby_hud.png")
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "jogar")
		await _wait(10)
		await _snap("nav_jogar_modos.png")
		var modos := tabs.find_child("ModosPanel", true, false)
		if modos != null:
			var montanhas := modos.find_child("Cenario_montanhas", true, false) as Button
			if montanhas != null:
				montanhas.emit_signal("pressed")
				await _wait(4)
				await _snap("nav_jogar_modos_montanhas.png")
			var torre := modos.find_child("Sub_torre", true, false) as Button
			if torre != null:
				torre.emit_signal("pressed")
				await _wait(4)
				await _snap("nav_jogar_torre.png")
	print("CAPTURE_DONE")
	quit(0)
