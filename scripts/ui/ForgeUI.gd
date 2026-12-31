extends Control

var _modo: String = "normal"
var _item_idx: int = -1
var _list: ItemList
var _info: RichTextLabel
var _result: Label

func _ready() -> void:
	_setup_ui()
	_refresh()

func _setup_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.08, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	var title := Label.new()
	title.text = "Ferreiro"
	title.position = Vector2(40, 15)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	add_child(title)
	
	var hbox := HBoxContainer.new()
	hbox.position = Vector2(40, 55)
	add_child(hbox)
	
	var btn_n := Button.new()
	btn_n.text = "Forja Normal (+1 a +12)"
	btn_n.custom_minimum_size = Vector2(220, 40)
	btn_n.pressed.connect(func(): _modo = "normal"; _refresh())
	hbox.add_child(btn_n)
	
	var btn_e := Button.new()
	btn_e.text = "Forja Espiritual (+13 a +20)"
	btn_e.custom_minimum_size = Vector2(240, 40)
	btn_e.pressed.connect(func(): _modo = "espiritual"; _refresh())
	hbox.add_child(btn_e)
	
	var panel := Panel.new()
	panel.position = Vector2(30, 110)
	panel.size = Vector2(380, 480)
	add_child(panel)
	
	_list = ItemList.new()
	_list.size = Vector2(360, 460)
	_list.position = Vector2(10, 10)
	_list.item_selected.connect(_on_select)
	panel.add_child(_list)
	
	var info_panel := Panel.new()
	info_panel.position = Vector2(430, 110)
	info_panel.size = Vector2(420, 350)
	add_child(info_panel)
	
	_info = RichTextLabel.new()
	_info.size = Vector2(400, 330)
	_info.position = Vector2(10, 10)
	_info.bbcode_enabled = true
	info_panel.add_child(_info)
	
	_result = Label.new()
	_result.position = Vector2(430, 470)
	_result.add_theme_font_size_override("font_size", 18)
	add_child(_result)
	
	var actions := HBoxContainer.new()
	actions.position = Vector2(430, 510)
	add_child(actions)
	
	var btn_plus := Button.new()
	btn_plus.text = "Aprimorar (+)"
	btn_plus.custom_minimum_size = Vector2(140, 45)
	btn_plus.pressed.connect(_do_plus)
	actions.add_child(btn_plus)
	
	var btn_socket := Button.new()
	btn_socket.text = "Abrir Soquete"
	btn_socket.custom_minimum_size = Vector2(140, 45)
	btn_socket.pressed.connect(_do_socket)
	actions.add_child(btn_socket)
	
	var btn_gem := Button.new()
	btn_gem.text = "Encaixar Gema"
	btn_gem.custom_minimum_size = Vector2(140, 45)
	btn_gem.pressed.connect(_do_gem)
	actions.add_child(btn_gem)
	
	var btn_qual := Button.new()
	btn_qual.text = "Qualidade"
	btn_qual.custom_minimum_size = Vector2(120, 45)
	btn_qual.pressed.connect(_do_quality)
	actions.add_child(btn_qual)
	
	var back := Button.new()
	back.text = "Voltar"
	back.position = Vector2(40, 610)
	back.custom_minimum_size = Vector2(140, 45)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn"))
	add_child(back)

func _refresh() -> void:
	if not has_node("/root/SaveManager"):
		return
	var save = get_node("/root/SaveManager").save_data
	_list.clear()
	var inv = save.get("inv", [])
	for item in inv:
		if item is Dictionary and str(item.get("slot", "")) != "":
			var plus = int(item.get("forge", 0))
			var qual = int(item.get("qualidade", 0))
			_list.add_item("%s  +%d  Q%d" % [item.get("nome", "Item"), plus, qual])
	_update_info()

func _on_select(idx: int) -> void:
	_item_idx = idx
	_update_info()

func _update_info() -> void:
	if _item_idx < 0 or not has_node("/root/SaveManager"):
		_info.text = "Selecione um item"
		return
	var inv = get_node("/root/SaveManager").save_data.get("inv", [])
	if _item_idx >= inv.size():
		return
	var item = inv[_item_idx]
	var text = "[b]%s[/b]\n" % item.get("nome", "Item")
	text += "Plus: +%d\n" % int(item.get("forge", 0))
	text += "Qualidade: %d/5\n" % int(item.get("qualidade", 0))
	text += "Soquetes: %d/2\n" % int(item.get("sockets", 0))
	var gems = item.get("gems", [])
	text += "Gemas: %s\n" % (str(gems) if gems else "nenhuma")
	text += "\n[color=yellow]Materiais:[/color]\n"
	var mats = get_node("/root/SaveManager").save_data.get("mat", {})
	text += "Pedra: %d  Pérola: %d  Broca: %d\n" % [mats.get("pedra", 0), mats.get("perola", 0), mats.get("broca", 0)]
	text += "Frag: %d  Essência: %d  Jade: %d\n" % [mats.get("frag", 0), mats.get("essencia", 0), mats.get("jade", 0)]
	text += "\nOuro: %d" % int(get_node("/root/SaveManager").save_data.get("ouro", 0))
	_info.text = text

func _do_plus() -> void:
	if _item_idx < 0:
		return
	if has_node("/root/ForgeSys"):
		var r = get_node("/root/ForgeSys").forge(_item_idx)
		_result.text = r.get("msg", "")
		_refresh()

func _do_socket() -> void:
	if _item_idx < 0:
		return
	var save = get_node("/root/SaveManager")
	var item = save.save_data.inv[_item_idx]
	var sockets = int(item.get("sockets", 0))
	if sockets >= 2:
		_result.text = "Máximo de soquetes"
		return
	var mats = save.save_data.get("mat", {})
	if int(mats.get("broca", 0)) < 1:
		_result.text = "Broca Estelar insuficiente"
		return
	mats["broca"] = int(mats.get("broca", 0)) - 1
	item["sockets"] = sockets + 1
	save.store()
	_result.text = "Soquete aberto!"
	_refresh()

func _do_gem() -> void:
	if _item_idx < 0:
		return
	var save = get_node("/root/SaveManager")
	var item = save.save_data.inv[_item_idx]
	var sockets = int(item.get("sockets", 0))
	var gems = item.get("gems", [])
	if gems.size() >= sockets:
		_result.text = "Sem soquete livre"
		return
	# Simple: add first available gem type
	gems.append("dragao")
	item["gems"] = gems
	save.store()
	_result.text = "Gema encaixada!"
	_refresh()

func _do_quality() -> void:
	if _item_idx < 0:
		return
	var save = get_node("/root/SaveManager")
	var item = save.save_data.inv[_item_idx]
	var qual = int(item.get("qualidade", 0))
	if qual >= 5:
		_result.text = "Qualidade máxima"
		return
	var mats = save.save_data.get("mat", {})
	if int(mats.get("frag", 0)) < 2:
		_result.text = "Fragmentos insuficientes"
		return
	mats["frag"] = int(mats.get("frag", 0)) - 2
	item["qualidade"] = qual + 1
	save.store()
	_result.text = "Qualidade aumentada!"
	_refresh()
