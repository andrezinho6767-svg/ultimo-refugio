extends SceneTree
## Captura Mochila, tooltip, Forja com painel de quantidade e Equipamentos.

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
	var inv := root.get_node_or_null("InventorySys")
	if save != null:
		if save.has_method("reset_progress"):
			save.reset_progress()
		save.save_data["tutorial_visto"] = true
		save.save_data["nome"] = "Herói"
		save.save_data["classe"] = "warrior"
		save.save_data["ouro"] = 1850
	if inv != null:
		inv.ensure_ready()
		inv.select(0)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "heroi")
		await _wait(10)
		ThemeBoot.ensure(self)
		await _wait(6)
		var panel := tabs.find_child("CharacterEquipment", true, false)
		if panel != null and panel.has_method("select_slot"):
			panel.call("select_slot", "arma")
			await _wait(8)
		await _snap("depois_equipamentos.png")
		tabs.call("close_tab")
		await _wait(3)
		tabs.call("open_tab", "mochila")
		await _wait(14)

	ThemeBoot.ensure(self)
	await _wait(6)
	var bag := current_scene
	if bag != null:
		var tip := bag.find_child("HoverTooltip", true, false)
		if tip != null and tip.has_method("show_item") and inv != null:
			var shown: ItemData = inv.get_item(0)
			if shown != null:
				tip.call("show_item", shown, Vector2(430, 360))
	await _wait(8)
	await _snap("depois_tooltip.png")
	if bag != null:
		var tip2 := bag.find_child("HoverTooltip", true, false)
		if tip2 != null and tip2.has_method("hide_tip"):
			tip2.call("hide_tip")
		var tip_art := bag.find_child("IconTipArt", true, false) as CanvasItem
		if tip_art != null:
			tip_art.visible = false
	await _wait(4)
	await _snap("depois_mochila.png")

	change_scene_to_file("res://scenes/forge/Forge.tscn")
	await _wait(14)
	ThemeBoot.ensure(self)
	await _wait(6)
	var host := root.get_node_or_null("VisualThemeBoot/QuantityHost")
	if host != null:
		var qpanel: QuantityPanel = host.call("panel")
		if qpanel != null:
			qpanel.open_for("Fundir Pedras", func() -> int: return 4, func(n: int) -> int: return n, 1, "fusões")
	await _wait(6)
	await _snap("depois_forja.png")
	quit(0)
