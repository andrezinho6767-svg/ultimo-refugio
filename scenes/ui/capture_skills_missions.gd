extends SceneTree
## Captura offscreen Habilidades, Missões (3 abas) e Consumíveis.

const SkillsFactory := preload("res://ui/skills/skills_factory.gd")
const MissionsFactory := preload("res://ui/missions/missions_factory.gd")
const ConsumablesFactory := preload("res://ui/consumables/consumables_factory.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")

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
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
		save.save_data["classe"] = "warrior"
		save.save_data["nivel"] = 1
	var inv := root.get_node_or_null("InventorySys")
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()

	var skills := SkillsFactory.instantiate_panel()
	root.add_child(skills)
	await _wait(8)
	ThemeBoot.ensure(self)
	await _wait(4)
	await _snap("painel_habilidades.png")
	skills.queue_free()
	await _wait(2)

	var missions := MissionsFactory.instantiate_panel()
	root.add_child(missions)
	await _wait(8)
	ThemeBoot.ensure(self)
	await _wait(3)
	await _snap("painel_missoes_diarias.png")
	missions.call("set_mode", "historia")
	await _wait(4)
	await _snap("painel_missoes_historia.png")
	missions.call("set_mode", "semanais")
	await _wait(4)
	await _snap("painel_missoes_semanais.png")
	missions.queue_free()
	await _wait(2)

	if ResourceLoader.exists("res://scenes/ui/Consumables.tscn"):
		var cons := ConsumablesFactory.instantiate_panel()
		root.add_child(cons)
		await _wait(8)
		ThemeBoot.ensure(self)
		await _wait(3)
		await _snap("painel_consumiveis.png")
		cons.queue_free()

	quit(0)
