extends Control
# Tela da Forja — mostra ouro e materiais disponíveis, custo e chance do item selecionado.

var _mat_label: Label


func _ready() -> void:
	$Panel/Back.pressed.connect(func():
		var target := "res://scenes/MainMenu.tscn"
		var flow := get_node_or_null("/root/GameFlow")
		if flow and flow.has_method("daily_back_target"):
			target = flow.daily_back_target()
		if flow and flow.has_method("go_to_scene"):
			flow.go_to_scene(target, false)
		else:
			get_tree().change_scene_to_file(target))
	$Panel/ForgeBtn.pressed.connect(_forge)
	$Panel/List.item_selected.connect(_on_select)
	$Panel/SpiritBtn.pressed.connect(_spirit)
	_add_extra_buttons()
	_apply_dark_theme()
	_add_materials_header()
	refresh()


func _apply_dark_theme() -> void:
	var bg := ColorRect.new()
	bg.name = "ForgeBG"
	bg.color = Color(0.05, 0.06, 0.09, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)
	if has_node("Panel"):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.10, 0.14, 0.96)
		sb.border_color = Color(0.78, 0.63, 0.30, 0.92)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		$Panel.add_theme_stylebox_override("panel", sb)


func _add_materials_header() -> void:
	_mat_label = Label.new()
	_mat_label.name = "MaterialsHeader"
	_mat_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_mat_label.offset_top = 8.0
	_mat_label.offset_bottom = 36.0
	_mat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mat_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	add_child(_mat_label)


func _refresh_materials() -> void:
	if _mat_label == null or not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager").save_data
	var m: Dictionary = s.get("mat", {})
	_mat_label.text = "Ouro: %d  |  Pedra +1: %d  |  +2: %d  |  Broca: %d  |  Frag: %d  |  Pérola: %d  |  Essência: %d" % [
		int(s.get("ouro", 0)),
		int(m.get("pedra", 0)),
		int(m.get("pedra_2", 0)),
		int(m.get("broca", 0)),
		int(m.get("frag", 0)),
		int(m.get("perola", 0)),
		int(m.get("essencia", 0)),
	]


func refresh() -> void:
	_refresh_materials()
	var list = $Panel/List
	list.clear()
	if not has_node("/root/SaveManager"):
		return
	for item in get_node("/root/SaveManager").save_data.get("inv", []):
		if not (item is Dictionary):
			continue
		var suffix := "" if str(item.get("slot", "")) != "" else "  (não forjável)"
		var fg := int(item.get("forge", 0))
		list.add_item("%s%s%s" % [item.get("nome", "Item"), ("  +%d" % fg) if fg > 0 else "", suffix])
	if list.item_count == 0:
		list.add_item("Bolsa vazia — nenhum item para forjar")
		list.set_item_disabled(0, true)


func _forge() -> void:
	var sel = $Panel/List.get_selected_items()
	if sel.is_empty():
		$Panel/Msg.text = "Selecione um item"
		return
	if not has_node("/root/ForgeSys"):
		$Panel/Msg.text = "Forja indisponível"
		return
	var r = get_node("/root/ForgeSys").forge(sel[0])
	$Panel/Msg.text = r.get("msg", "")
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("ui_forge_ok" if bool(r.get("success", false)) else "ui_forge_fail")
	refresh()


func _spirit() -> void:
	$Panel/Msg.text = "Forja Espiritual (requer +12)"


func _on_select(index: int) -> void:
	if not has_node("/root/ForgeSys") or not has_node("/root/SaveManager"):
		return
	var inv = get_node("/root/SaveManager").save_data.get("inv", [])
	if index < 0 or index >= inv.size() or not (inv[index] is Dictionary):
		return
	var item: Dictionary = inv[index]
	if str(item.get("slot", "")) == "":
		$Panel/Msg.text = "Consumíveis não podem ser forjados"
		return
	var f = get_node("/root/ForgeSys")
	var mat_txt: String = f.format_materials(f.materials_for(item)) if f.has_method("format_materials") else ""
	$Panel/Msg.text = "Custo: %d ouro + %s · sucesso garantido" % [f.cost_for(item), mat_txt]


func _add_extra_buttons() -> void:
	if not has_node("Panel"):
		return
	var fuse := Button.new()
	fuse.name = "FuseBtn"
	fuse.text = "Fundir Pedras"
	fuse.offset_left = 370.0
	fuse.offset_top = 230.0
	fuse.offset_right = 540.0
	fuse.offset_bottom = 270.0
	fuse.pressed.connect(_fuse)
	$Panel.add_child(fuse)
	var sock := Button.new()
	sock.name = "SocketBtn"
	sock.text = "Abrir Soquete"
	sock.offset_left = 550.0
	sock.offset_top = 50.0
	sock.offset_right = 720.0
	sock.offset_bottom = 90.0
	sock.pressed.connect(_socket)
	$Panel.add_child(sock)
	var gem := Button.new()
	gem.name = "GemBtn"
	gem.text = "Encaixar Gema"
	gem.offset_left = 550.0
	gem.offset_top = 100.0
	gem.offset_right = 720.0
	gem.offset_bottom = 140.0
	gem.pressed.connect(_gem)
	$Panel.add_child(gem)


func _selected_index() -> int:
	var sel = $Panel/List.get_selected_items()
	if sel.is_empty():
		return -1
	return int(sel[0])


func _fuse() -> void:
	if not has_node("/root/ForgeSys"):
		$Panel/Msg.text = "Forja indisponível"
		return
	var f = get_node("/root/ForgeSys")
	for lv in range(1, 12):
		var r: Dictionary = f.fuse_stones_max(lv)
		if bool(r.get("success", false)):
			$Panel/Msg.text = r.get("msg", "")
			refresh()
			return
	$Panel/Msg.text = "Nenhuma fusão possível"


func _socket() -> void:
	var idx := _selected_index()
	if idx < 0:
		$Panel/Msg.text = "Selecione um item"
		return
	if not has_node("/root/ForgeSys"):
		$Panel/Msg.text = "Forja indisponível"
		return
	var r: Dictionary = get_node("/root/ForgeSys").open_socket(idx)
	$Panel/Msg.text = r.get("msg", "")
	refresh()


func _gem() -> void:
	var idx := _selected_index()
	if idx < 0:
		$Panel/Msg.text = "Selecione um item"
		return
	if not has_node("/root/ForgeSys") or not has_node("/root/SaveManager"):
		$Panel/Msg.text = "Forja indisponível"
		return
	var gem_bag: Dictionary = get_node("/root/SaveManager").save_data.get("gem", {})
	var chosen := ""
	for gid in ["dragao", "fenix", "tartaruga", "furia"]:
		if int(gem_bag.get(gid, 0)) > 0:
			chosen = gid
			break
	if chosen == "":
		$Panel/Msg.text = "Material insuficiente: nenhuma gema"
		return
	var r: Dictionary = get_node("/root/ForgeSys").insert_gem(idx, chosen)
	$Panel/Msg.text = r.get("msg", "")
	refresh()
