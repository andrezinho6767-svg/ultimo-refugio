extends Control
## Loteria visual: roda, custo, tabela de chances, histórico da sessão e sorteio.

signal closed

const Chrome := preload("res://ui/lobby/ar_panel_chrome.gd")
const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
const WheelScript := preload("res://ui/lobby/lottery_wheel.gd")

static var session_history: Array[String] = []

var _wheel: Control
var _cost: Label
var _balance: Label
var _table: RichTextLabel
var _history: RichTextLabel
var _status: Label
var _spin_btn: Button
var _busy: bool = false
var _cards: HBoxContainer


func _ready() -> void:
	name = "LobbyLotteryPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	Chrome.handle_escape(self, event)


func refresh() -> void:
	var lot := _lottery_cfg()
	var sd := Chrome.save_data(self)
	var coin := str(lot.get("moeda", "ouro"))
	if _cost != null:
		_cost.text = "Custo: %d %s" % [int(lot.get("custo", 100)), coin]
	if _balance != null:
		_balance.text = "Saldo: %s %s" % [Catalog.fmt_int(int(sd.get(coin, 0))), coin]
	if _wheel != null and _wheel.has_method("set_prizes"):
		_wheel.call("set_prizes", _all_prizes())
	_fill_table()
	_fill_history()
	_fill_cards()
	if _spin_btn != null:
		_spin_btn.disabled = _busy or int(sd.get(coin, 0)) < int(lot.get("custo", 100))


func _build() -> void:
	var shell := PanelContainer.new()
	shell.name = "LotteryShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel", Chrome.panel_box())
	add_child(shell)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	head.add_child(Chrome.make_icon("✧", Color(0.86, 0.62, 1.00), Color(1.00, 0.86, 0.44)))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(Chrome.label("Loteria do Refúgio", 22, Chrome.GOLD))
	_cost = Chrome.label("", 13, Chrome.TEXT)
	titles.add_child(_cost)
	_balance = Chrome.label("", 13, Chrome.OK)
	_balance.name = "LotteryBalance"
	titles.add_child(_balance)
	var back := Chrome.make_button("Voltar")
	back.name = "PanelBack"
	back.pressed.connect(_on_back)
	head.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(280, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	_wheel = WheelScript.new()
	_wheel.name = "LotteryWheel"
	_wheel.custom_minimum_size = Vector2(260, 260)
	_wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(_wheel)
	_cards = HBoxContainer.new()
	_cards.name = "LotteryCards"
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 6)
	left.add_child(_cards)
	_spin_btn = Chrome.make_button("Sortear")
	_spin_btn.name = "LotterySpin"
	_spin_btn.pressed.connect(_on_spin)
	left.add_child(_spin_btn)
	_status = Chrome.label("", 13, Chrome.OK)
	_status.name = "LotteryStatus"
	left.add_child(_status)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	right.add_child(Chrome.label("Prêmios e chances", 16, Chrome.GOLD))
	_table = Chrome.rich()
	_table.name = "LotteryTable"
	right.add_child(_table)
	right.add_child(Chrome.label("Histórico da sessão", 16, Chrome.GOLD))
	_history = Chrome.rich()
	_history.name = "LotteryHistory"
	_history.custom_minimum_size = Vector2(0, 110)
	right.add_child(_history)


func _lottery_cfg() -> Dictionary:
	var lot: Variant = Catalog.load_json("res://data/lottery.json")
	return lot if lot is Dictionary else {"custo": 100, "moeda": "ouro", "premios": []}


func _all_prizes() -> Array:
	var prizes: Array = []
	var lot := _lottery_cfg()
	for p in lot.get("premios", []):
		if p is Dictionary:
			prizes.append(p)
	var extra: Variant = Catalog.load_json("res://data/lottery_extra.json")
	if extra is Array:
		for p2 in extra:
			if p2 is Dictionary:
				prizes.append(p2)
	return prizes


func _fill_table() -> void:
	var prizes := _all_prizes()
	var total := 0.0
	for p in prizes:
		total += float(p.get("chance", 0.0))
	var lines: PackedStringArray = []
	lines.append("Tabela combinada de data/lottery.json + lottery_extra.json.")
	lines.append("O sorteio usa a mesma rolagem ponderada do lobby (peso / soma).")
	lines.append("")
	var lot: Variant = Catalog.load_json("res://data/lottery.json")
	if lot is Dictionary:
		lines.append("[b]Base[/b]")
		for p in lot.get("premios", []):
			if p is Dictionary:
				lines.append(_prize_line(p, total))
	var extra: Variant = Catalog.load_json("res://data/lottery_extra.json")
	if extra is Array:
		lines.append("")
		lines.append("[b]Extras[/b]")
		for p2 in extra:
			if p2 is Dictionary:
				lines.append(_prize_line(p2, total))
	lines.append("")
	lines.append("Soma dos pesos: %.2f" % total)
	_table.text = "\n".join(lines)


func _prize_line(p: Dictionary, total: float) -> String:
	var chance := float(p.get("chance", 0.0))
	var pct := (chance / total * 100.0) if total > 0.0 else 0.0
	return "• %s x%s  —  peso %.2f  (%.1f%% efetivo)" % [
		Chrome.item_label(str(p.get("item", "?"))),
		str(p.get("qtd", 1)),
		chance,
		pct,
	]


func _fill_history() -> void:
	if session_history.is_empty():
		_history.text = "Nenhum sorteio nesta sessão."
		return
	_history.text = "\n".join(session_history)


func _fill_cards() -> void:
	Chrome.clear_children(_cards)
	var prizes := _all_prizes()
	var n := mini(prizes.size(), 5)
	for i in n:
		var p: Dictionary = prizes[i]
		var wrap := VBoxContainer.new()
		wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		var card := Chrome.make_icon("✧", Color(0.86, 0.62, 1.00), Color(1.00, 0.86, 0.44))
		card.tooltip_text = Chrome.item_label(str(p.get("item", "?")))
		wrap.add_child(card)
		var cap := Chrome.label(Chrome.item_label(str(p.get("item", "?"))), 10, Chrome.MUTED)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.custom_minimum_size = Vector2(72, 0)
		wrap.add_child(cap)
		_cards.add_child(wrap)


func _on_spin() -> void:
	if _busy:
		return
	var sm := get_node_or_null("/root/SaveManager")
	if sm == null:
		_status.text = "SaveManager indisponível."
		return
	var lot := _lottery_cfg()
	var cost := int(lot.get("custo", 100))
	var coin := str(lot.get("moeda", "ouro"))
	if int(sm.save_data.get(coin, 0)) < cost:
		_status.text = "Saldo insuficiente para sortear."
		refresh()
		return
	_busy = true
	_spin_btn.disabled = true
	_status.text = "Sorteando..."
	var prize := _roll_prize(_all_prizes())
	var tw := create_tween()
	var start := 0.0
	if _wheel != null:
		start = float(_wheel.get("spin_deg"))
	tw.tween_property(_wheel, "spin_deg", start + 720.0 + randf() * 360.0, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pulse_cards()
	tw.finished.connect(func() -> void:
		_finish_spin(sm, coin, cost, prize)
	)


func _pulse_cards() -> void:
	for c in _cards.get_children():
		if c is CanvasItem:
			var tw := create_tween()
			tw.tween_property(c, "modulate:a", 1.0, 0.18)
			tw.tween_property(c, "modulate:a", 0.80, 0.22)


func _finish_spin(sm: Node, coin: String, cost: int, prize: Dictionary) -> void:
	sm.save_data[coin] = int(sm.save_data.get(coin, 0)) - cost
	_grant_prize(sm, prize)
	if sm.has_method("store"):
		sm.store()
	var msg := "Você ganhou %s x%s." % [Chrome.item_label(str(prize.get("item", "?"))), str(prize.get("qtd", 1))]
	session_history.push_front(msg)
	if session_history.size() > 12:
		session_history.resize(12)
	_status.text = msg
	_busy = false
	refresh()


func _roll_prize(prizes: Array) -> Dictionary:
	var total := 0.0
	for p in prizes:
		if p is Dictionary:
			total += float(p.get("chance", 0.0))
	if total <= 0.0:
		return {"item": "frag", "qtd": 1}
	var roll := randf() * total
	var acc := 0.0
	for p in prizes:
		if p is Dictionary:
			acc += float(p.get("chance", 0.0))
			if roll <= acc:
				return p
	return prizes.back() if prizes.back() is Dictionary else {"item": "frag", "qtd": 1}


func _grant_prize(sm: Node, prize: Dictionary) -> void:
	var item := str(prize.get("item", ""))
	var qtd := int(prize.get("qtd", 1))
	if item in ["ouro", "jade", "cristais", "energia"]:
		sm.save_data[item] = int(sm.save_data.get(item, 0)) + qtd
		return
	if not (sm.save_data.get("mat", null) is Dictionary):
		sm.save_data["mat"] = {}
	if item == "item_raro":
		if not (sm.save_data.get("inv", null) is Array):
			sm.save_data["inv"] = []
		sm.save_data.inv.append({"nome": "Relíquia da Loteria", "slot": "anel", "stats": {"atk": 10, "crit": 4}, "forge": 0, "raridade": "raro"})
		return
	sm.save_data.mat[item] = int(sm.save_data.mat.get(item, 0)) + qtd


func _on_back() -> void:
	closed.emit()
	Chrome.request_close(self)
