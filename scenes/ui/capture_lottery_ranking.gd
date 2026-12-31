extends SceneTree
## Captura Loteria antes/depois do giro, painel de quantidade e Ranking.

const LotteryFactory := preload("res://ui/lottery/lottery_factory.gd")
const RankingFactory := preload("res://ui/ranking/ranking_factory.gd")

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
		if save.has_method("reset_progress"):
			save.reset_progress()
		save.save_data["tutorial_visto"] = true
		save.save_data["nome"] = "Herói"
		save.save_data["classe"] = "warrior"
		save.save_data["cristais"] = 800
		save.save_data["ouro"] = 300
		save.save_data["pb"] = 0
		save.save_data["torre"] = 12
		save.save_data["nivel"] = 4

	var host := Control.new()
	host.name = "CaptureHost"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(4)

	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()
	var lottery := LotteryFactory.open_overlay(host)
	await _wait(8)
	await _snap("loteria_antes.png")
	await _snap("loteria_4_caixas.png")
	if lottery != null and lottery.has_method("select_box"):
		lottery.call("select_box", "lendaria")
	await _wait(4)
	await _snap("loteria_caixa_lendaria.png")
	if lottery != null and lottery.has_method("select_box"):
		lottery.call("select_box", "comum")
	await _wait(2)
	if lottery != null and lottery.has_method("spin_once"):
		await lottery.spin_once(true)
	await _wait(6)
	await _snap("loteria_depois.png")
	if lottery != null:
		lottery.call("open_quantity")
	await _wait(6)
	await _snap("loteria_quantidade.png")
	if lottery != null:
		var qty := lottery.find_child("LotteryQuantity", true, false)
		if qty != null and qty.has_method("cancel"):
			qty.call("cancel")
		lottery.queue_free()
	await _wait(4)

	RankingFactory.open_overlay(host)
	await _wait(8)
	await _snap("ranking.png")
	print("CAPTURE_DONE")
	quit(0)
