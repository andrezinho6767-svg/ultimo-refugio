extends SceneTree
## Captura o painel isolado da Mochila para artefato visual.

const PREVIEW_SCENE := "res://scenes/ui/mochila/MochilaPreview.tscn"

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
	DirAccess.make_dir_recursive_absolute(out_dir)
	change_scene_to_file(PREVIEW_SCENE)
	await _wait(10)
	await _snap("mochila_painel_todos.png")
	var panel := current_scene.find_child("MochilaPanel", true, false) if current_scene != null else null
	if panel != null:
		if panel.has_method("set_filter"):
			panel.call("set_filter", "equipamento")
			await _wait(4)
			await _snap("mochila_painel_equipamentos.png")
		if panel.has_method("select_item"):
			panel.call("select_item", "mock_luvas")
			await _wait(4)
			await _snap("mochila_painel_detalhe_luvas.png")
			panel.call("select_item", "mock_espada")
			await _wait(3)
			await _snap("mochila_painel_item_equipado.png")
		if panel.has_method("set_filter"):
			panel.call("set_filter", "consumivel")
			await _wait(4)
			await _snap("mochila_painel_consumiveis.png")
			panel.call("set_filter", "material")
			await _wait(4)
			await _snap("mochila_painel_materiais.png")
		if panel.has_method("close_panel"):
			panel.call("close_panel")
			await _wait(4)
			await _snap("mochila_painel_fechado.png")
	quit()
