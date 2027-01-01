extends SceneTree
## Captura o Lobby com Oficina (3 abas) e Herói abertos.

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
		save.save_data["classe"] = "warrior"
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	await _snap("lobby_altar.png")
	var lobby := current_scene
	var router := lobby.get_node_or_null("LobbyPainelRouter") if lobby != null else null
	if router == null:
		print("CAPTURE_FAIL: router ausente")
		quit(1)
		return
	router.call("open_oficina", "pedras")
	await _wait(8)
	await _snap("oficina_pedras.png")
	var oficina := lobby.find_child("OficinaPanel", true, false)
	if oficina != null and oficina.has_method("mostrar_aba"):
		oficina.call("mostrar_aba", "gemas")
		await _wait(4)
		await _snap("oficina_gemas.png")
		oficina.call("mostrar_aba", "materiais")
		await _wait(4)
		await _snap("oficina_materiais.png")
	router.call("open_heroi")
	await _wait(10)
	await _snap("heroi_painel.png")
	router.call("close_panel", "")
	await _wait(4)
	await _snap("lobby_apos_fechar.png")
	quit(0)
