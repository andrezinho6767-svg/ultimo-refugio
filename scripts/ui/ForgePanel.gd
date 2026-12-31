extends Control
## Painel básico da Forja: upgrade, fusão de pedras e soquetes/gemas.
## Toda regra de custo/chance/consumo fica no ForgeSys; persistência no SaveManager.

const SLOT_SCENE := preload("res://scenes/ui/ItemSlot.tscn")
const ItemSlotFactory := preload("res://scripts/ui/ItemSlotFactory.gd")
const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")

var _item_index: int = -1
var _fuse_level: int = 1
var _selected_gem: String = "dragao"

var _list: ItemList
var _msg: Label
var _info: RichTextLabel
var _gold_lbl: Label
var _forge_btn: Button
var _fuse_btn: Button
var _fuse_info: Label
var _socket_box: VBoxContainer
var _gem_option: OptionButton
var _strip: HBoxContainer
var _mat_header: Label


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I:
		var flow := get_node_or_null("/root/GameFlow")
		if flow != null and flow.has_method("go_to_scene"):
			flow.go_to_scene("res://scenes/ui/Bag.tscn", false)
		else:
			get_tree().change_scene_to_file("res://scenes/ui/Bag.tscn")
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bind_nodes()
	_apply_theme()
	_ensure_materials_header()
	if has_node("/root/InventorySys"):
		get_node("/root/InventorySys").ensure_ready()
		var pre: int = int(get_node("/root/InventorySys").selected_index)
		if pre >= 0:
			_item_index = pre
	if _list != null:
		_list.item_selected.connect(_on_list_select)
	var back := get_node_or_null("Panel/Back") as Button
	if back != null:
		back.pressed.connect(_go_back)
	if _forge_btn != null:
		_forge_btn.pressed.connect(_do_forge)
	var spirit := get_node_or_null("Panel/SpiritBtn") as Button
	if spirit != null:
		spirit.pressed.connect(func() -> void: _set_msg("Forja Espiritual exige item +12 e Essência.", false))
	if _fuse_btn != null:
		_fuse_btn.pressed.connect(_do_fuse)
	refresh()


func _bind_nodes() -> void:
	_list = get_node_or_null("Panel/List") as ItemList
	_msg = get_node_or_null("Panel/Msg") as Label
	_info = get_node_or_null("Panel/Info") as RichTextLabel
	_gold_lbl = get_node_or_null("Panel/GoldLabel") as Label
	_forge_btn = get_node_or_null("Panel/ForgeBtn") as Button
	_fuse_btn = get_node_or_null("Panel/FuseBtn") as Button
	_fuse_info = get_node_or_null("Panel/FuseInfo") as Label
	_socket_box = get_node_or_null("Panel/SocketBox") as VBoxContainer
	_gem_option = get_node_or_null("Panel/GemOption") as OptionButton
	_strip = get_node_or_null("Panel/ItemStrip") as HBoxContainer
	if _list == null or _forge_btn == null:
		_build_fallback()


func _build_fallback() -> void:
	var panel := get_node_or_null("Panel") as Control
	if panel == null:
		panel = Panel.new()
		panel.name = "Panel"
		add_child(panel)
	if _list == null:
		_list = ItemList.new()
		_list.name = "List"
		_list.position = Vector2(20, 50)
		_list.size = Vector2(280, 360)
		panel.add_child(_list)
	if _forge_btn == null:
		_forge_btn = Button.new()
		_forge_btn.name = "ForgeBtn"
		_forge_btn.text = "Forjar"
		panel.add_child(_forge_btn)
	if _msg == null:
		_msg = Label.new()
		_msg.name = "Msg"
		panel.add_child(_msg)


func _apply_theme() -> void:
	if get_node_or_null("ForgeBG") == null:
		var bg := ColorRect.new()
		bg.name = "ForgeBG"
		bg.color = Color(0.05, 0.06, 0.09, 1)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
		move_child(bg, 0)
	var panel := get_node_or_null("Panel") as Panel
	if panel != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.10, 0.14, 0.96)
		sb.border_color = Color(0.78, 0.63, 0.30, 0.92)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		panel.add_theme_stylebox_override("panel", sb)


func _ensure_materials_header() -> void:
	_mat_header = get_node_or_null("MaterialsHeader") as Label
	if _mat_header == null:
		_mat_header = Label.new()
		_mat_header.name = "MaterialsHeader"
		_mat_header.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_mat_header.offset_top = 4.0
		_mat_header.offset_bottom = 28.0
		_mat_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mat_header.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
		add_child(_mat_header)


func refresh() -> void:
	_refresh_header()
	_refresh_list()
	_refresh_strip()
	_refresh_info()
	_refresh_fusion()
	_refresh_sockets()


func _refresh_header() -> void:
	if not has_node("/root/SaveManager"):
		return
	var save := get_node("/root/SaveManager")
	var s: Dictionary = save.save_data
	var m: Dictionary = s.get("mat", {})
	var forge := get_node_or_null("/root/ForgeSys")
	var p1 := int(forge.get_stone_count(1)) if forge != null and forge.has_method("get_stone_count") else int(m.get("pedra", 0))
	var gold := int(save.get_ouro()) if save.has_method("get_ouro") else int(s.get("ouro", 0))
	var txt := "Ouro: %d  |  Pedra +1: %d  |  Pedra +2: %d  |  Frag: %d  |  Pérola: %d  |  Broca: %d  |  Selo: %d" % [
		gold,
		p1,
		int(m.get("pedra_2", 0)),
		int(m.get("frag", 0)),
		int(m.get("perola", 0)),
		int(m.get("broca", 0)),
		int(m.get("selo", 0)),
	]
	if _mat_header != null:
		_mat_header.text = txt
	if _gold_lbl != null:
		_gold_lbl.text = txt


func _refresh_list() -> void:
	if _list == null or not has_node("/root/SaveManager"):
		return
	_list.clear()
	var inv: Array = get_node("/root/SaveManager").save_data.get("inv", [])
	var first_gear := -1
	for i in inv.size():
		if not (inv[i] is Dictionary):
			continue
		var item: Dictionary = inv[i]
		var suffix := "" if str(item.get("slot", "")) != "" else "  (não forjável)"
		var fg := int(item.get("forge", 0))
		_list.add_item("%s%s%s" % [item.get("nome", "Item"), ("  +%d" % fg) if fg > 0 else "", suffix])
		_list.set_item_metadata(i, i)
		if first_gear < 0 and str(item.get("slot", "")) != "":
			first_gear = i
	if _list.item_count == 0:
		_list.add_item("Mochila vazia — nenhum item para forjar")
		_list.set_item_disabled(0, true)
		_item_index = -1
		return
	if _item_index < 0 or _item_index >= inv.size():
		_item_index = first_gear
	if _item_index >= 0 and _item_index < _list.item_count:
		_list.select(_item_index)


func _refresh_strip() -> void:
	if _strip == null or not has_node("/root/InventorySys"):
		return
	for c in _strip.get_children():
		c.queue_free()
	var inv_sys := get_node("/root/InventorySys")
	var inv: Array = inv_sys.get_raw_inventory()
	for i in inv.size():
		if not (inv[i] is Dictionary):
			continue
		var data := ItemDataScript.from_dict(inv[i], i)
		if not data.is_equipment():
			continue
		var slot := ItemSlotFactory.instantiate_slot()
		if slot == null:
			push_error("ForgePanel: instantiate() as ItemSlotButton devolveu Nil")
			continue
		slot.custom_minimum_size = Vector2(56, 56)
		slot.setup_item(data, i, "inv", i == _item_index)
		var idx := i
		slot.pressed.connect(func() -> void:
			_item_index = idx
			refresh()
		)
		_strip.add_child(slot)


func _current_item() -> Dictionary:
	if not has_node("/root/SaveManager"):
		return {}
	var inv: Array = get_node("/root/SaveManager").save_data.get("inv", [])
	if _item_index < 0 or _item_index >= inv.size() or not (inv[_item_index] is Dictionary):
		return {}
	return inv[_item_index]


func _refresh_info() -> void:
	var item := _current_item()
	var forge := get_node_or_null("/root/ForgeSys")
	if item.is_empty() or forge == null:
		if _info != null:
			_info.text = "Selecione um equipamento da mochila."
		if _forge_btn != null:
			_forge_btn.disabled = true
		return
	if str(item.get("slot", "")) == "":
		if _info != null:
			_info.text = "Consumíveis e materiais não podem ser forjados."
		if _forge_btn != null:
			_forge_btn.disabled = true
		_set_msg("Consumíveis não podem ser forjados", false)
		return
	var preview: Dictionary = forge.preview_forge(item) if forge.has_method("preview_forge") else {}
	var data := ItemDataScript.from_dict(item, _item_index)
	var inv_sys := get_node_or_null("/root/InventorySys")
	var gems: Dictionary = inv_sys.gem_catalog() if inv_sys != null else {}
	var lines: PackedStringArray = []
	lines.append("[color=#%s][b]%s[/b][/color]" % [data.rarity_color().to_html(false), data.display_name()])
	lines.append("Raridade: %s" % data.rarity_label())
	lines.append("Nível atual: +%d" % int(preview.get("nivel_atual", data.forge)))
	if bool(preview.get("maximo", false)):
		lines.append("Próximo nível: máximo atingido")
	else:
		lines.append("Próximo nível: +%d" % int(preview.get("proximo_nivel", data.forge + 1)))
		lines.append("Pedra necessária: %d× %s (possui %d)" % [
			int(preview.get("pedra_qtd", 0)),
			str(preview.get("pedra_nome", "Pedra")),
			int(preview.get("pedra_possui", 0)),
		])
		lines.append("Ouro necessário: %d" % int(preview.get("ouro", 0)))
		lines.append("Materiais: %s" % str(preview.get("materiais_txt", "")))
		lines.append("Chance: %d%%" % int(float(preview.get("chance", 0.0)) * 100.0))
	lines.append("Stats: %s" % data.format_stats())
	lines.append("Soquetes: %s" % data.format_sockets())
	lines.append("Gemas: %s" % data.format_gems(gems))
	if _info != null:
		_info.text = "\n".join(lines)
	if _forge_btn != null:
		_forge_btn.disabled = not bool(preview.get("pode", false))
		_forge_btn.text = "Forjar (+%d → +%d)" % [data.forge, mini(data.forge + 1, 12)]
	if _msg != null and _msg.text == "":
		_msg.text = str(preview.get("motivo", ""))


func _refresh_fusion() -> void:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge == null:
		return
	var ratio := int(forge.fusion_ratio(_fuse_level)) if forge.has_method("fusion_ratio") else 0
	var have := int(forge.get_stone_count(_fuse_level)) if forge.has_method("get_stone_count") else 0
	var next_name := str(forge.stone_name(_fuse_level + 1)) if forge.has_method("stone_name") else "Pedra"
	var cur_name := str(forge.stone_name(_fuse_level)) if forge.has_method("stone_name") else "Pedra"
	if _fuse_info != null:
		if ratio <= 0:
			_fuse_info.text = "%s não pode ser fundida." % cur_name
		else:
			_fuse_info.text = "%d× %s  →  1× %s    |    Possui: %d" % [ratio, cur_name, next_name, have]
	if _fuse_btn != null:
		var check: Dictionary = forge.can_fuse(_fuse_level) if forge.has_method("can_fuse") else {"ok": false}
		_fuse_btn.disabled = not bool(check.get("ok", false))
		_fuse_btn.text = "Fundir %s" % cur_name
	var opt := get_node_or_null("Panel/FuseLevel") as OptionButton
	if opt != null and opt.item_count == 0:
		for lv in range(1, 12):
			opt.add_item("Pedra +%d" % lv, lv)
		opt.selected = 0
		if not opt.item_selected.is_connected(_on_fuse_level):
			opt.item_selected.connect(_on_fuse_level)


func _refresh_sockets() -> void:
	if _socket_box == null:
		return
	for c in _socket_box.get_children():
		c.queue_free()
	var item := _current_item()
	var forge := get_node_or_null("/root/ForgeSys")
	if item.is_empty() or str(item.get("slot", "")) == "":
		var empty := Label.new()
		empty.text = "Selecione um equipamento para ver os soquetes."
		_socket_box.add_child(empty)
		return
	var sockets := int(item.get("sockets", 0))
	var gems: Array = item.get("gems", []) if item.get("gems", []) is Array else []
	var title := Label.new()
	title.text = "Soquetes: %d / 2    Brocas: %d" % [sockets, int(forge.get_mat_count("broca")) if forge != null and forge.has_method("get_mat_count") else 0]
	_socket_box.add_child(title)
	if sockets < 2:
		var open_btn := Button.new()
		open_btn.name = "OpenSocketBtn"
		open_btn.text = "Abrir soquete (1 Broca)"
		open_btn.disabled = forge == null or int(forge.get_mat_count("broca")) < 1
		open_btn.pressed.connect(_do_open_socket)
		_socket_box.add_child(open_btn)
	for s in sockets:
		var row := HBoxContainer.new()
		var lab := Label.new()
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if s < gems.size():
			lab.text = "Soquete %d: %s" % [s + 1, _gem_name(str(gems[s]))]
			var rm := Button.new()
			rm.text = "Remover"
			var si := s
			rm.pressed.connect(func() -> void: _do_remove_gem(si))
			row.add_child(lab)
			row.add_child(rm)
		else:
			lab.text = "Soquete %d: vazio" % [s + 1]
			row.add_child(lab)
		_socket_box.add_child(row)
	_fill_gem_options()


func _fill_gem_options() -> void:
	if _gem_option == null:
		return
	_gem_option.clear()
	var inv_sys := get_node_or_null("/root/InventorySys")
	var forge := get_node_or_null("/root/ForgeSys")
	var catalog: Dictionary = inv_sys.gem_catalog() if inv_sys != null else {}
	var i := 0
	var select_i := 0
	for gid in catalog:
		var qty := int(forge.gem_count(str(gid))) if forge != null and forge.has_method("gem_count") else 0
		var nome := str((catalog[gid] as Dictionary).get("nome", gid)) if catalog[gid] is Dictionary else str(gid)
		_gem_option.add_item("%s (%d)" % [nome, qty], i)
		_gem_option.set_item_metadata(i, str(gid))
		if str(gid) == _selected_gem:
			select_i = i
		i += 1
	if _gem_option.item_count > 0:
		_gem_option.select(select_i)
	if not _gem_option.item_selected.is_connected(_on_gem_chosen):
		_gem_option.item_selected.connect(_on_gem_chosen)
	var insert_btn := get_node_or_null("Panel/InsertGemBtn") as Button
	if insert_btn != null:
		if not insert_btn.pressed.is_connected(_do_insert_gem):
			insert_btn.pressed.connect(_do_insert_gem)
		var item := _current_item()
		var sockets := int(item.get("sockets", 0))
		var gems: Array = item.get("gems", []) if item.get("gems", []) is Array else []
		var qty := int(forge.gem_count(_selected_gem)) if forge != null and forge.has_method("gem_count") else 0
		insert_btn.disabled = item.is_empty() or gems.size() >= sockets or qty < 1


func _gem_name(gid: String) -> String:
	var inv_sys := get_node_or_null("/root/InventorySys")
	if inv_sys != null:
		var cat: Dictionary = inv_sys.gem_catalog()
		if cat.has(gid) and cat[gid] is Dictionary:
			return str((cat[gid] as Dictionary).get("nome", gid))
	return gid


func _on_list_select(index: int) -> void:
	_item_index = index
	if _msg != null:
		_msg.text = ""
	_refresh_info()
	_refresh_sockets()
	_refresh_strip()


func _on_fuse_level(index: int) -> void:
	var opt := get_node_or_null("Panel/FuseLevel") as OptionButton
	if opt != null:
		_fuse_level = opt.get_item_id(index)
	_refresh_fusion()


func _on_gem_chosen(index: int) -> void:
	if _gem_option != null:
		_selected_gem = str(_gem_option.get_item_metadata(index))
	_refresh_sockets()


func _do_forge() -> void:
	if _item_index < 0:
		_set_msg("Selecione um item", false)
		return
	if not has_node("/root/ForgeSys"):
		_set_msg("Forja indisponível", false)
		return
	var r: Dictionary = get_node("/root/ForgeSys").forge(_item_index)
	_set_msg(str(r.get("msg", "")), bool(r.get("success", false)))
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("ui_forge_ok" if bool(r.get("success", false)) else "ui_forge_fail")
	refresh()


func _do_fuse() -> void:
	if not has_node("/root/ForgeSys"):
		return
	var r: Dictionary = get_node("/root/ForgeSys").fuse_stones(_fuse_level)
	_set_msg(str(r.get("msg", "")), bool(r.get("success", false)))
	refresh()


func _do_open_socket() -> void:
	if _item_index < 0 or not has_node("/root/ForgeSys"):
		return
	var r: Dictionary = get_node("/root/ForgeSys").open_socket(_item_index)
	_set_msg(str(r.get("msg", "")), bool(r.get("success", false)))
	refresh()


func _do_insert_gem() -> void:
	if _item_index < 0 or not has_node("/root/ForgeSys"):
		return
	var r: Dictionary = get_node("/root/ForgeSys").insert_gem(_item_index, _selected_gem)
	_set_msg(str(r.get("msg", "")), bool(r.get("success", false)))
	refresh()


func _do_remove_gem(socket_index: int) -> void:
	if _item_index < 0 or not has_node("/root/ForgeSys"):
		return
	var r: Dictionary = get_node("/root/ForgeSys").remove_gem(_item_index, socket_index)
	_set_msg(str(r.get("msg", "")), bool(r.get("success", false)))
	refresh()


func _set_msg(text: String, ok: bool) -> void:
	if _msg == null:
		return
	_msg.text = text
	_msg.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6) if ok else Color(1.0, 0.55, 0.45))


func _go_back() -> void:
	var target := "res://scenes/lobby/Lobby.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("daily_back_target"):
		target = str(flow.daily_back_target())
	if flow != null and flow.has_method("go_to_scene"):
		flow.go_to_scene(target, false)
	else:
		get_tree().change_scene_to_file(target)
