extends SceneTree
## Captura Transmog, Forja do Altar e Lobby com fundo 3D visível.

const TransmogFactory := preload("res://ui/transmog/transmog_factory.gd")
const ForgeFactory := preload("res://ui/forja/altar_factory.gd")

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
	await _wait(16)
	await _snap("ref_lobby_altar.png")
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(8)
		await _snap("ref_forja_altar_lobby.png")
		var forge := tabs.find_child("ForgeAltarPanel", true, false)
		if forge != null and forge.has_method("select_material"):
			forge.call("select_material", "pedra_9")
			forge.call("place_selected", "a")
			await _wait(3)
			await _snap("ref_forja_pedra_selecionada.png")
		tabs.call("close_tab")
		await _wait(3)
		var transmog := TransmogFactory.open_overlay(tabs)
		await _wait(6)
		await _snap("ref_transmog_warrior.png")
		if transmog != null:
			if transmog != null and transmog.has_method("select_class"):
				transmog.call("select_class", "archer")
				await _wait(3)
				await _snap("ref_transmog_archer.png")
				transmog.call("select_class", "ninja")
				transmog.call("apply_selected")
				await _wait(4)
				await _snap("ref_transmog_ninja_tint.png")
				transmog.call("select_class", "trojan")
				await _wait(3)
				await _snap("ref_transmog_trojan.png")
	quit()
