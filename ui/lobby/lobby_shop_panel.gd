extends Control
## Vitrine da Loja do lobby: grid, categorias, detalhe e compra via Shop.

signal closed

const Chrome := preload("res://ui/lobby/ar_panel_chrome.gd")
const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

const CATS := [
	["todos", "Todos"],
	["consumivel", "Poções"],
	["material", "Materiais"],
	["equipamento", "Equip."],
	["catalogo", "Catálogo"],
]

var _category: String = "todos"
var _selected: Dictionary = {}
var _gold: Label
var _grid: GridContainer
var _detail: RichTextLabel
var _status: Label
var _buy: Button
var _cat_btns: Dictionary = {}


func _ready() -> void:
	name = "LobbyShopPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	Chrome.handle_escape(self, event)


func refresh() -> void:
	var sd := Chrome.save_data(self)
	if _gold != null:
		_gold.text = "Ouro: %s    Jade: %s    Cristais: %s" % [
			Catalog.fmt_int(int(sd.get("ouro", 0))),
			Catalog.fmt_int(int(sd.get("jade", 0))),
			Catalog.fmt_int(int(sd.get("cristais", 0))),
		]
	_rebuild_grid()
	_refresh_detail()


func _build() -> void:
	var shell := PanelContainer.new()
	shell.name = "ShopShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel", Chrome.panel_box())
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	head.add_child(Chrome.make_icon("⚖", Color(0.96, 0.82, 0.40), Color(0.54, 0.92, 0.98)))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(Chrome.label("Loja do Refúgio", 22, Chrome.GOLD))
	_gold = Chrome.label("", 13, Chrome.OK)
	_gold.name = "ShopGold"
	titles.add_child(_gold)
	var back := Chrome.make_button("Voltar")
	back.name = "PanelBack"
	back.pressed.connect(_on_back)
	head.add_child(back)

	var cats := HBoxContainer.new()
	cats.name = "ShopCats"
	cats.add_theme_constant_override("separation", 6)
	root.add_child(cats)
	for pair in CATS:
		var b := Chrome.make_button(String(pair[1]))
		b.name = "Cat_" + String(pair[0])
		var cat := String(pair[0])
		b.pressed.connect(func() -> void:
			_category = cat
			_selected = {}
			refresh()
		)
		cats.add_child(b)
		_cat_btns[cat] = b
	var rot := Chrome.make_button("Novas ofertas")
	rot.name = "ShopRotate"
	rot.pressed.connect(_rotate)
	cats.add_child(rot)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "ShopGrid"
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	var side := PanelContainer.new()
	side.custom_minimum_size = Vector2(250, 0)
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_theme_stylebox_override("panel", Chrome.card_box(false, true))
	body.add_child(side)
	var side_box := VBoxContainer.new()
	side_box.add_theme_constant_override("separation", 8)
	side.add_child(side_box)
	side_box.add_child(Chrome.label("Detalhe do item", 16, Chrome.GOLD))
	_detail = Chrome.rich("Selecione um item da vitrine.")
	_detail.name = "ShopDetail"
	side_box.add_child(_detail)
	_buy = Chrome.make_button("Comprar")
	_buy.name = "ShopBuy"
	_buy.pressed.connect(_on_buy)
	side_box.add_child(_buy)
	_status = Chrome.label("", 13, Chrome.OK)
	_status.name = "ShopStatus"
	side_box.add_child(_status)


func _entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _category == "catalogo":
		var catalog: Variant = Catalog.load_json("res://data/shop.json")
		if catalog is Dictionary:
			for it in catalog.get("itens", []):
				if it is Dictionary:
					var row: Dictionary = (it as Dictionary).duplicate(true)
					row["fonte"] = "shop.json"
					row["cat"] = "catalogo"
					row["preview"] = true
					out.append(row)
		var extra: Variant = Catalog.load_json("res://data/shop_extra.json")
		if extra is Array:
			for it2 in extra:
				if it2 is Dictionary:
					var row2: Dictionary = (it2 as Dictionary).duplicate(true)
					row2["fonte"] = "shop_extra.json"
					row2["cat"] = "catalogo"
					row2["moeda"] = str(row2.get("moeda", "ouro"))
					row2["preview"] = true
					out.append(row2)
		return out
	var shop := get_node_or_null("/root/Shop")
	if shop == null or not (shop.get("stock") is Array):
		return out
	var stock: Array = shop.get("stock")
	for i in stock.size():
		var it3: Variant = stock[i]
		if not (it3 is Dictionary):
			continue
		var cat := str(it3.get("cat", ""))
		if _category != "todos" and cat != _category:
			continue
		var row3: Dictionary = (it3 as Dictionary).duplicate(true)
		row3["fonte"] = "Shop"
		row3["stock_index"] = i
		row3["moeda"] = "ouro"
		row3["preview"] = false
		out.append(row3)
	return out


func _rebuild_grid() -> void:
	Chrome.clear_children(_grid)
	var entries := _entries()
	if entries.is_empty():
		_grid.add_child(Chrome.label("Nenhum item nesta categoria.", 13, Chrome.MUTED))
		return
	for entry in entries:
		_grid.add_child(_make_card(entry))


func _make_card(entry: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(168, 108)
	var selected := str(_selected.get("nome", "")) == str(entry.get("nome", "")) and str(_selected.get("fonte", "")) == str(entry.get("fonte", ""))
	card.add_theme_stylebox_override("panel", Chrome.card_box(false, selected))
	Chrome.bind_card_hover(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	top.add_child(Chrome.make_icon(_glyph_for(entry), Color(0.96, 0.82, 0.40)))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	var title := Chrome.label(str(entry.get("nome", "?")), 13, Chrome.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(title)
	var tag := "Catálogo" if bool(entry.get("preview", false)) else str(entry.get("cat", "item"))
	if bool(entry.get("oferta", false)):
		tag = "Oferta"
	names.add_child(Chrome.label(tag, 11, Chrome.MUTED))
	box.add_child(Chrome.label("%s %s" % [str(entry.get("preco", 0)), str(entry.get("moeda", "ouro"))], 13, Chrome.GOLD))
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_selected = entry
			refresh()
	)
	return card


func _glyph_for(entry: Dictionary) -> String:
	var cat := str(entry.get("cat", ""))
	if cat == "consumivel" or str(entry.get("tipo", "")) == "consumivel":
		return "✚"
	if cat == "material" or str(entry.get("tipo", "")) == "material":
		return "◆"
	if cat == "equipamento" or entry.has("slot"):
		return "⚔"
	return "⚖"


func _refresh_detail() -> void:
	if _selected.is_empty():
		_detail.text = "Selecione um item da vitrine para ver preço, categoria e origem."
		_buy.disabled = true
		_buy.text = "Comprar"
		return
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % str(_selected.get("nome", "?")))
	lines.append("Preço: %s %s" % [str(_selected.get("preco", 0)), str(_selected.get("moeda", "ouro"))])
	lines.append("Categoria: %s" % str(_selected.get("cat", "-")))
	lines.append("Origem: %s" % str(_selected.get("fonte", "-")))
	if _selected.has("slot"):
		lines.append("Slot: %s" % str(_selected.get("slot")))
	if _selected.has("raridade"):
		lines.append("Raridade: %s" % str(_selected.get("raridade")))
	if _selected.get("stats") is Dictionary:
		lines.append("Atributos:")
		var stats: Dictionary = _selected.get("stats")
		for k in stats.keys():
			lines.append("  • %s %s" % [str(k), str(stats[k])])
	if _selected.has("efeito"):
		lines.append("Efeito: %s %s" % [str(_selected.get("efeito")), str(_selected.get("valor", ""))])
	if bool(_selected.get("preview", false)):
		lines.append("")
		lines.append("[color=#f0c86a]TODO: compra do catálogo JSON exige API Economy.buy_catalog(id). O autoload Shop só vende o estoque rotativo.[/color]")
		_buy.disabled = true
		_buy.text = "Indisponível"
	else:
		var price := int(_selected.get("preco", 0))
		_buy.disabled = Chrome.gold_of(self) < price
		_buy.text = "Comprar"
		if _buy.disabled:
			lines.append("")
			lines.append("[color=#ff8c8c]Ouro insuficiente.[/color]")
	_detail.text = "\n".join(lines)


func _on_buy() -> void:
	if bool(_selected.get("preview", false)):
		_status.text = "TODO: catálogo JSON sem API de compra."
		return
	var shop := get_node_or_null("/root/Shop")
	if shop == null or not shop.has_method("buy"):
		_status.text = "Shop indisponível."
		return
	var idx := int(_selected.get("stock_index", -1))
	var ok := bool(shop.call("buy", idx))
	_status.text = "Compra realizada." if ok else "Ouro insuficiente ou item inválido."
	refresh()


func _rotate() -> void:
	var shop := get_node_or_null("/root/Shop")
	if shop != null and shop.has_method("rotate_offers"):
		shop.call("rotate_offers", true)
		_status.text = "Ofertas atualizadas."
		_selected = {}
		refresh()
	else:
		_status.text = "Shop.rotate_offers indisponível."


func _on_back() -> void:
	closed.emit()
	Chrome.request_close(self)
