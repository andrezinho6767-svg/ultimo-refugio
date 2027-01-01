extends SceneTree
## Abre Mochila e Forja pelo Lobby e confere que os slots foram criados sem Nil.

var passed := 0
var failed := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var packed := load("res://scenes/ui/ItemSlot.tscn") as PackedScene
	check(packed != null, "ItemSlot.tscn carrega")
	if packed != null:
		var probe := packed.instantiate()
		check(probe != null, "ItemSlot.tscn instancia")
		check(probe != null and probe.has_method("setup_item"), "Root do ItemSlot tem setup_item")
		check(probe != null and probe.get_script() != null and str(probe.get_script().resource_path).ends_with("ItemSlotButton.gd"),
			"Root do ItemSlot usa ItemSlotButton.gd")
		if probe != null:
			probe.free()

	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	check(save != null and inv != null, "Autoloads de save e inventário presentes")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
	if inv != null:
		inv.ensure_ready()

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(14)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs == null:
		_finish()
		return

	tabs.call("open_tab", "mochila")
	await _wait(16)
	var bag_overlay := current_scene.find_child("BagOverlay", true, false) if current_scene != null else null
	check(bag_overlay != null, "Lobby abre a Mochila")
	var grid := bag_overlay.find_child("GridContainer", true, false) if bag_overlay != null else null
	var bag_slots := 0
	if grid != null:
		for child in grid.get_children():
			if child.has_method("setup_item"):
				bag_slots += 1
	check(bag_slots >= 8, "Mochila criou slots com ItemSlotButton (%d)" % bag_slots)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	tabs = current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "Lobby voltou para abrir o Ferreiro")
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(16)
	var altar := current_scene.find_child("ForgeAltarPanel", true, false) if current_scene != null else null
	check(altar != null, "Lobby abre a Forja")
	var forge_slots := 0
	if altar != null and altar.find_child("StoneGrid", true, false) != null:
		forge_slots = altar.find_child("StoneGrid", true, false).get_child_count()
	check(forge_slots >= 1, "Forja criou slots de equipamento (%d)" % forge_slots)
	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
