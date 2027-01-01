extends SceneTree
## Valida parse e contratos do painel Loja/Mercado, sem ligar systems nem o Lobby.

const Factory := preload("res://scripts/ui/loja/loja_factory.gd")
const ThemeKit := preload("res://scripts/ui/loja/loja_theme.gd")
const Catalog := preload("res://scripts/ui/loja/loja_catalog.gd")

var passed := 0
var failed := 0
var _got_buy := ""
var _got_sell := ""
var _got_workshop := 0
var _got_tab := ""
var _got_draw := ""
var _got_pack := ""
var _got_closed := 0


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
	check(absf(ThemeKit.PANEL_ALPHA - 0.70) < 0.001, "Tema da Loja usa alpha 0.70")
	check(ResourceLoader.exists("res://scenes/ui/loja/LojaMercadoPanel.tscn"), "Cena do painel existe")
	check(ResourceLoader.exists("res://scenes/ui/loja/LojaItemCard.tscn"), "Cena do card existe")
	check(ResourceLoader.exists("res://scenes/ui/loja/LojaPreview.tscn"), "Cena de preview existe")
	check(ResourceLoader.exists("res://themes/loja_mercado_theme.tres"), "Tema próprio da Loja existe")
	check(ResourceLoader.exists("res://scenes/ui/Shop.tscn"), "Shop.tscn legado permanece")

	var card_packed := load("res://scenes/ui/loja/LojaItemCard.tscn") as PackedScene
	check(card_packed != null, "Card carrega")
	var panel_packed := load("res://scenes/ui/loja/LojaMercadoPanel.tscn") as PackedScene
	check(panel_packed != null, "Painel carrega")
	var preview_packed := load("res://scenes/ui/loja/LojaPreview.tscn") as PackedScene
	check(preview_packed != null, "Preview carrega")

	var host := Control.new()
	host.name = "LojaHost"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(2)

	var panel := Factory.open_overlay(host)
	await _wait(4)
	check(panel != null, "Factory instancia o painel")
	check(panel != null and panel.name == "LojaMercadoPanel", "Nome do painel")
	check(panel != null and panel.find_child("Tab_mercado", true, false) != null, "Aba Mercado")
	check(panel != null and panel.find_child("Tab_oficina", true, false) != null, "Aba Oficina")
	check(panel != null and panel.find_child("Tab_loteria", true, false) != null, "Aba Loteria")
	check(panel != null and panel.find_child("Tab_moedas", true, false) != null, "Aba Moedas")
	check(panel != null and panel.find_child("BuyButton", true, false) != null, "Botão Comprar")
	check(panel != null and panel.find_child("SellButton", true, false) != null, "Botão Vender")
	check(panel != null and panel.find_child("CloseButton", true, false) != null, "Botão Fechar")
	check(panel != null and panel.find_child("LotteryDrawButton", true, false) != null, "Botão Sortear")
	check(panel != null and panel.find_child("MarketGrid", true, false) != null, "Grade do Mercado")
	check(panel != null and panel.find_child("Currency_ouro", true, false) != null, "Contador de ouro")
	check(panel != null and panel.has_method("set_currencies"), "Método set_currencies")
	check(panel != null and panel.has_method("set_market_items"), "Método set_market_items")
	check(panel != null and panel.has_signal("buy_requested"), "Sinal buy_requested")
	check(panel != null and panel.has_signal("sell_requested"), "Sinal sell_requested")
	check(panel != null and panel.has_signal("open_workshop_requested"), "Sinal open_workshop_requested")

	if panel != null:
		panel.buy_requested.connect(func(item_id: String) -> void: _got_buy = item_id)
		panel.sell_requested.connect(func(item_id: String) -> void: _got_sell = item_id)
		panel.open_workshop_requested.connect(func() -> void: _got_workshop += 1)
		panel.tab_changed.connect(func(tab_id: String) -> void: _got_tab = tab_id)
		panel.lottery_draw_requested.connect(func(box_id: String) -> void: _got_draw = box_id)
		panel.currency_pack_requested.connect(func(pack_id: String) -> void: _got_pack = pack_id)
		panel.closed.connect(func() -> void: _got_closed += 1)

		panel.set_currencies({"ouro": 1234, "cristais": 8, "jade": 3, "pontos_espirituais": 9})
		var gold := panel.find_child("Currency_ouro", true, false) as Label
		check(gold != null and gold.text.contains("1234") and gold.text.contains("Ouro"), "set_currencies atualiza ouro")

		panel.set_market_items([
			{"id": "pocao_vida", "nome": "Poção de Vida", "preco": 35, "moeda": "ouro"},
			{"id": "pedra", "nome": "Pedra +1", "preco": 500, "moeda": "ouro"},
		])
		await _wait(2)
		var grid := panel.find_child("MarketGrid", true, false)
		check(grid != null and grid.get_child_count() == 2, "set_market_items monta 2 cards")
		var card := panel.find_child("MarketCard_pocao_vida", true, false)
		check(card != null, "Card da poção presente")
		if card != null and card.has_signal("card_selected"):
			card.emit_signal("card_selected", "pocao_vida")
		await _wait(1)
		check(str(panel.call("selected_item_id")) == "pocao_vida", "Seleção do card")

		var buy := panel.find_child("BuyButton", true, false) as Button
		if buy != null:
			buy.emit_signal("pressed")
		await _wait(1)
		check(_got_buy == "pocao_vida", "Comprar emite buy_requested")

		var sell := panel.find_child("SellButton", true, false) as Button
		if sell != null:
			sell.emit_signal("pressed")
		await _wait(1)
		panel.set_sell_items([{"id": "anel_ferro", "nome": "Anel de Ferro", "preco": 40, "moeda": "ouro"}])
		await _wait(1)
		var sell_card := panel.find_child("MarketCard_anel_ferro", true, false)
		check(sell_card != null, "Lista de venda placeholder")
		if sell_card != null:
			sell_card.emit_signal("card_selected", "anel_ferro")
		if sell != null:
			sell.emit_signal("pressed")
		await _wait(1)
		check(_got_sell == "anel_ferro", "Vender emite sell_requested")

		panel.call("select_tab", "loteria")
		await _wait(1)
		check(_got_tab == "loteria", "Navegação para Loteria")
		check(str(panel.call("active_tab")) == "loteria", "Aba ativa Loteria")
		var draw := panel.find_child("LotteryDrawButton", true, false) as Button
		if draw != null:
			draw.emit_signal("pressed")
		await _wait(1)
		check(_got_draw == "comum", "Sortear emite lottery_draw_requested")

		panel.call("select_tab", "moedas")
		await _wait(1)
		check(_got_tab == "moedas", "Navegação para Moedas")
		var pack := panel.find_child("CoinPack_pacote_cristais", true, false) as Button
		if pack != null:
			pack.emit_signal("pressed")
		await _wait(1)
		check(_got_pack == "pacote_cristais", "Pacote emite currency_pack_requested")

		panel.call("select_tab", "oficina")
		await _wait(1)
		check(_got_tab == "oficina", "Navegação para Oficina")
		check(_got_workshop >= 1, "Oficina emite open_workshop_requested")
		var open_ws := panel.find_child("OpenWorkshopButton", true, false) as Button
		if open_ws != null:
			open_ws.emit_signal("pressed")
		await _wait(1)
		check(_got_workshop >= 2, "Botão Abrir Oficina emite o mesmo sinal")

		var shell := panel.find_child("LojaShell", true, false) as PanelContainer
		check(shell != null, "Shell do painel")
		if shell != null:
			var sb := shell.get_theme_stylebox("panel") as StyleBoxFlat
			check(sb != null and absf(sb.bg_color.a - 0.70) < 0.02, "Fundo do painel com alpha ~0.7")

		var close_btn := panel.find_child("CloseButton", true, false) as Button
		if close_btn != null:
			close_btn.emit_signal("pressed")
		await _wait(2)
		check(_got_closed == 1, "Fechar emite closed")
		check(host.find_child("LojaMercadoPanel", true, false) == null, "Overlay removido ao fechar")

	var preview := preview_packed.instantiate() if preview_packed != null else null
	check(preview != null, "Preview instancia")
	if preview != null:
		root.add_child(preview)
		await _wait(3)
		check(preview.find_child("LojaMercadoPanel", true, false) != null, "Preview abre o painel")
		preview.queue_free()

	check(Catalog.placeholder_market_items().size() >= 6, "Catálogo placeholder tem itens")
	print("LOJA_VALIDATE passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
