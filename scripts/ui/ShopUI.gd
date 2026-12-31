extends Control
# Tela da Loja — corrigido autoload /root/Shop (antes procurava /root/ShopItems).
# Suporta filtro por categoria, ofertas rotativas e exibição do ouro atual.

var _category: String = "todos"
var _visible_indices: Array[int] = []
var _gold_label: Label


func _ready() -> void:
	var _bg := ColorRect.new()
	_bg.color = Color(0.05, 0.06, 0.09, 1.0)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	move_child(_bg, 0)
	$Panel/Back.pressed.connect(func():
		var target := "res://scenes/MainMenu.tscn"
		var flow := get_node_or_null("/root/GameFlow")
		if flow and flow.has_method("daily_back_target"):
			target = flow.daily_back_target()
		get_tree().change_scene_to_file(target))
	$Panel/Buy.pressed.connect(_on_buy)
	if has_node("Panel"):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.10, 0.14, 0.96)
		sb.border_color = Color(0.78, 0.63, 0.30, 0.92)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		$Panel.add_theme_stylebox_override("panel", sb)
	_build_toolbar()
	refresh()


func _shop() -> Node:
	if not is_inside_tree():
		return null
	var s := get_node_or_null("/root/Shop")
	if s == null:
		s = get_node_or_null("/root/ShopItems")
	return s


func _build_toolbar() -> void:
	var bar := HBoxContainer.new()
	bar.name = "ShopToolbar"
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_top = 8.0
	bar.offset_bottom = 42.0
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)

	_gold_label = Label.new()
	_gold_label.name = "GoldLabel"
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	bar.add_child(_gold_label)

	for pair in [["Todos", "todos"], ["Poções", "consumivel"], ["Materiais", "material"], ["Equip.", "equipamento"]]:
		var b := Button.new()
		b.name = "Cat_" + str(pair[1])
		b.text = str(pair[0])
		b.focus_mode = Control.FOCUS_ALL
		var cat := str(pair[1])
		b.pressed.connect(func():
			_category = cat
			refresh())
		bar.add_child(b)

	var rot := Button.new()
	rot.name = "RotateBtn"
	rot.text = "Novas ofertas"
	rot.focus_mode = Control.FOCUS_ALL
	rot.pressed.connect(func():
		var sh := _shop()
		if sh and sh.has_method("rotate_offers"):
			sh.rotate_offers(true)
			$Panel/Msg.text = "Ofertas atualizadas!"
			refresh())
	bar.add_child(rot)


func refresh() -> void:
	if _gold_label and has_node("/root/SaveManager"):
		_gold_label.text = "Ouro: %d   " % int(get_node("/root/SaveManager").save_data.get("ouro", 0))
	var list = $Panel/List
	list.clear()
	_visible_indices.clear()
	var sh := _shop()
	if sh == null:
		$Panel/Msg.text = "Loja indisponível"
		return
	for i in sh.stock.size():
		var item: Dictionary = sh.stock[i]
		if _category != "todos" and str(item.get("cat", "")) != _category:
			continue
		_visible_indices.append(i)
		var tag := " [OFERTA]" if bool(item.get("oferta", false)) else ""
		list.add_item("%s%s — %d ouro" % [item.nome, tag, int(item.preco)])
	if _visible_indices.is_empty():
		$Panel/Msg.text = "Nenhum item nesta categoria."
	elif str($Panel/Msg.text) == "Nenhum item nesta categoria.":
		$Panel/Msg.text = ""


func _on_buy() -> void:
	var sel = $Panel/List.get_selected_items()
	if sel.is_empty():
		$Panel/Msg.text = "Selecione um item"
		return
	var list_idx: int = sel[0]
	if list_idx < 0 or list_idx >= _visible_indices.size():
		return
	var stock_idx := _visible_indices[list_idx]
	var sh := _shop()
	if sh and sh.buy(stock_idx):
		$Panel/Msg.text = "Comprado!"
		refresh()
	else:
		$Panel/Msg.text = "Ouro insuficiente"
