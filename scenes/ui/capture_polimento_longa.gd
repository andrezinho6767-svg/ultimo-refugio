extends SceneTree
## Captura as 15 abas do Lobby e os overlays principais.

const TabCatalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
const TransmogFactory := preload("res://ui/transmog/transmog_factory.gd")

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
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	await _snap("poli_lobby.png")
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs == null:
		quit()
		return
	for spec in TabCatalog.TABS:
		var tid := str(spec.get("id", ""))
		if tid == "mochila":
			continue
		tabs.call("open_tab", tid)
		await _wait(8)
		await _snap("poli_aba_%s.png" % tid)
		tabs.call("close_tab")
		await _wait(3)
	var transmog := TransmogFactory.open_overlay(tabs)
	await _wait(6)
	if transmog != null and transmog.has_method("select_class"):
		transmog.call("select_class", "archer")
		await _wait(3)
	await _snap("poli_transmog_retratos.png")
	change_scene_to_file("res://scenes/ui/Bag.tscn")
	await _wait(12)
	await _snap("poli_mochila.png")
	quit()
