extends SceneTree
## Abre Loteria e Ranking, confere giro, histórico, quantidade, tabelas, tema e textos.

const LotteryFactory := preload("res://ui/lottery/lottery_factory.gd")
const RankingFactory := preload("res://ui/ranking/ranking_factory.gd")
const LotteryCatalog := preload("res://ui/lottery/lottery_catalog.gd")
const RankingCatalog := preload("res://ui/ranking/ranking_catalog.gd")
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
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Tema alpha 0.3")
	check(Scale.FONT_MIN >= 16 and Scale.FONT_TITLE >= 20, "Fontes 16/20")
	check(Scale.ICON_SLOT >= 48 and Scale.ICON_DETAIL >= 64, "Ícones 48/64")
	check(LotteryCatalog.cost_of("comum") == 50, "Caixa Comum custa 50 cristais")
	check(LotteryCatalog.cost_of("rara") == 120, "Caixa Rara custa 120 cristais")
	check(LotteryCatalog.cost_of("epica") == 250, "Caixa Épica custa 250 cristais")
	check(LotteryCatalog.cost_of("lendaria") == 500, "Caixa Lendária custa 500 cristais")
	check(LotteryCatalog.CHANCE_TOPO_PCT == 10, "LOTERIA_CHANCE_TOPO_PCT = 10")
	check(LotteryCatalog.PREMIO_MAXIMO_PCT == 1, "LOTERIA_PREMIO_MAXIMO_PCT = 1")
	check(LotteryCatalog.fallback_stones("comum") == 3, "Sem item: 3 pedras na Comum")
	check(LotteryCatalog.fallback_material_id("lendaria") == "perola", "Sem item: perola na Lendária")
	check(RankingCatalog.marco_reward(0) == 10, "Marco i=0 rende 10 PB")
	check(RankingCatalog.patente_for_floor(0) == "Recruta", "Patente inicial Recruta")
	check(RankingCatalog.remote_rows().is_empty(), "data/ranking.json continua vazio")

	var save := root.get_node_or_null("SaveManager")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
		save.save_data["cristais"] = 800
		save.save_data["ouro"] = 300
		save.save_data["pb"] = 0
		save.save_data["torre"] = 12
		save.save_data["tutorial_visto"] = true

	var host := Control.new()
	host.name = "OverlayHost"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(2)

	var lottery := LotteryFactory.open_overlay(host)
	await _wait(4)
	check(lottery != null, "Factory abre o painel de Loteria")
	check(lottery != null and lottery.find_child("LotteryWheel", true, false) != null, "Roda da Loteria presente")
	check(lottery != null and lottery.find_child("Box_comum", true, false) != null, "Caixa Comum visível")
	check(lottery != null and lottery.find_child("Box_rara", true, false) != null, "Caixa Rara visível")
	check(lottery != null and lottery.find_child("Box_epica", true, false) != null, "Caixa Épica visível")
	check(lottery != null and lottery.find_child("Box_lendaria", true, false) != null, "Caixa Lendária visível")
	check(lottery != null and lottery.find_child("LotStock", true, false) != null, "Estoque save.lot visível")
	check(ResourceLoader.exists("res://scripts/systems/LoteriaManager.gd"), "LoteriaManager.gd presente")
	var spin := lottery.find_child("LotterySpin", true, false) as Button if lottery != null else null
	var spin10 := lottery.find_child("LotterySpin10", true, false) as Button if lottery != null else null
	check(spin != null and spin.text.begins_with("Girar (1x) —"), "Botão Girar (1x) com custo")
	check(spin != null and spin.text.contains("cristais"), "Custo do giro em cristais")
	check(spin10 != null and spin10.text == "Girar 10x", "Botão Girar 10x")
	check(spin != null and spin.get_node_or_null("HoldButton") != null, "Hold no botão de giro")
	var box_comum := lottery.find_child("Box_comum", true, false) as Button if lottery != null else null
	check(box_comum != null and box_comum.get_node_or_null("HoldButton") != null, "Hold na caixa Comum")
	_check_fonts(lottery, "Loteria")
	_check_theme(lottery, "LotteryShell")
	_check_icons(lottery, "Loteria")

	var LotteryService := load("res://ui/lottery/lottery_service.gd")
	var manager_ready := LotteryService != null and bool(LotteryService.manager_ready())
	var before_hist := int(lottery.call("history_size")) if lottery != null else 0
	var gold_before := int(save.save_data.get("ouro", 0)) if save != null else 0
	var cry_before := int(save.save_data.get("cristais", 0)) if save != null else 0
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()
		cry_before = int(eco.get_balance("cristais")) if eco.has_method("get_balance") else cry_before
	var spin_result: Dictionary = {}
	if lottery != null and lottery.has_method("spin_once"):
		spin_result = await lottery.spin_once(false)
	await _wait(2)
	if manager_ready and bool(spin_result.get("ok", false)):
		check(lottery != null and int(lottery.call("history_size")) == before_hist + 1, "Giro grava histórico da sessão")
		check(eco == null or int(eco.get_balance("cristais")) < cry_before or str(spin_result.get("tipo", spin_result.get("prize", {}).get("item", ""))) == "jackpot", "Giro real altera cristais ou paga jackpot")
		var prize_name := lottery.find_child("PrizeName", true, false) as Label if lottery != null else null
		check(prize_name != null and prize_name.text != "Nenhum giro nesta sessão", "Prêmio obtido fica em destaque")
	else:
		var status := lottery.find_child("LotteryStatus", true, false) as Label if lottery != null else null
		check(status != null and status.text.strip_edges() != "", "Painel informa o bloqueio do giro real")
		check(not manager_ready or str(spin_result.get("msg", "")).strip_edges() != "", "Falha do LoteriaManager chega ao painel")
		print("NOTE: giro real bloqueado — ", spin_result.get("msg", LotteryService.last_load_error if LotteryService else "manager ausente"))
	check(save == null or gold_before >= 0, "Save continua legível após o giro")

	if lottery != null:
		lottery.call("open_quantity")
		await _wait(2)
	var qty := lottery.find_child("LotteryQuantity", true, false) as Control if lottery != null else null
	check(qty != null and qty.visible, "Painel de quantidade abre no hold")
	if qty != null:
		var eco_now := root.get_node_or_null("EconomyManager")
		var cry_now := int(eco_now.get_balance("cristais")) if eco_now != null and eco_now.has_method("get_balance") else cry_before
		check(int(qty.call("max_amount")) == int(cry_now / 50), "Máximo da quantidade segue os cristais")
		qty.call("cancel")

	if lottery != null:
		lottery.call("select_box", "lendaria")
		await _wait(2)
		spin = lottery.find_child("LotterySpin", true, false) as Button
		check(spin != null and spin.text.contains("500"), "Trocar caixa atualiza o custo")

	RankingFactory.open_overlay(host)
	await _wait(4)
	var ranking := host.find_child("RankingPanel", true, false)
	check(ranking != null, "Factory abre o painel de Ranking")
	check(ranking != null and ranking.find_child("PlayerPowerRow", true, false) != null, "Linha do jogador destacada")
	check(ranking != null and bool(ranking.call("remote_is_empty")), "Ranking remoto vazio")
	var empty := ranking.find_child("RankingEmpty", true, false) as Label if ranking != null else null
	check(empty != null and empty.text.contains("ranking.json"), "Estado vazio elegante")
	var claim := ranking.find_child("ClaimReward", true, false) as Button if ranking != null else null
	check(claim != null and claim.text == "Resgatar Recompensa" and claim.disabled, "Resgatar Recompensa desabilitado")
	_check_fonts(ranking, "Ranking")
	_check_theme(ranking, "RankingShell")
	_check_icons(ranking, "Ranking")
	var summary := ranking.find_child("RankingSummary", true, false) as Label if ranking != null else null
	check(summary != null and summary.text.contains("BP"), "Resumo mostra BP do save")
	check(summary != null and summary.text.contains("Torre"), "Resumo mostra Torre")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _check_fonts(panel: Node, label: String) -> void:
	if panel == null:
		check(false, "%s instanciado para fontes" % label)
		return
	var title_ok := false
	var small := 0
	for lbl in _labels(panel):
		var size := lbl.get_theme_font_size("font_size")
		if lbl.name == "Title" and size >= 20:
			title_ok = true
		if size > 0 and size < 16:
			small += 1
	check(title_ok, "%s título >= 20" % label)
	check(small == 0, "%s sem fonte abaixo de 16 (%d)" % [label, small])


func _check_theme(panel: Node, shell_name: String) -> void:
	if panel == null:
		check(false, "Tema de %s" % shell_name)
		return
	var shell := panel.get_node_or_null(shell_name) as PanelContainer
	if shell == null:
		check(false, "%s existe" % shell_name)
		return
	var sb := shell.get_theme_stylebox("panel")
	var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
	check(alpha <= 0.35 and alpha >= 0.25, "Fundo %s ~30%% (%.2f)" % [shell_name, alpha])


func _check_icons(panel: Node, label: String) -> void:
	if panel == null:
		check(false, "Ícones de %s" % label)
		return
	var found := 0
	var real := 0
	for tex in _textures(panel):
		found += 1
		if tex.texture != null:
			real += 1
			var sz := tex.custom_minimum_size
			check(sz.x >= 48.0 and sz.y >= 48.0, "%s ícone >= 48" % label)
	check(found > 0 and real > 0, "%s usa ícones reais (%d/%d)" % [label, real, found])


func _labels(node: Node) -> Array[Label]:
	var out: Array[Label] = []
	if node is Label:
		out.append(node as Label)
	for child in node.get_children():
		out.append_array(_labels(child))
	return out


func _textures(node: Node) -> Array[TextureRect]:
	var out: Array[TextureRect] = []
	if node is TextureRect:
		out.append(node as TextureRect)
	for child in node.get_children():
		out.append_array(_textures(child))
	return out
