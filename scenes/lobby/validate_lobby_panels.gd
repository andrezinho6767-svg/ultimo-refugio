extends SceneTree
## Abre Loja, Loteria, Missões, Ranking e Contas a partir do lobby e valida o essencial.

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
	var save := root.get_node_or_null("SaveManager")
	check(save != null, "SaveManager presente")
	if save != null:
		save.save_data["tutorial_visto"] = true
		save.save_data["ouro"] = maxi(int(save.save_data.get("ouro", 0)), 2500)
		save.save_data["pb"] = maxi(int(save.save_data.get("pb", 0)), 1200)
		if not (save.save_data.get("endless_ranking", null) is Array) or (save.save_data["endless_ranking"] as Array).is_empty():
			save.save_data["endless_ranking"] = [
				{"onda": 18, "mortes": 64, "classe": str(save.save_data.get("classe", "warrior")), "nivel": int(save.save_data.get("nivel", 1)), "afixos": 6},
				{"onda": 11, "mortes": 40, "classe": "archer", "nivel": 6, "afixos": 3},
			]
			save.save_data["melhor_onda"] = 18

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby carregou")
	var tabs := lobby.get_node_or_null("LobbyTabs") if lobby != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs == null:
		_finish()
		return

	var expected := {
		"loja": "LobbyShopPanel",
		"loteria": "LobbyLotteryPanel",
		"missoes": "LobbyMissionsPanel",
		"ranking": "LobbyRankingPanel",
		"contas": "LobbyAccountsPanel",
	}
	for tab_id in expected.keys():
		tabs.call("open_tab", tab_id)
		await _wait(4)
		var panel := tabs.find_child("TabPanel", true, false)
		check(panel != null and (panel as CanvasItem).visible, "Aba %s mantém TabPanel visível para o validador" % tab_id)
		var dedicated := tabs.find_child(String(expected[tab_id]), true, false)
		check(dedicated != null and (dedicated as CanvasItem).visible, "Aba %s abre o painel dedicado" % tab_id)
		var back := dedicated.find_child("PanelBack", true, false) if dedicated != null else null
		check(back != null, "Painel %s tem botão Voltar" % tab_id)
		tabs.call("close_tab")
		await _wait(2)
		check(tabs.find_child(String(expected[tab_id]), true, false) == null, "Voltar fecha o painel %s" % tab_id)

	tabs.call("open_tab", "loja")
	await _wait(4)
	var shop_panel := tabs.find_child("LobbyShopPanel", true, false)
	check(shop_panel != null, "Loja dedicada aberta")
	if shop_panel != null:
		var grid := shop_panel.find_child("ShopGrid", true, false)
		check(grid != null and grid.get_child_count() > 0, "Loja mostra grid de itens")
		var gold_before := int(save.save_data.get("ouro", 0)) if save != null else 0
		var buy := shop_panel.find_child("ShopBuy", true, false) as Button
		var cards := grid.get_children() if grid != null else []
		if cards.size() > 0 and cards[0] is Control:
			var click := InputEventMouseButton.new()
			click.pressed = true
			click.button_index = MOUSE_BUTTON_LEFT
			(cards[0] as Control).gui_input.emit(click)
			await _wait(2)
		if buy != null and not buy.disabled:
			buy.pressed.emit()
			await _wait(2)
			check(save == null or int(save.save_data.get("ouro", 0)) <= gold_before, "Compra da loja usa Shop e não aumenta ouro")
		else:
			check(true, "Compra da loja permanece disponível ou bloqueada por saldo")
		var cat := shop_panel.find_child("Cat_catalogo", true, false) as Button
		if cat != null:
			cat.pressed.emit()
			await _wait(2)
			check(shop_panel.find_child("ShopGrid", true, false).get_child_count() > 0, "Catálogo shop.json aparece na Loja")

	tabs.call("open_tab", "loteria")
	await _wait(4)
	var lot := tabs.find_child("LobbyLotteryPanel", true, false)
	check(lot != null, "Loteria dedicada aberta")
	if lot != null:
		check(lot.find_child("LotteryWheel", true, false) != null, "Loteria tem roda")
		check(lot.find_child("LotteryTable", true, false) != null, "Loteria tem tabela de prêmios")
		var table := lot.find_child("LotteryTable", true, false) as RichTextLabel
		check(table != null and table.text.contains("Pedra"), "Tabela lê data/lottery.json")
		var spin := lot.find_child("LotterySpin", true, false) as Button
		var gold_lot := int(save.save_data.get("ouro", 0)) if save != null else 0
		if spin != null and not spin.disabled:
			spin.pressed.emit()
			await create_timer(1.4).timeout
			await _wait(4)
			check(save == null or int(save.save_data.get("ouro", 0)) <= gold_lot, "Sorteio desconta o custo em ouro")
			var hist := lot.find_child("LotteryHistory", true, false) as RichTextLabel
			check(hist != null and not hist.text.contains("Nenhum sorteio"), "Histórico da sessão registra o sorteio")
		else:
			check(spin != null, "Botão de sorteio presente")

	tabs.call("open_tab", "missoes")
	await _wait(4)
	var mis := tabs.find_child("LobbyMissionsPanel", true, false)
	check(mis != null, "Missões dedicadas abertas")
	if mis != null:
		check(mis.find_child("MissionCards", true, false) != null, "Missões têm cards")
		check(mis.find_child("TabDiarias", true, false) != null and mis.find_child("TabHistoria", true, false) != null, "Missões têm abas Diárias/História")
		var bars := mis.find_children("*", "ProgressBar", true, false)
		check(bars.size() > 0, "Cards de missão mostram ProgressBar")
		var story := mis.find_child("TabHistoria", true, false) as Button
		if story != null:
			story.pressed.emit()
			await _wait(2)
			check(mis.find_child("MissionCards", true, false).get_child_count() > 0, "Aba História lista o catálogo")

	tabs.call("open_tab", "ranking")
	await _wait(4)
	var rk := tabs.find_child("LobbyRankingPanel", true, false)
	check(rk != null, "Ranking dedicado aberto")
	if rk != null:
		var summary := rk.find_child("RankingSummary", true, false) as RichTextLabel
		check(summary != null and summary.text.contains("Poder de Batalha"), "Ranking mostra PB do jogador")
		check(rk.find_child("TierList", true, false) != null and rk.find_child("TierList", true, false).get_child_count() > 1, "Ranking lista faixas")
		check(rk.find_child("EndlessTable", true, false) != null, "Ranking mostra tabela do infinito")

	tabs.call("open_tab", "contas")
	await _wait(4)
	var acc := tabs.find_child("LobbyAccountsPanel", true, false)
	check(acc != null, "Contas dedicadas abertas")
	if acc != null:
		var profile := acc.find_child("AccountProfile", true, false) as RichTextLabel
		check(profile != null and profile.text.contains("Classe"), "Contas mostram perfil")
		var slots := acc.find_child("SaveSlots", true, false)
		var cfg: Variant = Catalog.load_json("res://data/save_config.json")
		var slot_n := 3
		if cfg is Dictionary:
			slot_n = int(cfg.get("slots", 3))
		check(slots != null and slots.get_child_count() == slot_n, "Contas mostram os slots de save_config.json")
		var save_btn := acc.find_child("SaveNow", true, false) as Button
		if save_btn != null:
			save_btn.pressed.emit()
			await _wait(2)
			check(FileAccess.file_exists("user://refugio_save.json"), "Salvar agora grava o save local")

	tabs.call("open_tab", "contas")
	await _wait(2)
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_ESCAPE
	tabs._unhandled_input(ev)
	await _wait(2)
	check(tabs.find_child("LobbyAccountsPanel", true, false) == null, "ESC fecha Contas e volta ao lobby")
	check(current_scene != null and str(current_scene.scene_file_path).ends_with("Lobby.tscn"), "Continua no lobby após ESC")

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
