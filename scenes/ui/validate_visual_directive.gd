extends SceneTree
## Cobre tema, textos, abertura real e o painel de quantidade.

const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const PANEL_SCENE := preload("res://scenes/ui/QuantityPanel.tscn")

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
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Fundo do tema alpha 0.3")
	check(Scale.FONT_MIN >= 16 and Scale.FONT_TITLE >= 20, "Fontes 16/20")
	check(Scale.ICON_SLOT >= 48 and Scale.ICON_DETAIL >= 64, "Ícones 48/64")

	var panel := PANEL_SCENE.instantiate() as QuantityPanel
	root.add_child(panel)
	await process_frame
	panel.open_for("Teste", func() -> int: return 20, func(n: int) -> int: return n * 5, 5, "ouro")
	check(panel.visible, "Painel de quantidade abre")
	check(panel.find_child("Qty_1", true, false) != null, "Atalho 1 presente")
	check(panel.find_child("Qty_10", true, false) != null, "Atalho 10 presente")
	check(panel.find_child("Qty_50", true, false) != null, "Atalho 50 presente")
	check(panel.find_child("Qty_half", true, false) != null, "Atalho Metade presente")
	check(panel.find_child("Qty_max", true, false) != null, "Atalho Máximo presente")
	panel.apply_shortcut("10")
	check(panel.current_amount() == 10, "Atalho 10 define quantidade")
	panel.apply_shortcut("half")
	check(panel.current_amount() == 10, "Metade de 20 é 10")
	panel.apply_shortcut("max")
	check(panel.current_amount() == 20, "Máximo usa o recurso disponível")
	panel.set_amount(7)
	var slider := panel.find_child("Slider", true, false) as HSlider
	var spin := panel.find_child("Amount", true, false) as SpinBox
	check(slider != null and int(slider.value) == 7, "Slider sincronizado")
	check(spin != null and int(spin.value) == 7, "Input numérico sincronizado")
	var cost := panel.find_child("Cost", true, false) as Label
	check(cost != null and cost.text.contains("35"), "Custo total ao vivo")
	var got := {"n": -1}
	panel.confirmed.connect(func(n: int) -> void: got.n = n)
	panel.confirm()
	check(int(got.n) == 7, "Confirmar emite a quantidade")
	panel.open_for("Teste", func() -> int: return 4)
	panel.cancel()
	check(not panel.visible, "Cancelar fecha o painel")
	panel.queue_free()

	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
		save.save_data["ouro"] = 5000
		var mats: Dictionary = save.save_data.get("mat", {})
		mats["pedra"] = 40
		mats["pedra_1"] = 40
		save.save_data["mat"] = mats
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
	ThemeBoot.ensure(self)
	await _wait(4)
	var bag_overlay := current_scene.find_child("BagOverlay", true, false) if current_scene != null else null
	check(bag_overlay != null, "Mochila abre pelo Lobby")
	_check_panel_alpha(bag_overlay, "Mochila")
	var use_btn := bag_overlay.get_node_or_null("ActionBar/UseBtn") as Button if bag_overlay != null else null
	check(use_btn != null and use_btn.text == "Usar Poção", "Mochila: Usar Poção")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	tabs = current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(16)
	ThemeBoot.ensure(self)
	await _wait(6)
	var altar := current_scene.find_child("ForgeAltarPanel", true, false) if current_scene != null else null
	check(altar != null, "Forja abre pelo Lobby")
	_check_panel_alpha(altar, "Forja")
	var forge_btn := altar.find_child("AltarForgeBtn", true, false) as Button if altar != null else null
	check(forge_btn != null and str(forge_btn.text).begins_with("Forjar"), "Forja: Forjar")
	check(forge_btn != null and forge_btn.get_node_or_null("HoldButton") != null, "Forjar tem modo segurar")

	var host := root.get_node_or_null("VisualThemeBoot/QuantityHost")
	check(host != null, "QuantityHost ativo")
	# A fusão em lote vive na cena Forge (FuseBtn). O overlay do Altar usa Forjar.
	change_scene_to_file("res://scenes/forge/Forge.tscn")
	await _wait(12)
	ThemeBoot.ensure(self)
	await _wait(4)
	host = root.get_node_or_null("VisualThemeBoot/QuantityHost")
	var fuse := current_scene.get_node_or_null("Panel/FuseBtn") as Button if current_scene != null else null
	check(fuse != null and fuse.text == "Fundir Pedras", "Forja: Fundir Pedras")
	check(fuse != null and fuse.get_node_or_null("HoldButton") != null, "Fundir Pedras tem modo segurar")
	if host != null and fuse != null:
		var before := 0
		var forge := root.get_node_or_null("ForgeSys")
		if forge != null and forge.has_method("get_stone_count"):
			before = int(forge.get_stone_count(1))
			host.call("_run_batch", fuse, 2)
			await process_frame
			var after := int(forge.get_stone_count(1))
			check(after < before, "Confirmar em lote funde pedras (%d -> %d)" % [before, after])
		else:
			check(fuse != null, "Forja em preview mantém o botão de ação sem ForgeSys")
		var qpanel := host.call("panel") as QuantityPanel
		if qpanel != null:
			qpanel.open_for("Fundir Pedras", func() -> int: return 3)
			check(qpanel.visible, "Painel de quantidade abre na Forja")
			qpanel.cancel()

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	tabs = current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "heroi")
		await _wait(12)
	ThemeBoot.ensure(self)
	await _wait(6)
	var hero := tabs.find_child("CharacterEquipment", true, false) if tabs != null else null
	check(hero != null, "Equipamentos abre pela aba Herói")
	if hero != null:
		var equip_btn := hero.find_child("EquipBtn", true, false) as Button
		var back := hero.find_child("BackBtn", true, false) as Button
		check(equip_btn != null and equip_btn.text == "Equipar", "Equipamentos: Equipar")
		check(back != null and back.text == "Voltar ao Lobby", "Equipamentos: Voltar ao Lobby")
		var title_ok := false
		for lbl in _labels(hero):
			if lbl.text == "Personagem" and lbl.get_theme_font_size("font_size") >= 20:
				title_ok = true
		check(title_ok, "Título Personagem >= 20px")
		var shell := hero.get_node_or_null("Shell") as PanelContainer
		if shell != null:
			var sb := shell.get_theme_stylebox("panel")
			var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
			check(alpha <= 0.35 and alpha >= 0.25, "Fundo de Equipamentos ~30%% (%.2f)" % alpha)

	_finish()


func _check_panel_alpha(scene: Node, label: String) -> void:
	if scene == null:
		check(false, "%s instanciada" % label)
		return
	var panel := scene.get_node_or_null("Panel") as Control
	if panel == null:
		panel = scene.get_node_or_null("ForgeAltarShell") as Control
	if panel == null:
		check(false, "Painel de %s existe" % label)
		return
	var sb := panel.get_theme_stylebox("panel")
	var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
	check(alpha <= 0.35 and alpha >= 0.25, "Fundo de %s ~30%% (%.2f)" % [label, alpha])


func _labels(node: Node) -> Array[Label]:
	var out: Array[Label] = []
	if node is Label:
		out.append(node as Label)
	for child in node.get_children():
		out.append_array(_labels(child))
	return out


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
