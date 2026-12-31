extends SceneTree
## Captura Lobby, painéis principais, quantidade e feedback.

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
	await _wait(18)
	await _snap("polish2_lobby.png")
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs == null:
		quit(1)
		return
	var shots := {
		"mochila": "polish2_mochila.png",
		"ferreiro": "polish2_forja.png",
		"loteria": "polish2_loteria.png",
		"trajes": "polish2_trajes.png",
		"set": "polish2_arvore.png",
		"ranking": "polish2_ranking.png",
		"missoes": "polish2_missoes.png",
		"habilidades": "polish2_habilidades.png",
		"heroi": "polish2_heroi.png",
	}
	for tid in shots.keys():
		tabs.call("open_tab", tid)
		await _wait(14)
		await _snap(str(shots[tid]))
		if tid == "trajes":
			TransmogFactory.open_overlay(tabs)
			await _wait(10)
			await _snap("polish2_transmog.png")
			TransmogFactory.close_overlay(tabs)
			await _wait(2)
		if tid == "ferreiro":
			var altar := current_scene.find_child("ForgeAltarPanel", true, false)
			if altar != null and altar.has_method("try_forge"):
				altar.call("try_forge")
				await _wait(4)
				await _snap("polish2_forja_feedback.png")
		if tid == "loteria":
			var lottery := current_scene.find_child("LotteryPanel", true, false)
			if lottery != null and lottery.has_method("spin_batch"):
				lottery.call("spin_batch", 1, true)
				await _wait(8)
				await _snap("polish2_loteria_abertura.png")
		tabs.call("close_tab")
		await _wait(3)

	var host := root.get_node_or_null("VisualThemeBoot/QuantityHost")
	var qpanel = host.call("panel") if host != null else null
	if qpanel != null:
		qpanel.open_for("Quantidade", func() -> int: return 20)
		await _wait(6)
		await _snap("polish2_quantidade.png")
		qpanel.cancel()

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(18)
	await _snap("polish2_metamorfose.png")
	print("CAPTURE_DONE")
	quit(0)
