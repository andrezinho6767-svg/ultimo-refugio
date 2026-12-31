extends Control

var _modo: String = "normal"
var _item_idx: int = -1
var _list_to_inv: Array[int] = []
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

	var btn_fuse := Button.new()
	btn_fuse.text = "Fundir Pedras"
	btn_fuse.custom_minimum_size = Vector2(140, 45)
	btn_fuse.pressed.connect(_do_fuse)
	actions.add_child(btn_fuse)
	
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
	_list_to_inv.clear()
	var inv = save.get("inv", [])
	for i in inv.size():
		var item = inv[i]
		if item is Dictionary and str(item.get("slot", "")) != "":
			var plus = int(item.get("forge", 0))
			var qual = 0
			if has_node("/root/ForgeSys") and get_node("/root/ForgeSys").has_method("quality_level"):
				qual = int(get_node("/root/ForgeSys").quality_level(item))
			else:
				qual = int(item.get("qualidade", 0)) if (item.get("qualidade", 0) is int or item.get("qualidade", 0) is float) else 0
			_list.add_item("%s  +%d  Q%d" % [item.get("nome", "Item"), plus, qual])
			_list_to_inv.append(i)
	_update_info()

func _on_select(idx: int) -> void:
	if idx < 0 or idx >= _list_to_inv.size():
		_item_idx = -1
	else:
		_item_idx = _list_to_inv[idx]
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
	var qual := 0
	if has_node("/root/ForgeSys") and get_node("/root/ForgeSys").has_method("quality_level"):
		qual = int(get_node("/root/ForgeSys").quality_level(item))
	text += "Qualidade: %d/5\n" % qual
	text += "Soquetes: %d/2\n" % int(item.get("sockets", 0))
	var gems = item.get("gems", [])
	text += "Gemas: %s\n" % (str(gems) if gems else "nenhuma")
	if has_node("/root/ForgeSys"):
		var f = get_node("/root/ForgeSys")
		text += "Custo: %d ouro + %s\n" % [f.cost_for(item), f.format_materials(f.materials_for(item))]
		text += "Chance: 100% (sem falha)\n"
	text += "\n[color=yellow]Materiais:[/color]\n"
	var mats = get_node("/root/SaveManager").save_data.get("mat", {})
	text += "Pedra +1: %d  +2: %d  +3: %d  +4: %d\n" % [mats.get("pedra", 0), mats.get("pedra_2", 0), mats.get("pedra_3", 0), mats.get("pedra_4", 0)]
	text += "Pérola: %d  Broca: %d  Frag: %d  Essência: %d\n" % [mats.get("perola", 0), mats.get("broca", 0), mats.get("frag", 0), mats.get("essencia", 0)]
	var gem_bag = get_node("/root/SaveManager").save_data.get("gem", {})
	text += "Gemas: Dragão %d  Fênix %d  Tartaruga %d  Fúria %d\n" % [
		int(gem_bag.get("dragao", 0)), int(gem_bag.get("fenix", 0)),
		int(gem_bag.get("tartaruga", 0)), int(gem_bag.get("furia", 0)),
	]
	text += "Jade: %d\n" % int(get_node("/root/SaveManager").save_data.get("jade", 0))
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
	if has_node("/root/ForgeSys"):
		var r = get_node("/root/ForgeSys").open_socket(_item_idx)
		_result.text = r.get("msg", "")
		_refresh()

func _do_gem() -> void:
	if _item_idx < 0:
		return
	if not has_node("/root/ForgeSys") or not has_node("/root/SaveManager"):
		return
	var gem_bag = get_node("/root/SaveManager").save_data.get("gem", {})
	var chosen := ""
	for gid in ["dragao", "fenix", "tartaruga", "furia"]:
		if int(gem_bag.get(gid, 0)) > 0:
			chosen = gid
			break
	if chosen == "":
		_result.text = "Material insuficiente: nenhuma gema"
		return
	var r = get_node("/root/ForgeSys").insert_gem(_item_idx, chosen)
	_result.text = r.get("msg", "")
	_refresh()

func _do_quality() -> void:
	if _item_idx < 0:
		return
	if has_node("/root/ForgeSys"):
		var r = get_node("/root/ForgeSys").upgrade_quality(_item_idx)
		_result.text = r.get("msg", "")
		_refresh()

func _do_fuse() -> void:
	if not has_node("/root/ForgeSys"):
		return
	var f = get_node("/root/ForgeSys")
	# Funde o menor nível que tenha lote completo.
	for lv in range(1, 12):
		var r: Dictionary = f.fuse_stones_max(lv)
		if bool(r.get("success", false)):
			_result.text = r.get("msg", "")
			_refresh()
			return
	_result.text = "Nenhuma fusão possível"
	_refresh()
