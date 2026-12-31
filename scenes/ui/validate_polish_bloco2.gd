extends SceneTree
## Valida polish: fade de overlay, ícones da barra, estados de botão e atalhos.

const TabCatalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
const Motion := preload("res://ui/theme/panel_motion.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")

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
	check(Motion != null, "PanelMotion disponível")
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	ThemeBoot.ensure(self)
	await _wait(4)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")

	var bar := current_scene.find_child("TopARBar", true, false) if current_scene != null else null
	var icons := 0
	if bar != null:
		icons = _count_textures(bar)
	check(icons >= 3, "Barra superior tem ícones de ouro, cristais e jade (%d)" % icons)

	var pill := current_scene.find_child("TopStagePill", true, false) as Button if current_scene != null else null
	check(pill != null and pill.has_theme_stylebox_override("disabled"), "Pílula de fase tem estado disabled")
	check(pill != null and pill.has_theme_stylebox_override("hover"), "Pílula de fase tem estado hover")

	if tabs != null:
		for tid in ["mochila", "ferreiro", "loteria", "trajes", "set", "ranking", "missoes", "habilidades", "heroi"]:
			tabs.call("open_tab", tid)
			await _wait(20)
			var opened := _opened_panel(tid)
			check(opened != null, "Painel %s abre" % tid)
			if opened != null:
				check(opened.modulate.a >= 0.97, "Painel %s termina o fade (%.2f)" % [tid, opened.modulate.a])
			tabs.call("close_tab")
			await _wait(3)

	var host := root.get_node_or_null("VisualThemeBoot/QuantityHost")
	var qpanel = host.call("panel") if host != null else null
	check(qpanel != null, "Painel de quantidade presente")
	if qpanel != null:
		qpanel.open_for("Forjar", func() -> int: return 12)
		await _wait(3)
		var plus1 := qpanel.find_child("Qty_1", true, false) as Button
		var plus10 := qpanel.find_child("Qty_10", true, false) as Button
		var mx := qpanel.find_child("Qty_max", true, false) as Button
		check(plus1 != null and plus1.text == "+1", "Atalho +1")
		check(plus10 != null and plus10.text == "+10", "Atalho +10")
		check(mx != null and mx.text == "Máximo", "Atalho Máximo")
		qpanel.apply_shortcut("10")
		check(int(qpanel.current_amount()) == 10, "Atalho +10 define 10")
		qpanel.apply_shortcut("max")
		check(int(qpanel.current_amount()) == 12, "Atalho Máximo usa o disponível")
		qpanel.cancel()

	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(10)
		var altar := current_scene.find_child("ForgeAltarPanel", true, false)
		check(altar != null and altar.has_method("try_forge"), "Forja expõe try_forge")
		if altar != null:
			var result: Variant = altar.call("try_forge")
			await _wait(2)
			check(result is Dictionary, "Forjar devolve resultado e dispara feedback")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _opened_panel(tid: String) -> CanvasItem:
	if current_scene == null:
		return null
	var names := {
		"mochila": "BagOverlay",
		"ferreiro": "ForgeAltarPanel",
		"loteria": "LotteryPanel",
		"trajes": "TrajesPanel",
		"set": "LinhagemPanel",
		"ranking": "RankingPanel",
		"missoes": "MissionsPanel",
		"habilidades": "SkillsPanel",
		"heroi": "CharacterEquipment",
	}
	var node := current_scene.find_child(str(names.get(tid, "")), true, false)
	return node as CanvasItem


func _count_textures(node: Node) -> int:
	var n := 0
	if node is TextureRect and (node as TextureRect).texture != null:
		n += 1
	for child in node.get_children():
		n += _count_textures(child)
	return n
