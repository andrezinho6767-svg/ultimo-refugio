extends SceneTree
## Captura as cinco seções do Painel Forja sobre um fundo de prévia.

const PANEL_SCENE := "res://scenes/ui/forja/ForjaPanel.tscn"
const Catalog := preload("res://scripts/ui/forja/forja_catalog.gd")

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
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and str(args[0]) != "":
		out_dir = str(args[0])

	if ResourceLoader.exists("res://scenes/lobby/Lobby.tscn"):
		change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		await _wait(16)
	else:
		var backdrop := ColorRect.new()
		backdrop.color = Color(0.18, 0.28, 0.34, 1)
		backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(backdrop)

	var packed := load(PANEL_SCENE) as PackedScene
	if packed == null:
		print("CAPTURE_FAIL load")
		quit(1)
		return
	var layer := CanvasLayer.new()
	layer.name = "ForjaCaptureLayer"
	layer.layer = 30
	root.add_child(layer)
	var panel := packed.instantiate() as Control
	layer.add_child(panel)
	await _wait(8)

	for section_id in Catalog.section_ids():
		panel.call("set_section", section_id)
		await _wait(4)
		await _snap("forja_painel_%s.png" % section_id)

	panel.call("set_target_item", {
		"nome": "Lâmina das Cinzas",
		"forge": 0,
		"qualidade": 0,
		"bencao": 0,
		"raridade": "Épico",
		"sockets": 0,
		"gems": [],
		"glyph": "La",
	})
	panel.call("set_section", "aprimorar")
	await _wait(3)
	await _snap("forja_painel_aprimorar_mais0.png")

	panel.call("close")
	await _wait(3)
	await _snap("forja_painel_fechado.png")
	quit()
