extends Control
## Painel Loja/Mercado — estrutura base, sem lógica de systems.
## Quem instancia alimenta dados e escuta sinais. A aba Oficina só pede para abrir a Oficina.
##
## Ligação sugerida (não feita neste PR):
##   var painel = load("res://scenes/ui/loja/LojaMercadoPanel.tscn").instantiate()
##   host.add_child(painel)
##   painel.setup_as_overlay(host)
##   painel.set_currencies({"ouro": 300, "cristais": 20, "jade": 50})
##   painel.set_market_items(lista)
##   painel.buy_requested.connect(...)
##   painel.sell_requested.connect(...)
##   painel.open_workshop_requested.connect(...)
##   painel.closed.connect(...)

signal closed
signal close_requested
signal tab_changed(tab_id: String)
signal open_workshop_requested
signal item_selected(item_id: String)
signal buy_requested(item_id: String)
signal sell_requested(item_id: String)
signal lottery_box_selected(box_id: String)
signal lottery_draw_requested(box_id: String)
signal currency_pack_requested(pack_id: String)
signal currency_convert_requested(conversion_id: String)

const ThemeKit := preload("res://scripts/ui/loja/loja_theme.gd")
const Catalog := preload("res://scripts/ui/loja/loja_catalog.gd")
const CardScene := preload("res://scenes/ui/loja/LojaItemCard.tscn")
const THEME_PATH := "res://themes/loja_mercado_theme.tres"

const TAB_MERCADO := "mercado"
const TAB_OFICINA := "oficina"
const TAB_LOTERIA := "loteria"
const TAB_MOEDAS := "moedas"

var _overlay_host: Node = null
var _standalone: bool = true
var _built: bool = false
var _active_tab: String = TAB_MERCADO
var _trade_mode: String = "buy"
var _selected_id: String = ""
var _lottery_box: String = "comum"
var _currencies: Dictionary = {}
var _market_items: Array[Dictionary] = []
var _sell_items: Array[Dictionary] = []

var _shell: PanelContainer
var _currency_labels: Dictionary = {}
var _tab_buttons: Dictionary = {}
var _pages: Dictionary = {}
var _market_grid: GridContainer
var _status: Label
var _selected_label: Label
var _buy_btn: Button
var _sell_btn: Button
var _lottery_status: Label
var _lottery_cards: Dictionary = {}
var _coin_labels: Dictionary = {}


func _ready() -> void:
	name = "LojaMercadoPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = _load_theme()
	_build()
	apply_placeholders()
	select_tab(TAB_MERCADO)


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func apply_placeholders() -> void:
	set_currencies(Catalog.PLACEHOLDER_CURRENCIES)
	set_market_items(Catalog.placeholder_market_items())
	set_sell_items(Catalog.placeholder_sell_items())


func set_currencies(values: Dictionary) -> void:
	_ensure_built()
	_currencies = values.duplicate(true)
	for currency_id in Catalog.CURRENCY_ORDER:
		var amount := int(_currencies.get(currency_id, 0))
		var chip: Label = _currency_labels.get(currency_id)
		if chip != null:
			chip.text = "%s  %s" % [Catalog.currency_name(currency_id), Catalog.format_amount(amount)]
		var row: Label = _coin_labels.get(currency_id)
		if row != null:
			row.text = "%s: %s" % [Catalog.currency_name(currency_id), Catalog.format_amount(amount)]


func set_market_items(items: Array) -> void:
	_ensure_built()
	_market_items = _normalize_list(items)
	if _trade_mode == "buy":
		_rebuild_market_grid()


func set_sell_items(items: Array) -> void:
	_ensure_built()
	_sell_items = _normalize_list(items)
	if _trade_mode == "sell":
		_rebuild_market_grid()


func select_tab(tab_id: String) -> void:
	_ensure_built()
	var wanted := tab_id
	if not _pages.has(wanted):
		wanted = TAB_MERCADO
	_active_tab = wanted
	for id in _pages.keys():
		var page: Control = _pages[id]
		page.visible = str(id) == wanted
		var btn: Button = _tab_buttons.get(id)
		ThemeKit.style_tab(btn, str(id) == wanted)
	tab_changed.emit(wanted)
	if wanted == TAB_OFICINA:
		open_workshop_requested.emit()


func active_tab() -> String:
	return _active_tab


func selected_item_id() -> String:
	return _selected_id


func currencies() -> Dictionary:
	return _currencies.duplicate(true)


func set_status(message: String) -> void:
	_ensure_built()
	_status.text = message


func close_panel() -> void:
	close_requested.emit()
	closed.emit()
	if _overlay_host != null:
		queue_free()
	else:
		visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_panel()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _load_theme() -> Theme:
	var base := preload("res://scripts/ui/PainelTema.gd")
	return base.shared_theme()


func _ensure_built() -> void:
	if not _built:
		_build()


func _build() -> void:
	if _built:
		return
	_built = true

	var dim := ColorRect.new()
	dim.name = "LojaDim"
	dim.color = Color(0.03, 0.04, 0.07, ThemeKit.DIM_ALPHA)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	_shell = PanelContainer.new()
	_shell.name = "LojaShell"
	_shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shell.offset_left = 48
	_shell.offset_top = 28
	_shell.offset_right = -48
	_shell.offset_bottom = -28
	ThemeKit.style_panel(_shell)
	add_child(_shell)

	var root := VBoxContainer.new()
	root.name = "LojaRoot"
	root.add_theme_constant_override("separation", 10)
	_shell.add_child(root)

	root.add_child(_build_header())
	root.add_child(_build_tabs())

	var body := Control.new()
	body.name = "LojaBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	_pages[TAB_MERCADO] = _build_market_page()
	_pages[TAB_OFICINA] = _build_oficina_page()
	_pages[TAB_LOTERIA] = _build_lottery_page()
	_pages[TAB_MOEDAS] = _build_coins_page()
	for page in _pages.values():
		var ctrl := page as Control
		ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
		body.add_child(ctrl)

	_status = Label.new()
	_status.name = "StatusLabel"
	_status.text = "Pronto. Compras, vendas e sorteios aguardam ligação com a economia."
	ThemeKit.style_label(_status, false)
	_status.add_theme_color_override("font_color", ThemeKit.TEXT_DIM)
	root.add_child(_status)


func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.name = "LojaHeader"
	head.add_theme_constant_override("separation", 10)

	var title := Label.new()
	title.name = "LojaTitle"
	title.text = "Loja"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_label(title, true)
	head.add_child(title)

	var bar := HBoxContainer.new()
	bar.name = "CurrencyBar"
	bar.add_theme_constant_override("separation", 8)
	head.add_child(bar)
	for currency_id in Catalog.CURRENCY_ORDER:
		var chip := PanelContainer.new()
		chip.name = "CurrencyChip_%s" % currency_id
		chip.add_theme_stylebox_override("panel", ThemeKit.chip_box())
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 4)
		chip.add_child(linha)
		var icone := TextureRect.new()
		icone.name = "CurrencyIcon_%s" % currency_id
		icone.custom_minimum_size = Vector2(18, 18)
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var catalogo := load("res://scripts/ui/IconeMaterialCatalogo.gd")
		if catalogo != null:
			icone.texture = catalogo.call("textura", currency_id) as Texture2D
		linha.add_child(icone)
		var lbl := Label.new()
		lbl.name = "Currency_%s" % currency_id
		lbl.text = "%s  0" % Catalog.currency_name(currency_id)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", ThemeKit.currency_color(currency_id))
		linha.add_child(lbl)
		bar.add_child(chip)
		_currency_labels[currency_id] = lbl

	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.text = "Fechar"
	close_btn.pressed.connect(close_panel)
	ThemeKit.style_button(close_btn)
	head.add_child(close_btn)
	return head


func _build_tabs() -> Control:
	var row := HBoxContainer.new()
	row.name = "LojaTabs"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for tab in Catalog.TABS:
		var tab_id := str(tab.get("id", ""))
		var btn := Button.new()
		btn.name = "Tab_%s" % tab_id
		btn.text = str(tab.get("label", tab_id))
		btn.pressed.connect(select_tab.bind(tab_id))
		ThemeKit.style_tab(btn, tab_id == TAB_MERCADO)
		row.add_child(btn)
		_tab_buttons[tab_id] = btn
	return row


func _build_market_page() -> Control:
	var page := VBoxContainer.new()
	page.name = "Page_mercado"
	page.add_theme_constant_override("separation", 8)

	var hint := Label.new()
	hint.name = "MarketHint"
	hint.text = "Toque em um item da grade para selecionar. Comprar e Vender ainda são placeholders."
	ThemeKit.style_label(hint, false)
	hint.add_theme_color_override("font_color", ThemeKit.TEXT_DIM)
	page.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.name = "MarketScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)

	_market_grid = GridContainer.new()
	_market_grid.name = "MarketGrid"
	_market_grid.columns = 5
	_market_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_grid.add_theme_constant_override("h_separation", 10)
	_market_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_market_grid)

	var footer := HBoxContainer.new()
	footer.name = "MarketFooter"
	footer.add_theme_constant_override("separation", 10)
	page.add_child(footer)

	_selected_label = Label.new()
	_selected_label.name = "SelectedItemLabel"
	_selected_label.text = "Nenhum item selecionado"
	_selected_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_label(_selected_label, false)
	footer.add_child(_selected_label)

	_buy_btn = Button.new()
	_buy_btn.name = "BuyButton"
	_buy_btn.text = "Comprar"
	_buy_btn.pressed.connect(_on_buy_pressed)
	ThemeKit.style_button(_buy_btn, "buy")
	footer.add_child(_buy_btn)

	_sell_btn = Button.new()
	_sell_btn.name = "SellButton"
	_sell_btn.text = "Vender"
	_sell_btn.pressed.connect(_on_sell_pressed)
	ThemeKit.style_button(_sell_btn, "sell")
	footer.add_child(_sell_btn)
	return page


func _build_oficina_page() -> Control:
	var page := VBoxContainer.new()
	page.name = "Page_oficina"
	page.add_theme_constant_override("separation", 12)
	page.alignment = BoxContainer.ALIGNMENT_CENTER

	var title := Label.new()
	title.name = "OficinaTitle"
	title.text = "Oficina"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(title, true)
	page.add_child(title)

	var body := Label.new()
	body.name = "OficinaHint"
	body.text = "Atalho da Loja. Toque em Abrir Oficina para pedir a abertura do painel da Oficina."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(body, false)
	page.add_child(body)

	var open_btn := Button.new()
	open_btn.name = "OpenWorkshopButton"
	open_btn.text = "Abrir Oficina"
	open_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	open_btn.pressed.connect(func() -> void: open_workshop_requested.emit())
	ThemeKit.style_button(open_btn)
	page.add_child(open_btn)
	return page


func _build_lottery_page() -> Control:
	var page := VBoxContainer.new()
	page.name = "Page_loteria"
	page.add_theme_constant_override("separation", 10)

	var title := Label.new()
	title.name = "LotteryTitle"
	title.text = "Loteria"
	ThemeKit.style_label(title, true)
	page.add_child(title)

	var hint := Label.new()
	hint.name = "LotteryHint"
	hint.text = "Escolha uma caixa e toque em Sortear. O resultado ainda é placeholder."
	ThemeKit.style_label(hint, false)
	hint.add_theme_color_override("font_color", ThemeKit.TEXT_DIM)
	page.add_child(hint)

	var row := HBoxContainer.new()
	row.name = "LotteryBoxes"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	page.add_child(row)

	for box in Catalog.LOTTERY_BOXES:
		var box_id := str(box.get("id", ""))
		var card := Button.new()
		card.name = "LotteryBox_%s" % box_id
		card.custom_minimum_size = Vector2(150, 132)
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		card.text = "%s\n%s %s" % [
			str(box.get("nome", box_id)),
			Catalog.format_amount(int(box.get("preco", 0))),
			Catalog.currency_name(str(box.get("moeda", "cristais"))),
		]
		var catalogo := load("res://scripts/ui/IconeMaterialCatalogo.gd")
		if catalogo != null and catalogo.has_method("textura"):
			card.icon = catalogo.call("textura", box_id) as Texture2D
			card.expand_icon = true
		card.pressed.connect(_on_lottery_box.bind(box_id))
		ThemeKit.style_button(card)
		row.add_child(card)
		_lottery_cards[box_id] = card

	_lottery_status = Label.new()
	_lottery_status.name = "LotteryStatus"
	_lottery_status.text = "Caixa selecionada: Comum"
	_lottery_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_lottery_status, false)
	page.add_child(_lottery_status)

	var draw := Button.new()
	draw.name = "LotteryDrawButton"
	draw.text = "Sortear"
	draw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	draw.pressed.connect(_on_lottery_draw)
	ThemeKit.style_button(draw)
	page.add_child(draw)
	_refresh_lottery_cards()
	return page


func _build_coins_page() -> Control:
	var page := VBoxContainer.new()
	page.name = "Page_moedas"
	page.add_theme_constant_override("separation", 10)

	var title := Label.new()
	title.name = "CoinsTitle"
	title.text = "Moedas"
	ThemeKit.style_label(title, true)
	page.add_child(title)

	var hint := Label.new()
	hint.name = "CoinsHint"
	hint.text = "Saldos, pacotes e conversões desta aba ainda são placeholders."
	ThemeKit.style_label(hint, false)
	hint.add_theme_color_override("font_color", ThemeKit.TEXT_DIM)
	page.add_child(hint)

	var balances := VBoxContainer.new()
	balances.name = "CoinBalances"
	balances.add_theme_constant_override("separation", 4)
	page.add_child(balances)
	for currency_id in Catalog.CURRENCY_ORDER:
		var lbl := Label.new()
		lbl.name = "CoinBalance_%s" % currency_id
		lbl.text = "%s: 0" % Catalog.currency_name(currency_id)
		lbl.add_theme_color_override("font_color", ThemeKit.currency_color(currency_id))
		balances.add_child(lbl)
		_coin_labels[currency_id] = lbl

	var packs_title := Label.new()
	packs_title.text = "Pacotes"
	ThemeKit.style_label(packs_title, true)
	page.add_child(packs_title)

	var packs := HBoxContainer.new()
	packs.name = "CoinPacks"
	packs.add_theme_constant_override("separation", 10)
	page.add_child(packs)
	for pack in Catalog.CURRENCY_PACKS:
		var pack_id := str(pack.get("id", ""))
		var btn := Button.new()
		btn.name = "CoinPack_%s" % pack_id
		btn.custom_minimum_size = Vector2(180, 72)
		btn.text = "%s\n%s" % [str(pack.get("nome", pack_id)), str(pack.get("entrega", ""))]
		btn.pressed.connect(func() -> void:
			currency_pack_requested.emit(pack_id)
			set_status("Pacote pedido: %s" % pack_id)
		)
		ThemeKit.style_button(btn)
		packs.add_child(btn)

	var conv_title := Label.new()
	conv_title.text = "Conversões"
	ThemeKit.style_label(conv_title, true)
	page.add_child(conv_title)

	var convs := VBoxContainer.new()
	convs.name = "CoinConversions"
	convs.add_theme_constant_override("separation", 6)
	page.add_child(convs)
	for conv in Catalog.CONVERSIONS:
		var conv_id := str(conv.get("id", ""))
		var btn := Button.new()
		btn.name = "CoinConvert_%s" % conv_id
		btn.text = "%s  (%s)" % [str(conv.get("nome", conv_id)), str(conv.get("detalhe", ""))]
		btn.pressed.connect(func() -> void:
			currency_convert_requested.emit(conv_id)
			set_status("Conversão pedida: %s" % conv_id)
		)
		ThemeKit.style_button(btn)
		convs.add_child(btn)
	return page


func _normalize_list(items: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in items:
		if raw is Dictionary:
			var item := Catalog.normalize_item(raw)
			if str(item.get("id", "")) != "":
				out.append(item)
	return out


func _current_items() -> Array[Dictionary]:
	return _sell_items if _trade_mode == "sell" else _market_items


func _rebuild_market_grid() -> void:
	if _market_grid == null:
		return
	for child in _market_grid.get_children():
		_market_grid.remove_child(child)
		child.free()
	_selected_id = ""
	_selected_label.text = "Nenhum item selecionado"
	var items := _current_items()
	if items.is_empty():
		var empty := Label.new()
		empty.name = "MarketEmpty"
		empty.text = "Nenhum item nesta lista."
		ThemeKit.style_label(empty, false)
		_market_grid.add_child(empty)
		return
	for item in items:
		var card := CardScene.instantiate() as Button
		_market_grid.add_child(card)
		if card.has_method("setup"):
			card.call("setup", item)
		if card.has_signal("card_selected"):
			card.connect("card_selected", _on_card_selected)


func _on_card_selected(item_id: String) -> void:
	_selected_id = item_id
	for child in _market_grid.get_children():
		if child.has_method("set_selected"):
			child.call("set_selected", str(child.get("item_id")) == item_id)
	var found := _find_item(item_id)
	if found.is_empty():
		_selected_label.text = item_id
	else:
		_selected_label.text = "%s — %s %s" % [
			str(found.get("nome", item_id)),
			Catalog.format_amount(int(found.get("preco", 0))),
			Catalog.currency_name(str(found.get("moeda", "ouro"))),
		]
	item_selected.emit(item_id)


func _find_item(item_id: String) -> Dictionary:
	for item in _current_items():
		if str(item.get("id", "")) == item_id:
			return item
	for item in _market_items:
		if str(item.get("id", "")) == item_id:
			return item
	for item in _sell_items:
		if str(item.get("id", "")) == item_id:
			return item
	return {}


func _on_buy_pressed() -> void:
	if _trade_mode != "buy":
		_trade_mode = "buy"
		_rebuild_market_grid()
		set_status("Lista de compra. Selecione um item e toque Comprar.")
		return
	if _selected_id.is_empty():
		set_status("Selecione um item para comprar.")
		return
	buy_requested.emit(_selected_id)
	set_status("Compra pedida: %s" % _selected_id)


func _on_sell_pressed() -> void:
	if _trade_mode != "sell":
		_trade_mode = "sell"
		_rebuild_market_grid()
		set_status("Lista de venda placeholder. Selecione um item e toque Vender de novo.")
		return
	if _selected_id.is_empty():
		set_status("Selecione um item para vender.")
		return
	sell_requested.emit(_selected_id)
	set_status("Venda pedida: %s" % _selected_id)


func _on_lottery_box(box_id: String) -> void:
	_lottery_box = box_id
	_refresh_lottery_cards()
	var nome := box_id
	for box in Catalog.LOTTERY_BOXES:
		if str(box.get("id", "")) == box_id:
			nome = str(box.get("nome", box_id))
			break
	_lottery_status.text = "Caixa selecionada: %s" % nome
	lottery_box_selected.emit(box_id)


func _on_lottery_draw() -> void:
	lottery_draw_requested.emit(_lottery_box)
	_lottery_status.text = "Sorteio pedido: %s (placeholder, sem lógica)." % _lottery_box
	set_status("Loteria: sorteio placeholder em %s." % _lottery_box)


func _refresh_lottery_cards() -> void:
	for box_id in _lottery_cards.keys():
		var card: Button = _lottery_cards[box_id]
		ThemeKit.style_button(card, "tab_active" if str(box_id) == _lottery_box else "normal")
