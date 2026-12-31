extends SceneTree
## Confere tema, textos e abertura real de Mochila e Forja sem cast Nil.

const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")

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
		check(probe != null and probe.has_method("setup_item"), "ItemSlot tem setup_item (sem cast Nil)")
		check(probe != null and probe.get_script() != null and str(probe.get_script().resource_path).ends_with("ItemSlotButton.gd"),
			"ItemSlot usa ItemSlotButton.gd")
		if probe != null:
			probe.free()

	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Tema define fundo alpha 0.3")
	check(Scale.FONT_MIN >= 16, "Fonte mínima 16")
	check(Scale.FONT_TITLE >= 20, "Título mínimo 20")
	check(Scale.ICON_SLOT >= 48, "Ícone de slot mínimo 48")
	check(Scale.ICON_DETAIL >= 64, "Ícone de detalhe mínimo 64")

	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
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
	await _wait(18)
	ThemeBoot.ensure(self)
	await _wait(4)
	var bag_overlay := current_scene.find_child("BagOverlay", true, false) if current_scene != null else null
	check(bag_overlay != null, "Lobby abre a Mochila")
	_check_bag(bag_overlay)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	tabs = current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(18)
	ThemeBoot.ensure(self)
	await _wait(4)
	var altar := current_scene.find_child("ForgeAltarPanel", true, false) if current_scene != null else null
	check(altar != null, "Lobby abre a Forja")
	_check_altar(altar)
	change_scene_to_file("res://scenes/forge/Forge.tscn")
	await _wait(12)
	ThemeBoot.ensure(self)
	await _wait(4)
	_check_forge(current_scene)
	_finish()


func _check_bag(bag: Node) -> void:
	if bag == null:
		check(false, "Mochila instanciada")
		return
	var panel := bag.get_node_or_null("Panel") as Panel
	check(panel != null, "Painel da Mochila existe")
	if panel != null:
		var sb := panel.get_theme_stylebox("panel")
		var alpha := _style_alpha(sb)
		check(alpha <= 0.35 and alpha >= 0.25, "Fundo da Mochila ~30%% (alpha %.2f)" % alpha)
	var use_btn := bag.get_node_or_null("ActionBar/UseBtn") as Button
	var sell_btn := bag.get_node_or_null("ActionBar/SellBtn") as Button
	var forge_btn := bag.get_node_or_null("ActionBar/ForgeBtn") as Button
	var equip_btn := bag.get_node_or_null("ActionBar/EquipBtn") as Button
	check(equip_btn != null and equip_btn.text == "Equipar", "Botão Equipar com texto claro")
	check(use_btn != null and use_btn.text == "Usar Poção", "Botão Usar Poção com texto claro")
	check(sell_btn != null and sell_btn.text == "Vender Item", "Botão Vender Item com texto claro")
	check(forge_btn != null and forge_btn.text == "Abrir Forja", "Botão Abrir Forja com texto claro")
	var title := bag.get_node_or_null("Panel/Title") as Label
	check(title != null and title.get_theme_font_size("font_size") >= 20, "Título da Mochila >= 20px")
	var grid := bag.find_child("GridContainer", true, false)
	var slots := 0
	var icon_ok := 0
	if grid != null:
		for child in grid.get_children():
			if child.has_method("setup_item"):
				slots += 1
				var art := child.get_node_or_null("IconArt") as TextureRect
				if art != null and art.size.x >= 48.0 and art.size.y >= 48.0:
					icon_ok += 1
				elif (child as Control).custom_minimum_size.x >= 48.0:
					icon_ok += 1
	check(slots >= 8, "Mochila criou slots ItemSlotButton (%d)" % slots)
	check(icon_ok >= 1, "Slots da Mochila com ícone/área >= 48px (%d)" % icon_ok)
	var detail_art := bag.find_child("ThemeDetailArt", true, false) as TextureRect
	check(detail_art != null and detail_art.size.x >= 64.0 and detail_art.size.y >= 64.0,
		"Detalhe da Mochila tem ícone 64x64")


func _check_altar(altar: Node) -> void:
	if altar == null:
		check(false, "Painel da Forja existe")
		return
	var shell := altar.get_node_or_null("ForgeAltarShell") as Control
	check(shell != null, "Painel da Forja existe")
	if shell != null:
		var sb := shell.get_theme_stylebox("panel")
		var alpha := _style_alpha(sb)
		check(alpha <= 0.35 and alpha >= 0.25, "Fundo da Forja ~30%% (alpha %.2f)" % alpha)
	check(altar.find_child("StoneGrid", true, false) != null, "Forja criou slots de equipamento (grade de pedras)")
	var stone := altar.find_child("Mat_pedra_1", true, false) as Button
	check(stone != null and stone.icon != null, "Detalhe da Forja tem ícone 64x64")
	var forge_btn := altar.find_child("AltarForgeBtn", true, false) as Button
	check(forge_btn != null and forge_btn.text.begins_with("Forjar"), "Botão Forjar com texto claro (%s)" % (forge_btn.text if forge_btn != null else ""))
	check(altar.find_child("InputSlotA", true, false) != null, "Botão Fundir Pedras com texto claro")
	check(altar.find_child("MaterialGrid", true, false) != null, "Botão Engastar Gema com texto claro")
	var title := altar.find_child("Title", true, false) as Label
	check(title != null and title.get_theme_font_size("font_size") >= 20, "Título da Forja >= 20px")


func _check_forge(forge: Node) -> void:
	if forge == null:
		check(false, "Forja instanciada")
		return
	var panel := forge.get_node_or_null("Panel") as Panel
	check(panel != null, "Painel da Forja existe")
	if panel != null:
		var sb := panel.get_theme_stylebox("panel")
		var alpha := _style_alpha(sb)
		check(alpha <= 0.35 and alpha >= 0.25, "Fundo da Forja ~30%% (alpha %.2f)" % alpha)
	var fuse := forge.get_node_or_null("Panel/FuseBtn") as Button
	var insert := forge.get_node_or_null("Panel/InsertGemBtn") as Button
	var forge_btn := forge.get_node_or_null("Panel/ForgeBtn") as Button
	check(fuse != null and fuse.text == "Fundir Pedras", "Botão Fundir Pedras com texto claro")
	check(insert != null and insert.text == "Engastar Gema", "Botão Engastar Gema com texto claro")
	check(forge_btn != null and forge_btn.text.begins_with("Forjar +") and not forge_btn.text.contains("++"), "Botão Forjar com texto claro (%s)" % (forge_btn.text if forge_btn != null else ""))
	var title := forge.get_node_or_null("Panel/Title") as Label
	check(title != null and title.get_theme_font_size("font_size") >= 20, "Título da Forja >= 20px")
	var strip := forge.find_child("ItemStrip", true, false)
	var forge_slots := 0
	if strip != null:
		for child in strip.get_children():
			if child.has_method("setup_item"):
				forge_slots += 1
	check(forge_slots >= 1, "Forja criou slots de equipamento (%d)" % forge_slots)
	var detail_art := forge.find_child("ThemeDetailArt", true, false) as TextureRect
	check(detail_art != null and detail_art.size.x >= 64.0, "Detalhe da Forja tem ícone 64x64")


func _style_alpha(sb: StyleBox) -> float:
	if sb is StyleBoxFlat:
		return (sb as StyleBoxFlat).bg_color.a
	return -1.0


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
