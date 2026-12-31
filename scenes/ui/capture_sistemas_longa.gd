extends SceneTree
## Captura Loteria, Árvore, Trajes, Lobby e aura da Metamorfose.

const LotteryFactory := preload("res://ui/lottery/lottery_factory.gd")
const LinhagemFactory := preload("res://ui/linhagem/linhagem_factory.gd")
const TrajesFactory := preload("res://ui/trajes/trajes_factory.gd")
const SkillsFactory := preload("res://ui/skills/skills_factory.gd")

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
		save.save_data["cristais"] = 800
		save.save_data["pb"] = 200
		save.save_data["classe"] = "warrior"
		save.save_data["eq"] = {
			"arma": {"plus": 9, "forge": 9, "evo": 2},
			"armadura": {"evo": 1},
			"capacete": {"evo": 1},
		}
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(3)

	var lottery := LotteryFactory.open_overlay(host)
	await _wait(6)
	await _snap("longa_loteria_4_caixas.png")
	if lottery != null and lottery.has_method("spin_once"):
		await lottery.spin_once(false)
		await _wait(4)
		await _snap("longa_loteria_giro_preview.png")
		lottery.queue_free()
	await _wait(2)

	var tree := LinhagemFactory.open_overlay(host)
	await _wait(6)
	await _snap("longa_arvore_linhagem.png")
	if tree != null:
		tree.queue_free()
	await _wait(2)

	var trajes := TrajesFactory.open_overlay(host)
	await _wait(4)
	if trajes != null:
		trajes.call("select_traje", "fenix")
		await _wait(3)
		await _snap("longa_trajes_fenix.png")
		trajes.call("select_traje", "celeste")
		await _wait(3)
		await _snap("longa_trajes_celeste.png")
		trajes.queue_free()
	await _wait(2)

	var skills := SkillsFactory.open_overlay(host)
	await _wait(6)
	await _snap("longa_habilidades_icones.png")
	if skills != null:
		skills.queue_free()

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	await _snap("longa_lobby_15_abas.png")
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "moedas")
		await _wait(6)
		await _snap("longa_lobby_aba_moedas.png")
		tabs.call("open_tab", "set")
		await _wait(6)
		await _snap("longa_lobby_aba_set.png")
		tabs.call("open_tab", "trajes")
		await _wait(6)
		await _snap("longa_lobby_aba_trajes.png")

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(18)
	await _snap("longa_combate_antes_meta.png")
	var bar := current_scene.find_child("BarraFuria", true, false) if current_scene != null else null
	if bar != null:
		bar.call("set_preview_furia", 100.0)
		bar.call("try_activate")
		await _wait(8)
		await _snap("longa_combate_metamorfose_aura.png")
	quit()
