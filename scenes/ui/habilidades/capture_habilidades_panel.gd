extends SceneTree
## Captura o preview do painel de Habilidades.

const PREVIEW_SCENE := "res://scenes/ui/habilidades/HabilidadesPreview.tscn"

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
	var packed := load(PREVIEW_SCENE) as PackedScene
	if packed == null:
		print("CAPTURE_FAIL preview")
		quit(1)
		return
	var preview := packed.instantiate()
	root.add_child(preview)
	await _wait(8)
	await _snap("painel_habilidades_guerreiro.png")

	var panel := preview.get_node_or_null("HabilidadesPanel")
	if panel != null:
		var ninja := panel.find_child("Class_ninja", true, false) as Button
		if ninja != null:
			ninja.pressed.emit()
			await _wait(4)
			await _snap("painel_habilidades_ninja.png")
		var passive := panel.find_child("PassiveSlot", true, false)
		if passive != null and passive.has_signal("slot_selected"):
			passive.slot_selected.emit(str(passive.get("skill_id")))
			await _wait(3)
			await _snap("painel_habilidades_passiva.png")
		if panel.has_method("close_panel"):
			panel.close_panel()
			await _wait(3)
			await _snap("painel_habilidades_fechado.png")
	quit(0)
