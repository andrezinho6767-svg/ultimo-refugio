extends Node
## Adaptador visual: aplica ícones reais nos painéis já existentes
## sem editar os scripts dos PRs de Mochila, Forja e Personagem.

const Catalog := preload("res://ui/icons/IconCatalog.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const SLOT_ART := "IconArt"
const TIP_ART := "IconTipArt"
const FORGE_STRIP := "IconForgeStrip"
const PORTRAIT_ART := "IconClassArt"

var _accum: float = 0.0
var _forge_sig: String = ""
var _placeholder: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.12:
		return
	_accum = 0.0
	var tree := get_tree()
	if tree == null:
		return
	_bind_tree(tree.root)
	Scale.apply_fonts(tree.root)


func bind_now() -> void:
	var tree := get_tree()
	if tree != null:
		_bind_tree(tree.root)
		Scale.apply_fonts(tree.root)


func _script_ends(node: Node, suffix: String) -> bool:
	var script: Variant = node.get_script()
	return script != null and str(script.resource_path).ends_with(suffix)


func _bind_tree(node: Node) -> void:
	if node == null:
		return
	if _script_ends(node, "ItemSlotButton.gd"):
		_bind_item_slot(node)
	elif _script_ends(node, "equip_slot_view.gd"):
		_bind_equip_slot(node)
	elif _script_ends(node, "ItemTooltip.gd"):
		_bind_tooltip(node)
	elif node.name == "ClassPortrait":
		_bind_portrait(node)
	elif node.name == "Forge" or (node.get_script() != null and str(node.get_script().resource_path).ends_with("ForgePanel.gd")):
		_bind_forge(node)
	elif node.name == "RarityLegend":
		_bind_rarity_legend(node)
	elif node.name.begins_with("Class_") and node is Button:
		_bind_class_button(node as Button)
	elif node is GridContainer:
		(node as GridContainer).add_theme_constant_override("h_separation", 10)
		(node as GridContainer).add_theme_constant_override("v_separation", 10)
	for child in node.get_children():
		_bind_tree(child)


func _bind_item_slot(slot: Node) -> void:
	var host := slot as Control
	if host == null:
		return
	host.custom_minimum_size = Vector2(maxf(host.custom_minimum_size.x, 80.0), maxf(host.custom_minimum_size.y, 80.0))
	var item: ItemData = slot.get("item_data") as ItemData
	var selected := false
	var border := Color(0.45, 0.42, 0.36)
	if item != null:
		border = item.rarity_color()
	_apply_slot_style(host, border, selected)
	var art := _ensure_art(host, SLOT_ART, 8.0)
	var tex: Texture2D = null
	if item != null:
		tex = Catalog.texture_for_item(item, _class_hint(item))
		if tex == null:
			tex = _placeholder_tex()
	_show_art(art, tex)
	var glyph := slot.get_node_or_null("Glyph") as CanvasItem
	if glyph != null:
		var missing := item != null and tex == _placeholder
		glyph.visible = item == null or missing
		if missing:
			host.move_child(glyph, host.get_child_count() - 1)
			if glyph is Label:
				(glyph as Label).add_theme_font_size_override("font_size", 28)


func _bind_equip_slot(slot: Node) -> void:
	var host_slot := slot as Control
	if host_slot != null:
		host_slot.custom_minimum_size = Vector2(maxf(host_slot.custom_minimum_size.x, 96.0), maxf(host_slot.custom_minimum_size.y, 108.0))
		var border := Color(0.46, 0.86, 0.96, 0.80)
		var equipped: ItemData = slot.get("item_data") as ItemData
		if equipped != null:
			border = equipped.rarity_color()
		_apply_slot_style(host_slot, border, false)
	var art := _ensure_art(slot as Control, SLOT_ART, 10.0)
	if art != null:
		art.offset_bottom = -36
	var item: ItemData = slot.get("item_data") as ItemData
	var tex: Texture2D = null
	if item != null:
		tex = Catalog.texture_for_item(item, _class_hint(item))
		if tex == null:
			tex = _placeholder_tex()
	else:
		var slot_id := str(slot.get("slot_id"))
		tex = Catalog.texture_for_item(_empty_slot_item(slot_id), _current_class())
	_show_art(art, tex)
	if art != null and item == null and tex != null:
		art.modulate = Color(1, 1, 1, 0.45)
	var glyph := slot.get_node_or_null("Glyph") as CanvasItem
	if glyph != null:
		glyph.visible = tex == null


func _bind_tooltip(tip: Node) -> void:
	# PanelContainer estica qualquer filho; o ícone fica no pai, ao lado do tooltip.
	var host := tip.get_parent() as Control
	if host == null:
		host = tip
	var art := host.get_node_or_null(TIP_ART) as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = TIP_ART
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
		art.size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
		art.z_index = 120
		art.z_as_relative = false
		host.add_child(art)
	if not tip.visible:
		art.visible = false
		return
	var item := _item_under_mouse()
	if item == null:
		item = _selected_item()
	var tex: Texture2D = null
	if item != null:
		tex = Catalog.texture_for_item(item, _class_hint(item))
		if tex == null:
			tex = _placeholder_tex()
	_show_art(art, tex)
	if tex != null:
		var tip_ctrl := tip as Control
		var tip_pos := tip_ctrl.global_position if tip_ctrl != null else Vector2.ZERO
		var tip_size := tip_ctrl.size if tip_ctrl != null else Vector2(280, 160)
		var pos := tip_pos + Vector2(-(Scale.ICON_DETAIL + 10), 8)
		if pos.x < 4.0:
			pos = tip_pos + Vector2(tip_size.x + 10.0, 8)
		art.global_position = pos
		art.z_index = 120
		if art.get_parent() != null:
			art.get_parent().move_child(art, art.get_parent().get_child_count() - 1)
		art.size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
		art.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)


func _bind_portrait(portrait: Node) -> void:
	var host := portrait as Control
	if host == null:
		return
	var art := host.get_node_or_null(PORTRAIT_ART) as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = PORTRAIT_ART
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		host.add_child(art)
	var key := str(portrait.get("class_key"))
	var tex := Catalog.texture_for_class(key)
	if tex == null:
		tex = _placeholder_tex()
	_show_art(art, tex)


func _bind_class_button(btn: Button) -> void:
	var key := btn.name.trim_prefix("Class_")
	var tex := Catalog.texture_for_class(key)
	if tex == null:
		tex = _placeholder_tex()
	btn.custom_minimum_size = Vector2(48, 48)
	btn.icon = tex
	btn.expand_icon = true
	btn.text = ""


func _bind_rarity_legend(legend: Node) -> void:
	if legend.get_node_or_null("IconRarityReady") != null:
		return
	var mark := Node.new()
	mark.name = "IconRarityReady"
	legend.add_child(mark)
	var keys := ["comum", "incomum", "raro", "epico", "lendario", "mitico"]
	var labels := _collect_labels(legend)
	for i in mini(keys.size(), labels.size()):
		var lbl := labels[i]
		var row := lbl.get_parent()
		if row == null or row.get_node_or_null("IconRarityArt") != null:
			continue
		var sample := ItemData.new()
		sample.nome = "Armadura"
		sample.slot = "armadura"
		sample.categoria = ItemData.CATEGORIA_EQUIPAMENTO
		sample.raridade = keys[i]
		var tex := Catalog.texture_for_item(sample)
		if tex == null:
			continue
		var art := TextureRect.new()
		art.name = "IconRarityArt"
		art.texture = tex
		art.custom_minimum_size = Vector2(32, 32)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(art)
		row.move_child(art, 0)


func _bind_forge(forge: Node) -> void:
	_bind_forge_list(forge)
	var strip := forge.get_node_or_null(FORGE_STRIP) as HBoxContainer
	if strip == null:
		strip = HBoxContainer.new()
		strip.name = FORGE_STRIP
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_constant_override("separation", 8)
		strip.position = Vector2(716, 308)
		var panel := forge.get_node_or_null("Panel") as Control
		if panel != null:
			panel.add_child(strip)
		else:
			forge.add_child(strip)
	_fill_forge_strip(strip, forge)
	_bind_socket_icons(forge)


func _bind_forge_list(forge: Node) -> void:
	var list := forge.get_node_or_null("Panel/List") as ItemList
	if list == null:
		return
	list.fixed_icon_size = Vector2i(Scale.ICON_SLOT, Scale.ICON_SLOT)
	var inv := forge.get_node_or_null("/root/InventorySys")
	if inv == null:
		return
	var raw: Array = inv.get_raw_inventory()
	for i in list.item_count:
		if i >= raw.size() or not (raw[i] is Dictionary):
			continue
		var item := ItemData.from_dict(raw[i], i)
		var tex := Catalog.texture_for_item(item, _class_hint(item))
		if tex == null and item.is_equipment():
			tex = _placeholder_tex()
		if tex != null:
			list.set_item_icon(i, tex)


func _fill_forge_strip(strip: HBoxContainer, forge: Node) -> void:
	var inv := forge.get_node_or_null("/root/InventorySys")
	var forge_sys := forge.get_node_or_null("/root/ForgeSys")
	if inv == null:
		return
	var idx := int(inv.selected_index)
	var item: ItemData = inv.get_item(idx) if idx >= 0 else null
	if item == null:
		var raw: Array = inv.get_raw_inventory()
		for i in raw.size():
			if raw[i] is Dictionary and str(raw[i].get("slot", "")) != "":
				item = ItemData.from_dict(raw[i], i)
				break
	var sig := "%s|%d|%s" % [item.uid if item != null else "", item.forge if item != null else -1, str(item.gems) if item != null else ""]
	var fuse_opt_sig := forge.get_node_or_null("Panel/FuseLevel") as OptionButton
	if fuse_opt_sig != null:
		sig += "|f%d" % fuse_opt_sig.selected
	if sig == _forge_sig and strip.get_child_count() > 0:
		return
	_forge_sig = sig
	for child in strip.get_children():
		child.queue_free()
	_add_strip_icon(strip, Catalog.texture_for_item(item, _class_hint(item)) if item != null else null, "Item")
	var next_level := 1
	if item != null:
		next_level = clampi(item.forge + 1, 1, 12)
	_add_strip_icon(strip, Catalog.texture_for_stone_level(next_level), "Pedra")
	if forge_sys != null and item != null and forge_sys.has_method("materials_for"):
		var raw_item := item.to_dict()
		raw_item["slot"] = item.slot
		raw_item["forge"] = item.forge
		var mats: Variant = forge_sys.materials_for(raw_item)
		if mats is Dictionary:
			for key in mats:
				_add_strip_icon(strip, Catalog.texture_for_material(str(key)), str(key))
	if item != null:
		for gid in item.gems:
			_add_strip_icon(strip, Catalog.texture_for_gem(str(gid)), str(gid))
	var fuse_level := 1
	var fuse_opt := forge.get_node_or_null("Panel/FuseLevel") as OptionButton
	if fuse_opt != null and fuse_opt.item_count > 0:
		fuse_level = fuse_opt.get_selected_id()
		if fuse_level <= 0:
			fuse_level = fuse_opt.selected + 1
	_add_strip_icon(strip, Catalog.texture_for_stone_level(fuse_level), "FusaoDe")
	_add_strip_icon(strip, Catalog.texture_for_stone_level(mini(fuse_level + 1, 12)), "FusaoPara")
	var gem_opt := forge.get_node_or_null("Panel/GemOption") as OptionButton
	if gem_opt != null and gem_opt.item_count > 0:
		var gid := str(gem_opt.get_item_metadata(gem_opt.selected))
		if gid != "":
			_add_strip_icon(strip, Catalog.texture_for_gem(gid), "GemaSel")


func _bind_socket_icons(forge: Node) -> void:
	var box := forge.get_node_or_null("Panel/SocketBox") as VBoxContainer
	if box == null:
		return
	var inv := forge.get_node_or_null("/root/InventorySys")
	if inv == null:
		return
	var idx := int(inv.selected_index)
	var item: ItemData = inv.get_item(idx) if idx >= 0 else null
	if item == null:
		return
	var gem_i := 0
	for row in box.get_children():
		if not (row is HBoxContainer):
			continue
		if gem_i >= item.gems.size():
			break
		if row.get_node_or_null("IconGemArt") != null:
			gem_i += 1
			continue
		var tex := Catalog.texture_for_gem(str(item.gems[gem_i]))
		if tex != null:
			var art := TextureRect.new()
			art.name = "IconGemArt"
			art.texture = tex
			art.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(art)
			row.move_child(art, 0)
		gem_i += 1


func _add_strip_icon(strip: HBoxContainer, tex: Texture2D, tip: String) -> void:
	if tex == null:
		return
	var art := TextureRect.new()
	art.texture = tex
	art.tooltip_text = tip
	art.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	art.size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_STOP
	strip.add_child(art)


func _ensure_art(host: Control, art_name: String, inset: float) -> TextureRect:
	if host == null:
		return null
	var art := host.get_node_or_null(art_name) as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = art_name
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.offset_left = inset
		art.offset_top = inset
		art.offset_right = -inset
		art.offset_bottom = -inset
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		host.add_child(art)
		# Mantém +nível e quantidade acima da arte.
		var plus := host.get_node_or_null("Plus")
		var qty := host.get_node_or_null("Qty")
		if plus != null:
			host.move_child(plus, host.get_child_count() - 1)
		if qty != null:
			host.move_child(qty, host.get_child_count() - 1)
	return art


func _apply_slot_style(host: Control, border: Color, selected: bool) -> void:
	var sb := Scale.slot_style(border, selected)
	if host is Button:
		var btn := host as Button
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("disabled", sb)
		btn.add_theme_stylebox_override("focus", sb)


func _placeholder_tex() -> Texture2D:
	if _placeholder != null:
		return _placeholder
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.10, 0.11, 0.16, 0.92))
	for x in 64:
		for t in 3:
			img.set_pixel(x, t, Color(0.86, 0.72, 0.36, 1))
			img.set_pixel(x, 63 - t, Color(0.86, 0.72, 0.36, 1))
			img.set_pixel(t, x, Color(0.86, 0.72, 0.36, 1))
			img.set_pixel(63 - t, x, Color(0.86, 0.72, 0.36, 1))
	for i in 18:
		img.set_pixel(23 + i, 32, Color(0.96, 0.90, 0.70, 0.85))
		img.set_pixel(32, 23 + i, Color(0.96, 0.90, 0.70, 0.85))
	_placeholder = ImageTexture.create_from_image(img)
	return _placeholder


func _show_art(art: TextureRect, tex: Texture2D) -> void:
	if art == null:
		return
	art.texture = tex
	art.visible = tex != null
	art.modulate = Color.WHITE


func _item_under_mouse() -> ItemData:
	var tree := get_tree()
	if tree == null:
		return null
	var mouse := tree.root.get_mouse_position()
	return _find_item_at(tree.root, mouse)


func _find_item_at(node: Node, mouse: Vector2) -> ItemData:
	if _script_ends(node, "ItemSlotButton.gd"):
		var slot := node as Control
		var data: ItemData = node.get("item_data") as ItemData
		if slot != null and data != null and slot.get_global_rect().has_point(mouse):
			return data
	elif node.get_script() != null and str(node.get_script().resource_path).ends_with("equip_slot_view.gd"):
		var host := node as Control
		var item: ItemData = node.get("item_data") as ItemData
		if host != null and item != null and host.get_global_rect().has_point(mouse):
			return item
	for child in node.get_children():
		var found := _find_item_at(child, mouse)
		if found != null:
			return found
	return null


func _selected_item() -> ItemData:
	var inv := get_node_or_null("/root/InventorySys")
	if inv == null:
		return null
	var idx := int(inv.selected_index)
	if idx >= 0:
		return inv.get_item(idx)
	return null


func _class_hint(item: ItemData) -> String:
	if item != null and item.inv_index >= 0:
		var inv := get_node_or_null("/root/InventorySys")
		if inv != null:
			var raw: Dictionary = inv.get_item_dict(item.inv_index)
			var cls := str(raw.get("classe", raw.get("class", raw.get("cls", ""))))
			if cls != "":
				return cls
	return _current_class()


func _current_class() -> String:
	var save := get_node_or_null("/root/SaveManager")
	if save != null and save.get("save_data") is Dictionary:
		return str((save.get("save_data") as Dictionary).get("classe", "warrior"))
	return "warrior"


func _empty_slot_item(slot_id: String) -> ItemData:
	var item := ItemData.new()
	item.slot = slot_id
	item.categoria = ItemData.CATEGORIA_EQUIPAMENTO
	item.raridade = "comum"
	item.nome = slot_id
	return item


func _collect_labels(node: Node) -> Array[Label]:
	var out: Array[Label] = []
	if node is Label:
		out.append(node as Label)
	for child in node.get_children():
		out.append_array(_collect_labels(child))
	return out
