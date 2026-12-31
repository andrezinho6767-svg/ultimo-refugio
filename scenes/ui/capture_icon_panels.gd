extends SceneTree
## Captura Mochila, Forja e Equipamentos com os ícones reais aplicados pelo adaptador.

const Boot := preload("res://ui/icons/icon_binder_boot.gd")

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


func _bind() -> void:
	var binder := Boot.ensure(self)
	if binder != null and binder.has_method("bind_now"):
		binder.call("bind_now")


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	if save != null:
		if save.has_method("reset_progress"):
			save.reset_progress()
		save.save_data["tutorial_visto"] = true
		save.save_data["nome"] = "Herói"
		save.save_data["classe"] = "warrior"
		save.save_data["nivel"] = 8
		save.save_data["ouro"] = 1850
	if inv != null:
		inv.ensure_ready()
		# Deixa um equipamento com gema para a Forja mostrar o ícone do soquete.
		var raw: Array = inv.get_raw_inventory()
		for i in raw.size():
			if raw[i] is Dictionary and str(raw[i].get("slot", "")) == "capacete":
				inv.select(i)
				break

	_bind()
	change_scene_to_file("res://scenes/ui/Bag.tscn")
	await _wait(10)
	_bind()
	await _wait(4)
	var bag := current_scene
	if bag != null:
		var slot := bag.find_child("Item_0", true, false)
		if slot != null and slot.has_method("setup_item") and inv != null:
			var first: ItemData = inv.get_item(0)
			if first != null:
				inv.select(0)
		var tip := bag.find_child("HoverTooltip", true, false)
		if tip != null and tip.has_method("show_item") and inv != null:
			var shown: ItemData = inv.get_item(0)
			if shown != null:
				tip.call("show_item", shown, Vector2(520, 140))
	await _wait(4)
	_bind()
	await _wait(2)
	await _snap("mochila_icones.png")

	change_scene_to_file("res://scenes/forge/Forge.tscn")
	await _wait(10)
	_bind()
	await _wait(4)
	await _snap("forja_icones.png")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	_bind()
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "heroi")
		await _wait(8)
		_bind()
		await _wait(3)
		var panel := tabs.find_child("CharacterEquipment", true, false)
		if panel != null and panel.has_method("select_slot"):
			panel.call("select_slot", "arma")
			await _wait(4)
			_bind()
			await _wait(2)
		await _snap("equipamentos_icones.png")
	quit(0)
