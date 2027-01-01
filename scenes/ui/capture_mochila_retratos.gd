extends SceneTree
## Captura Mochila overlay, retratos, ícones novos e transmog persistente.

const TransmogFactory := preload("res://ui/transmog/transmog_factory.gd")
const Palette := preload("res://ui/theme/class_palette.gd")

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
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "mochila")
		await _wait(10)
		await _snap("retrato_mochila_overlay.png")
		tabs.call("close_tab")
		await _wait(3)
		var transmog := TransmogFactory.open_overlay(tabs)
		await _wait(5)
		for class_id in ["warrior", "archer", "ninja", "trojan", "taoist"]:
			if transmog != null:
				transmog.call("select_class", class_id)
				await _wait(3)
			await _snap("retrato_%s.png" % class_id)
		if transmog != null:
			transmog.call("select_class", "ninja")
			transmog.call("apply_selected")
			await _wait(3)
			transmog.queue_free()
		await _wait(2)
		tabs.call("open_tab", "moedas")
		await _wait(4)
		await _snap("retrato_transmog_persiste_moedas.png")
		tabs.call("close_tab")
		var again := TransmogFactory.open_overlay(tabs)
		await _wait(4)
		await _snap("retrato_transmog_reaberto.png")
		if again != null:
			again.queue_free()
	_snap_icon("res://assets/icons/classes/monk.png", "icone_monk.png")
	_snap_icon("res://assets/icons/r/pedra-encaixada.png", "icone_pedra_encaixada.png")
	quit()


func _snap_icon(path: String, fname: String) -> void:
	if not ResourceLoader.exists(path):
		print("SNAP_FAIL: " + fname)
		return
	var tex := load(path) as Texture2D
	if tex == null:
		print("SNAP_FAIL: " + fname)
		return
	var img := tex.get_image()
	if img == null:
		print("SNAP_FAIL: " + fname)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	img.save_png(out_dir.path_join(fname))
	print("SNAP: " + fname)
