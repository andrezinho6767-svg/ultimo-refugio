extends SceneTree
## Captura o painel de Modos de Jogo sobre o fundo de floresta e sobre o Lobby.

const Factory := preload("res://scripts/ui/modos/modos_jogo_factory.gd")

var out_dir: String = "/opt/cursor/artifacts"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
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
	change_scene_to_file("res://scenes/ui/modos/ModosJogoPreview.tscn")
	await _wait(16)
	await _snap("modos_jogo_painel.png")

	var panel := current_scene.find_child("ModosJogoPanel", true, false) if current_scene != null else null
	if panel != null:
		var arena := panel.find_child("ModoBtn_arena", true, false) as Button
		if arena != null:
			arena.emit_signal("pressed")
			await _wait(4)
			await _snap("modos_jogo_arena_em_breve.png")
		var fechar := panel.find_child("ModosJogoFechar", true, false) as Button
		if fechar != null:
			fechar.emit_signal("pressed")
			await _wait(4)
			await _snap("modos_jogo_fechado.png")

	var save := root.get_node_or_null("SaveManager")
	if save != null:
		save.save_data["tutorial_visto"] = true
		save.save_data["classe"] = "archer"
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	var overlay := Factory.open_overlay(current_scene)
	await _wait(8)
	await _snap("modos_jogo_sobre_lobby.png")
	if overlay != null:
		var torre := overlay.find_child("ModoBtn_torre", true, false) as Button
		if torre != null:
			torre.emit_signal("pressed")
			await _wait(4)
			await _snap("modos_jogo_lobby_torre_em_breve.png")
	print("CAPTURE_DONE")
	quit(0)
