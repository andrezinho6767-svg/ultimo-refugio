extends Control
## Painel AR da Loteria v99: 4 caixas visuais, tabelas de +, jackpot, save.lot e hold.
## O giro chama LoteriaManager.girar(); este arquivo não reescreve o manager.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Catalog := preload("res://ui/lottery/lottery_catalog.gd")
const Service := preload("res://ui/lottery/lottery_service.gd")
const WheelScript := preload("res://ui/lottery/lottery_wheel.gd")
const BoxCardScript := preload("res://ui/lottery/lottery_box_card.gd")
const HoldScript := preload("res://ui/quantity/hold_button.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")
const QTY_SCENE := preload("res://scenes/ui/QuantityPanel.tscn")

static var session_history: Array[Dictionary] = []

var _overlay_host: Node = null
var _standalone: bool = true
var _box_id: String = "comum"
var _busy: bool = false
var _wheel: Control
var _cost: Label
var _balance: Label
var _status: Label
var _prize_icon: TextureRect
var _prize_label: Label
var _prize_detail: Label
var _table: VBoxContainer
var _history: VBoxContainer
var _stock: VBoxContainer
var _spin_btn: Button
var _spin10_btn: Button
var _box_row: HBoxContainer
var _qty: Control
var _hold: Node
var _flash: ColorRect
var _banner: Label
var _cards: Dictionary = {}
var _manager: Node = null
var _manager_state: String = "carregando"


func _ready() -> void:
	name = "LotteryPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = preload("res://scripts/ui/PainelTema.gd").shared_theme()
	ThemeBoot.ensure(get_tree())
	_build()
	_set_manager_state("carregando")
	_bind_manager()
	refresh()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _qty != null and _qty.visible:
			_qty.cancel()
		else:
			_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func selected_box() -> String:
	return _box_id


func select_box(box_id: String) -> void:
	_box_id = Catalog.box_by_id(box_id).get("id", "comum")
	refresh()
	var card: Variant = _cards.get(_box_id)
	if card != null and card.has_method("pulse"):
		card.call("pulse")


func history_size() -> int:
	return session_history.size()


func last_prize() -> Dictionary:
	if session_history.is_empty():
		return {}
	return session_history[0]


func spin_once(animate: bool = true) -> Dictionary:
	return await _run_spins(1, animate)


func spin_batch(amount: int, animate: bool = true) -> Dictionary:
	return await _run_spins(amount, animate)


func open_quantity() -> void:
	_ensure_qty()
	_qty.open_for(
		"Girar caixa %s" % str(Catalog.box_by_id(_box_id).get("nome", "")),
		_max_spins,
		_batch_cost,
		Service.cost_of(_box_id),
		"cristais"
	)


func refresh() -> void:
	var box := Catalog.box_by_id(_box_id)
	var cost := Service.cost_of(_box_id)
	if _cost != null:
		_cost.text = "Custo: %d cristais  ·  faixa %s" % [cost, Catalog.range_label(_box_id)]
	var bal := Service.balance(self, _box_id)
	if _balance != null:
		_balance.text = "Saldo: %d cristais" % bal
		_balance.add_theme_color_override("font_color", Color(0.98, 0.46, 0.42) if bal < cost else ThemeKit.TEXT)
	if _wheel != null and _wheel.has_method("set_prizes"):
		_wheel.call("set_prizes", Catalog.wheel_slices(_box_id))
	if _prize_icon != null and _prize_icon.texture == null:
		_prize_icon.texture = Catalog.texture_for_prize({"item": "caixa"})
	_fill_boxes()
	_fill_table()
	_fill_history()
	_fill_stock()
	var can := not _busy and Service.max_spins(self, _box_id) >= 1
	if _spin_btn != null:
		_spin_btn.text = "Girar (1x) — %d cristais" % cost
		_spin_btn.disabled = not can
		ThemeKit.style_button(_spin_btn, true)
	if _spin10_btn != null:
		_spin10_btn.text = "Girar 10x"
		_spin10_btn.disabled = _busy or Service.max_spins(self, _box_id) < 1
		ThemeKit.style_button(_spin10_btn, false)
	_manager_state = Service.status_kind(self, _box_id)
	_set_manager_state(_manager_state)
	if _status != null and (_status.text == "" or _status.text.begins_with("Caixa ") or _status.text.begins_with("LoteriaManager") or _status.text.begins_with("Faltam")):
		if _manager_state == "preview" or _manager_state == "indisponivel":
			_status.text = "Preview da caixa %s. %s" % [str(box.get("nome", "")), Service.last_load_error]
		elif _manager_state == "faltam_cristais":
			_status.text = "Faltam cristais para a caixa %s. Saldo %d, custo %d." % [str(box.get("nome", "")), bal, cost]
		else:
			_status.text = "Caixa %s. Giro real via LoteriaManager. Segure para quantidade." % str(box.get("nome", ""))


func _bind_manager() -> void:
	_manager = Service.manager()
	if _manager == null:
		_set_manager_state("indisponivel")
		return
	_set_manager_state("pronto")
	if _manager.has_signal("giro_iniciado") and not _manager.giro_iniciado.is_connected(_on_giro_iniciado):
		_manager.giro_iniciado.connect(_on_giro_iniciado)
	if _manager.has_signal("giro_concluido") and not _manager.giro_concluido.is_connected(_on_giro_concluido):
		_manager.giro_concluido.connect(_on_giro_concluido)
	if _manager.has_signal("jackpot") and not _manager.jackpot.is_connected(_on_jackpot):
		_manager.jackpot.connect(_on_jackpot)
	if _manager.has_signal("falta_cristais") and not _manager.falta_cristais.is_connected(_on_falta_cristais):
		_manager.falta_cristais.connect(_on_falta_cristais)
	if _manager.has_signal("item_entregue") and not _manager.item_entregue.is_connected(_on_item_entregue):
		_manager.item_entregue.connect(_on_item_entregue)


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = ThemeKit.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "LotteryShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 20
	shell.offset_top = 64
	shell.offset_right = -20
	shell.offset_bottom = -12
	shell.add_theme_stylebox_override("panel", preload("res://scripts/ui/PainelTema.gd").panel_box())
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	shell.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root.add_child(head)
	var crystal := TextureRect.new()
	crystal.name = "CrystalIcon"
	crystal.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	crystal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crystal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crystal.texture = Icons.texture_for_material("cristais")
	head.add_child(crystal)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	var title := Label.new()
	title.name = "Title"
	title.text = "Loteria"
	ThemeKit.style_label(title, true)
	titles.add_child(title)
	_cost = Label.new()
	_cost.name = "LotteryCost"
	ThemeKit.style_label(_cost, false)
	titles.add_child(_cost)
	_balance = Label.new()
	_balance.name = "LotteryBalance"
	ThemeKit.style_label(_balance, false)
	titles.add_child(_balance)
	var back := Button.new()
	back.name = "CloseBtn"
	back.text = "Fechar"
	back.pressed.connect(_go_back)
	ThemeKit.style_button(back, false)
	head.add_child(back)

	_box_row = HBoxContainer.new()
	_box_row.name = "BoxRow"
	_box_row.add_theme_constant_override("separation", 10)
	root.add_child(_box_row)
	_build_box_cards()

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	var left_scroll := ScrollContainer.new()
	left_scroll.name = "LotteryLeftScroll"
	left_scroll.custom_minimum_size = Vector2(300, 0)
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(left_scroll)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	left_scroll.add_child(left)
	_wheel = WheelScript.new()
	_wheel.name = "LotteryWheel"
	_wheel.custom_minimum_size = Vector2(168, 168)
	_wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(_wheel)

	var prize_row := HBoxContainer.new()
	prize_row.name = "PrizeHighlight"
	prize_row.add_theme_constant_override("separation", 10)
	left.add_child(prize_row)
	_prize_icon = TextureRect.new()
	_prize_icon.name = "PrizeIcon"
	_prize_icon.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	_prize_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prize_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prize_row.add_child(_prize_icon)
	var prize_txt := VBoxContainer.new()
	prize_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prize_row.add_child(prize_txt)
	_prize_label = Label.new()
	_prize_label.name = "PrizeName"
	_prize_label.text = "Nenhum giro nesta sessão"
	ThemeKit.style_label(_prize_label, false)
	prize_txt.add_child(_prize_label)
	_prize_detail = Label.new()
	_prize_detail.name = "PrizeDetail"
	_prize_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_prize_detail, false)
	prize_txt.add_child(_prize_detail)

	_spin_btn = Button.new()
	_spin_btn.name = "LotterySpin"
	_spin_btn.text = "Girar (1x) — 50 cristais"
	ThemeKit.style_button(_spin_btn, true)
	left.add_child(_spin_btn)
	_hold = HoldScript.new()
	_spin_btn.add_child(_hold)
	_hold.call("attach", _spin_btn)
	_hold.connect("unit_requested", func() -> void: spin_once(true))
	_hold.connect("quantity_requested", open_quantity)

	_spin10_btn = Button.new()
	_spin10_btn.name = "LotterySpin10"
	_spin10_btn.text = "Girar 10x"
	_spin10_btn.pressed.connect(func() -> void: spin_batch(10, true))
	ThemeKit.style_button(_spin10_btn, false)
	left.add_child(_spin10_btn)

	_banner = Label.new()
	_banner.name = "LotteryBanner"
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_banner, false)
	left.add_child(_banner)
	_status = Label.new()
	_status.name = "LotteryStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	left.add_child(_status)
	var hist_title := Label.new()
	hist_title.text = "Histórico da sessão"
	ThemeKit.style_label(hist_title, true)
	left.add_child(hist_title)
	var hist_scroll := ScrollContainer.new()
	hist_scroll.custom_minimum_size = Vector2(0, 64)
	hist_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(hist_scroll)
	_history = VBoxContainer.new()
	_history.name = "LotteryHistory"
	_history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history.add_theme_constant_override("separation", 4)
	hist_scroll.add_child(_history)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var table_title := Label.new()
	table_title.text = "Prêmios e chances"
	ThemeKit.style_label(table_title, true)
	right.add_child(table_title)
	var right_scroll := ScrollContainer.new()
	right_scroll.name = "LotteryRightScroll"
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(right_scroll)
	var right_list := VBoxContainer.new()
	right_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_list.add_theme_constant_override("separation", 6)
	right_scroll.add_child(right_list)
	_table = VBoxContainer.new()
	_table.name = "LotteryTable"
	_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_table.add_theme_constant_override("separation", 6)
	right_list.add_child(_table)
	var stock_title := Label.new()
	stock_title.name = "LotStockTitle"
	stock_title.text = "Estoque da Loteria (save.lot)"
	ThemeKit.style_label(stock_title, true)
	right_list.add_child(stock_title)
	_stock = VBoxContainer.new()
	_stock.name = "LotStock"
	_stock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stock.add_theme_constant_override("separation", 4)
	right_list.add_child(_stock)

	_flash = ColorRect.new()
	_flash.name = "JackpotFlash"
	_flash.color = Color(1.0, 0.86, 0.32, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)

	_ensure_qty()


func _build_box_cards() -> void:
	_cards.clear()
	for child in _box_row.get_children():
		child.queue_free()
	for box in Catalog.boxes():
		var id := str(box.get("id", ""))
		var card: Button = BoxCardScript.new()
		_box_row.add_child(card)
		card.call("setup", id)
		card.connect("box_selected", select_box)
		card.connect("box_hold", _on_box_hold)
		_cards[id] = card


func _ensure_qty() -> void:
	if _qty != null and is_instance_valid(_qty):
		return
	_qty = QTY_SCENE.instantiate() as Control
	_qty.name = "LotteryQuantity"
	_qty.confirmed.connect(_on_qty_confirmed)
	_qty.z_index = 40
	add_child(_qty)


func _fill_boxes() -> void:
	for id in _cards.keys():
		var card: Variant = _cards[id]
		if card != null and card.has_method("refresh"):
			card.call("refresh", str(id) == _box_id)


func _fill_table() -> void:
	_clear(_table)
	_table.add_child(_note("Fonte: %s" % Catalog.MAP_SOURCE))
	_table.add_child(_prize_row(
		{"item": "jackpot", "raridade": "lendario"},
		"Jackpot %d%%" % Catalog.PREMIO_MAXIMO_PCT,
		"%d cristais + %d ouro" % [Catalog.jackpot_cristais(_box_id), Catalog.jackpot_ouro(_box_id)],
		false
	))
	_table.add_child(_note("Chance do topo da faixa: %d%%" % Catalog.CHANCE_TOPO_PCT))
	_table.add_child(_note("Distribuição de + da caixa %s" % str(Catalog.box_by_id(_box_id).get("nome", ""))))
	var highlight_plus := int(last_prize().get("plus", -1))
	for row in Catalog.plus_rows(_box_id):
		if not (row is Dictionary):
			continue
		var plus := int(row.get("plus", 0))
		_table.add_child(_prize_row(
			{"item": "item_mais", "plus": plus, "raridade": str(Catalog.box_by_id(_box_id).get("rarity", "comum"))},
			"+%d" % plus,
			"%.1f%%" % float(row.get("pct", 0.0)),
			plus == highlight_plus
		))
	_table.add_child(_note("Sem item na faixa: %d pedras + %d %s" % [
		Catalog.fallback_stones(_box_id),
		Catalog.fallback_material_qty(_box_id),
		Catalog.item_label(Catalog.fallback_material_id(_box_id)),
	]))
	_table.add_child(_prize_row(
		{"item": Catalog.fallback_material_id(_box_id), "raridade": ""},
		Catalog.item_label(Catalog.fallback_material_id(_box_id)),
		"x%d" % Catalog.fallback_material_qty(_box_id),
		str(last_prize().get("item", "")) == Catalog.fallback_material_id(_box_id)
	))
	for line in Catalog.divergence_lines():
		_table.add_child(_note(line))


func _fill_history() -> void:
	_clear(_history)
	if session_history.is_empty():
		_history.add_child(_note("Nenhum giro nesta sessão."))
		return
	for entry in session_history:
		_history.add_child(_prize_row(
			entry,
			str(entry.get("resumo", entry.get("item", "?"))),
			str(entry.get("raridade", "")).capitalize(),
			entry == session_history[0]
		))


func _fill_stock() -> void:
	_clear(_stock)
	var lot := Service.lot_stock(self)
	if lot.is_empty():
		_stock.add_child(_note("Nenhum item em save.lot." if Service.manager_ready() else "Nenhum item no estoque de preview."))
		return
	var shown := 0
	for i in range(lot.size() - 1, -1, -1):
		var row: Variant = lot[i]
		if not (row is Dictionary):
			continue
		var item: Dictionary = row
		_stock.add_child(_prize_row(
			{
				"item": str(item.get("slot", item.get("tipo", "caixa"))),
				"slot": str(item.get("slot", "")),
				"plus": int(item.get("plus", 0)),
				"raridade": str(item.get("raridade", "")),
			},
			str(item.get("nome", item.get("slot", "Item da loteria"))),
			"+%d · %s" % [int(item.get("plus", 0)), str(item.get("raridade", "")).capitalize()],
			shown == 0
		))
		shown += 1
		if shown >= 8:
			break


func _prize_row(prize: Dictionary, title: String, detail: String, selected: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeKit.slot_box(Catalog.rarity_color(str(prize.get("raridade", ""))), selected))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = Catalog.texture_for_prize(prize)
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var name_lbl := Label.new()
	name_lbl.text = title
	ThemeKit.style_label(name_lbl, false)
	texts.add_child(name_lbl)
	var det := Label.new()
	det.text = detail
	ThemeKit.style_label(det, false)
	texts.add_child(det)
	return card


func _note(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(lbl, false)
	return lbl


func _run_spins(amount: int, animate: bool) -> Dictionary:
	if _busy:
		return {"ok": false, "msg": "Giro em andamento."}
	_busy = true
	refresh()
	_status.text = "Girando..."
	if animate:
		await _play_spin_animation()
	var result := Service.spin_batch(self, _box_id, amount)
	if not bool(result.get("ok", false)) and str(result.get("motivo", "")) == "faltam_cristais":
		_set_manager_state("faltam_cristais")
	if bool(result.get("ok", false)) or int(result.get("done", 0)) > 0:
		var prizes: Array = result.get("prizes", [])
		for prize in prizes:
			if prize is Dictionary:
				session_history.push_front(prize)
		if session_history.size() > 16:
			session_history.resize(16)
		_show_prize(last_prize())
		_play_jackpot_flash()
		if str(last_prize().get("item", "")) == "jackpot":
			if _banner != null:
				_banner.text = "JACKPOT! %s" % str(last_prize().get("resumo", ""))
				_banner.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	_status.text = str(result.get("msg", ""))
	_busy = false
	var jackpot_hit := str(last_prize().get("item", "")) == "jackpot" and (bool(result.get("ok", false)) or int(result.get("done", 0)) > 0)
	refresh()
	if jackpot_hit and _banner != null:
		_banner.text = "JACKPOT! %s" % str(last_prize().get("resumo", ""))
		_banner.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	return result


func _play_spin_animation() -> void:
	await _play_box_open()
	if _wheel != null:
		var tw := create_tween()
		var start := float(_wheel.get("spin_deg"))
		tw.tween_property(_wheel, "spin_deg", start + 720.0 + randf() * 360.0, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await tw.finished


func _play_box_open() -> void:
	var card: Variant = _cards.get(_box_id)
	if card == null:
		return
	if card.has_method("pulse"):
		card.call("pulse")
	var tw := create_tween()
	tw.tween_property(card, "modulate", Color(1.25, 1.15, 0.75, 1.0), 0.12)
	tw.tween_property(card, "scale", Vector2(1.12, 0.92), 0.10)
	tw.tween_property(card, "scale", Vector2(0.96, 1.10), 0.10)
	tw.tween_property(card, "scale", Vector2.ONE, 0.12)
	tw.parallel().tween_property(card, "modulate", Color.WHITE, 0.18)
	await tw.finished
	var Vfx := load("res://ui/vfx/vfx_efeitos.gd")
	if Vfx != null:
		Vfx.abrir_caixa(self)


func _set_manager_state(kind: String) -> void:
	_manager_state = kind
	if _banner == null:
		return
	match kind:
		"carregando":
			_banner.text = "Carregando LoteriaManager..."
			_banner.add_theme_color_override("font_color", ThemeKit.TEXT_DIM)
		"indisponivel", "preview":
			_banner.text = "Preview ativo: LoteriaManager não parseia. O giro anima sem gravar save.lot."
			_banner.add_theme_color_override("font_color", Color(0.98, 0.62, 0.38))
		"faltam_cristais":
			_banner.text = "Cristais insuficientes para esta caixa."
			_banner.add_theme_color_override("font_color", Color(0.98, 0.46, 0.42))
		_:
			_banner.text = "LoteriaManager pronto."
			_banner.add_theme_color_override("font_color", Color(0.70, 0.96, 0.78))


func _play_jackpot_flash() -> void:
	if _flash == null:
		return
	_flash.color = Color(1.0, 0.86, 0.32, 0.38)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var Vfx := load("res://ui/vfx/vfx_efeitos.gd")
	if Vfx != null:
		Vfx.jackpot(self)


func _show_prize(prize: Dictionary) -> void:
	if prize.is_empty():
		return
	_prize_icon.texture = Catalog.texture_for_prize(prize)
	_prize_label.text = str(prize.get("resumo", prize.get("item", "Prêmio")))
	_prize_detail.text = "Raridade: %s" % str(prize.get("raridade", "comum")).capitalize()
	_prize_label.add_theme_color_override("font_color", Catalog.rarity_color(str(prize.get("raridade", "comum"))))
	var tw := create_tween()
	_prize_icon.pivot_offset = _prize_icon.size * 0.5
	_prize_icon.scale = Vector2(0.82, 0.82)
	tw.tween_property(_prize_icon, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_qty_confirmed(amount: int) -> void:
	spin_batch(amount, true)


func _on_box_hold(box_id: String) -> void:
	select_box(box_id)
	open_quantity()


func _on_giro_iniciado(caixa: String) -> void:
	if _status != null:
		_status.text = "Abrindo caixa %s..." % str(Catalog.box_by_id(caixa).get("nome", caixa))


func _on_giro_concluido(_resultado: Dictionary) -> void:
	_fill_stock()
	if _balance != null:
		_balance.text = "Saldo: %d cristais" % Service.balance(self, _box_id)


func _on_jackpot(_resultado: Dictionary) -> void:
	_play_jackpot_flash()


func _on_falta_cristais(necessario: int, atual: int) -> void:
	_set_manager_state("faltam_cristais")
	if _status != null:
		_status.text = "Faltam cristais: precisa %d, LoteriaManager leu %d." % [necessario, atual]


func _on_item_entregue(_item: Dictionary) -> void:
	_fill_stock()


func _max_spins() -> int:
	return Service.max_spins(self, _box_id)


func _batch_cost(amount: int) -> int:
	return Service.cost_of(_box_id) * amount


func _go_back() -> void:
	closed.emit()
	if _standalone:
		var tree := get_tree()
		if tree != null:
			tree.change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		return
	queue_free()


func _clear(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		child.queue_free()
