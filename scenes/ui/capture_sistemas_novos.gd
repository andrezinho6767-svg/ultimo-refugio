extends SceneTree
## Captura Árvore, Trajes e barra de Metamorfose.

const LinhagemFactory := preload("res://ui/linhagem/linhagem_factory.gd")
const TrajesFactory := preload("res://ui/trajes/trajes_factory.gd")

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
		save.save_data["pb"] = 200
		save.save_data["cristais"] = 800
		save.save_data["classe"] = "warrior"
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(4)
	var tree := LinhagemFactory.open_overlay(host)
	await _wait(8)
	if tree != null and tree.has_method("try_upgrade_selected"):
		tree.call("try_upgrade_selected")
	await _wait(4)
	await _snap("sistemas_arvore.png")
	if tree != null:
		tree.queue_free()
	await _wait(3)

	var trajes := TrajesFactory.open_overlay(host)
	await _wait(6)
	if trajes != null:
		trajes.call("buy_selected")
		trajes.call("equip_selected")
	await _wait(4)
	await _snap("sistemas_trajes.png")
	if trajes != null:
		trajes.queue_free()
	host.queue_free()
	await _wait(3)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(14)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "set")
		await _wait(8)
		await _snap("lobby_aba_arvore.png")
		tabs.call("open_tab", "trajes")
		await _wait(8)
		await _snap("lobby_aba_trajes.png")

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(18)
	var bar := current_scene.find_child("BarraFuria", true, false) if current_scene != null else null
	if bar != null and bar.has_method("set_preview_furia"):
		bar.call("set_preview_furia", 100.0)
	await _wait(4)
	await _snap("combate_furia_cheia.png")
	if bar != null and bar.has_method("try_activate"):
		bar.call("try_activate")
	await _wait(4)
	await _snap("combate_metamorfose.png")
	print("CAPTURE_DONE")
	quit(0)
