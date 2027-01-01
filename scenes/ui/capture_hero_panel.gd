extends SceneTree
## Captura o painel Herói sobre o Lobby, com fundo 30%.

const Factory := preload("res://scripts/ui/HeroPanelFactory.gd")

var out_dir: String = "/opt/cursor/artifacts"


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
		print("SNAP: " + fname)
	else:
		print("SNAP_FAIL: " + fname)


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	if save != null:
		save.save_data["tutorial_visto"] = true
		save.save_data["classe"] = "warrior"
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(18)
	await _snap("heroi_lobby_base.png")

	var host := current_scene
	if host == null:
		host = root
	var layer := CanvasLayer.new()
	layer.name = "HeroCaptureLayer"
	layer.layer = 20
	host.add_child(layer)
	var panel := Factory.open_overlay(layer)
	await _wait(8)
	await _snap("heroi_personagem.png")

	if panel != null and panel.has_method("preview_class"):
		panel.call("preview_class", "archer")
		await _wait(4)
		await _snap("heroi_classe_arqueiro.png")
		panel.call("preview_class", "ninja")
		await _wait(4)
		await _snap("heroi_classe_ninja.png")

	if panel != null and panel.has_method("select_slot"):
		panel.call("select_slot", "arma")
		await _wait(3)
		await _snap("heroi_slot_arma.png")

	if panel != null and panel.has_method("select_section"):
		panel.call("select_section", "habilidades")
		await _wait(4)
		await _snap("heroi_habilidades.png")
		panel.call("select_section", "trajes")
		await _wait(4)
		await _snap("heroi_trajes.png")
		panel.call("select_section", "personagem")
		await _wait(3)

	if panel != null and panel.has_method("close"):
		panel.call("close")
		await _wait(3)
		await _snap("heroi_fechado.png")
	quit()
