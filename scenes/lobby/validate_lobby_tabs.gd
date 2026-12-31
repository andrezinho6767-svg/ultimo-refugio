extends SceneTree
## Valida as 15 abas do lobby: presença, abertura e ESC/voltar.

const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

var passes := 0
var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	check(Catalog.TABS.size() == 15, "Catálogo tem 15 abas")
	var expected := ["jogar", "heroi", "loja", "loteria", "set", "mochila", "moedas", "habilidades", "trajes", "ferreiro", "forja_espiritual", "cronicas", "missoes", "ranking", "contas"]
	for i in expected.size():
		check(String(Catalog.TABS[i]["id"]) == expected[i], "Ordem da aba %s" % expected[i])

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(10)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby carregou")
	var tabs := lobby.get_node_or_null("LobbyTabs") if lobby != null else null
	check(tabs != null, "LobbyTabs presente na cena")
	if tabs == null:
		_finish()
		return

	for id in expected:
		var icon := tabs.find_child("Tab_" + id, true, false)
		check(icon != null, "Ícone da aba %s existe" % id)

	for id in expected:
		if id == "mochila" or id == "ferreiro":
			continue
		tabs.call("open_tab", id)
		await _wait(8)
		check(_aba_aberta(tabs, id), "Aba %s abre painel" % id)
		tabs.call("close_tab")
		await _wait(3)
		check(not _aba_aberta(tabs, id), "Voltar fecha a aba %s" % id)

	tabs.call("open_tab", "moedas")
	await _wait(2)
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_ESCAPE
	tabs._unhandled_input(ev)
	await _wait(2)
	var panel2 := tabs.find_child("TabPanel", true, false)
	check(panel2 != null and not (panel2 as CanvasItem).visible, "ESC fecha o painel e volta ao lobby")

	tabs.call("open_tab", "mochila")
	await _wait(8)
	check(current_scene != null and str(current_scene.scene_file_path).ends_with("Lobby.tscn"), "Mochila abre sobre o Lobby")
	check(current_scene != null and current_scene.find_child("BagOverlay", true, false) != null, "Mochila abre o inventário")
	if tabs != null:
		var back := InputEventKey.new()
		back.pressed = true
		back.keycode = KEY_ESCAPE
		back.physical_keycode = KEY_ESCAPE
		tabs._unhandled_input(back)
		await _wait(8)
	check(current_scene != null and current_scene.find_child("BagOverlay", true, false) == null, "ESC fecha a Mochila e mantém o Lobby")

	tabs = current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(8)
	check(current_scene != null and str(current_scene.scene_file_path).ends_with("Lobby.tscn"), "Ferreiro abre sobre o Lobby")
	check(current_scene != null and current_scene.find_child("ForgeAltarPanel", true, false) != null, "Ferreiro abre a forja")
	if tabs != null:
		var back2 := InputEventKey.new()
		back2.pressed = true
		back2.keycode = KEY_ESCAPE
		back2.physical_keycode = KEY_ESCAPE
		tabs._unhandled_input(back2)
		await _wait(8)
	check(current_scene != null and current_scene.find_child("ForgeAltarPanel", true, false) == null, "ESC fecha o Ferreiro e mantém o Lobby")

	_finish()


func _aba_aberta(tabs: Node, id: String) -> bool:
	var overlays := {
		"jogar": "ModosPanel",
		"loteria": "LotteryPanel",
		"ranking": "RankingPanel",
		"habilidades": "SkillsPanel",
		"missoes": "MissionsPanel",
		"set": "LinhagemPanel",
		"trajes": "TrajesPanel",
	}
	if overlays.has(id):
		var overlay := tabs.find_child(str(overlays[id]), true, false)
		if overlay is CanvasItem and (overlay as CanvasItem).visible:
			return true
	var panel := tabs.find_child("TabPanel", true, false)
	return panel != null and (panel as CanvasItem).visible


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
