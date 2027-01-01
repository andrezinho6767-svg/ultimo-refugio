extends SceneTree
## Captura as abas do painel Loja/Mercado para artefato visual.

const Factory := preload("res://scripts/ui/loja/loja_factory.gd")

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
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)

	var layer := CanvasLayer.new()
	layer.name = "LojaCaptureLayer"
	layer.layer = 20
	root.add_child(layer)

	var host := Control.new()
	host.name = "CaptureHost"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(host)
	await _wait(3)

	var panel := Factory.open_overlay(host)
	await _wait(8)
	await _snap("loja_mercado_lobby.png")

	if panel != null:
		panel.call("select_tab", "oficina")
	await _wait(4)
	await _snap("loja_oficina_lobby.png")

	if panel != null:
		panel.call("select_tab", "loteria")
	await _wait(4)
	await _snap("loja_loteria_lobby.png")

	if panel != null:
		panel.call("select_tab", "moedas")
	await _wait(4)
	await _snap("loja_moedas_lobby.png")

	if panel != null:
		panel.call("select_tab", "mercado")
		var card := panel.find_child("MarketCard_pocao_vida", true, false)
		if card != null and card.has_signal("card_selected"):
			card.emit_signal("pressed")
	await _wait(4)
	await _snap("loja_mercado_selecionado_lobby.png")

	print("LOJA_CAPTURE done")
	quit(0)
