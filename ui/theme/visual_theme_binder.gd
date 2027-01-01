extends Node
## Aplica o tema compartilhado em Mochila, Forja e, depois, Equipamentos.
## Não altera sistemas: só estilo, textos de botão e ícone de detalhe.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Catalog := preload("res://ui/icons/IconCatalog.gd")

const DETAIL_ART := "ThemeDetailArt"
const BAG_LABELS := {
	"EquipBtn": "Equipar",
	"UseBtn": "Usar Poção",
	"SellBtn": "Vender Item",
	"ForgeBtn": "Abrir Forja",
	"Back": "Voltar ao Lobby",
	"Filter_todos": "Todos",
	"Filter_equipamento": "Equipamentos",
	"Filter_consumivel": "Consumíveis",
	"Filter_material": "Materiais",
}
const FORGE_LABELS := {
	"SpiritBtn": "Forja Espiritual",
	"FuseBtn": "Fundir Pedras",
	"InsertGemBtn": "Engastar Gema",
	"Back": "Voltar ao Lobby",
	"OpenSocketBtn": "Abrir Soquete",
}
const PENDING_PANELS := {
	"Achievements": true,
	"CareerStats": true,
	"Credits": true,
	"Daily": true,
	"Equipment": true,
	"ModeSelect": true,
	"PauseMenu": true,
	"Settings": true,
	"StageSelect": true,
	"StatsPanel": true,
	"Talents": true,
	"Victory": true,
	"Skills": true,
	"Missions": true,
	"Consumables": true,
}

var _accum: float = 0.0
var _placeholder: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.10:
		return
	_accum = 0.0
	bind_now()


func bind_now() -> void:
	var tree := get_tree()
	if tree == null:
		return
	_bind_tree(tree.root)
	_polish_lobby_chrome(tree.root)
	_refresh_gem_grades(tree.root)
	Scale.apply_fonts(tree.root)


func _script_ends(node: Node, suffix: String) -> bool:
	var script: Variant = node.get_script()
	return script != null and str(script.resource_path).ends_with(suffix)


func _bind_tree(node: Node) -> void:
	if node == null:
		return
	if node.name == "QuantityPanel" or node.name == "QuantityHost" or _script_ends(node, "quantity_panel.gd"):
		if node.has_method("_apply_modal_style"):
			node.call("_apply_modal_style")
		return
	if node.name == "Bag" or _script_ends(node, "BagUI.gd"):
		_bind_bag(node)
	elif node.name == "Forge" or _script_ends(node, "ForgePanel.gd"):
		_bind_forge(node)
	elif node.name == "CharacterEquipment" or _script_ends(node, "character_equipment.gd"):
		_bind_equipment(node)
	elif node.name == "Shop" or _script_ends(node, "ShopUI.gd"):
		_bind_shop(node)
	elif node.name == "LobbyTabs" or _script_ends(node, "lobby_tabs.gd"):
		_bind_lobby_tabs(node)
	elif node.name in ["LotteryPanel", "SkillsPanel", "MissionsPanel", "RankingPanel", "LinhagemPanel", "TrajesPanel"]:
		_bind_overlay_panel(node)
	elif _is_pending_panel(node):
		_bind_generic_panel(node)
	elif _script_ends(node, "equip_slot_view.gd"):
		_bind_equip_slot(node)
	elif _script_ends(node, "ItemSlotButton.gd"):
		_bind_slot(node)
	elif _script_ends(node, "ItemTooltip.gd"):
		_bind_tooltip(node)
	for child in node.get_children():
		_bind_tree(child)


func _bind_bag(bag: Node) -> void:
	var host := bag as Control
	if host != null:
		host.theme = ThemeKit.shared_theme()
	ThemeKit.apply_scene_dim(bag, "BagBG")
	var panel := bag.get_node_or_null("Panel") as Control
	ThemeKit.style_panel(panel)
	_style_labels(bag)
	_style_buttons(bag, BAG_LABELS)
	_ensure_detail_icon(bag, "Panel/Detail")
	var grid := bag.get_node_or_null("Panel/ItemScroll/GridContainer") as GridContainer
	if grid != null:
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
	var detail := bag.get_node_or_null("Panel/Detail") as RichTextLabel
	if detail != null:
		detail.add_theme_font_size_override("normal_font_size", Scale.FONT_MIN)
		detail.add_theme_font_size_override("bold_font_size", Scale.FONT_MIN)


func _bind_forge(forge: Node) -> void:
	var host := forge as Control
	if host != null:
		host.theme = ThemeKit.shared_theme()
	ThemeKit.apply_scene_dim(forge, "ForgeBG")
	var panel := forge.get_node_or_null("Panel") as Control
	ThemeKit.style_panel(panel)
	_style_labels(forge)
	_style_buttons(forge, FORGE_LABELS)
	_relabel_forge_actions(forge)
	_ensure_forge_detail_icon(forge)
	var info := forge.get_node_or_null("Panel/Info") as RichTextLabel
	if info != null:
		info.add_theme_font_size_override("normal_font_size", Scale.FONT_MIN)
		info.add_theme_font_size_override("bold_font_size", Scale.FONT_MIN)
	var list := forge.get_node_or_null("Panel/List") as ItemList
	if list != null:
		list.add_theme_font_size_override("font_size", Scale.FONT_MIN)
		list.fixed_icon_size = Vector2i(Scale.ICON_SLOT, Scale.ICON_SLOT)


const EQUIP_LABELS := {
	"BackBtn": "Voltar ao Lobby",
	"EquipBtn": "Equipar",
	"UnequipBtn": "Desequipar",
	"StatsDetailBtn": "Detalhar atributos",
	"ApplyClassBtn": "Usar Classe",
}


func _bind_equipment(panel: Node) -> void:
	var host := panel as Control
	if host != null:
		host.theme = ThemeKit.shared_theme()
	var dim := panel.get_node_or_null("Dim") as ColorRect
	if dim != null:
		dim.color = Color(0.02, 0.04, 0.08, 0.42)
	var shell := panel.get_node_or_null("Shell") as Control
	ThemeKit.style_panel(shell)
	_style_inner_panels(panel)
	_style_labels(panel)
	_style_buttons(panel, EQUIP_LABELS)
	var stats_btn := panel.find_child("StatsDetailBtn", true, false) as Button
	if stats_btn != null:
		if stats_btn.text.begins_with("Ocultar"):
			stats_btn.text = "Ocultar atributos"
		elif stats_btn.text.begins_with("Detalhar"):
			stats_btn.text = "Detalhar atributos"
	_ensure_equipment_detail_icon(panel)


func _is_pending_panel(node: Node) -> bool:
	return PENDING_PANELS.has(str(node.name))


func _bind_generic_panel(panel: Node) -> void:
	var host := panel as Control
	if host != null:
		host.theme = ThemeKit.shared_theme()
	ThemeKit.apply_scene_dim(panel, "Dim")
	_style_inner_panels(panel)
	_style_labels(panel)
	_style_buttons(panel, {})
	for rect in panel.find_children("*", "ColorRect", true, false):
		var bg := rect as ColorRect
		if bg != null and bg.anchor_right >= 0.99 and bg.anchor_bottom >= 0.99 and bg.color.a > 0.5:
			bg.color = ThemeKit.SCENE_DIM


func _bind_lobby_tabs(tabs: Node) -> void:
	var panel := tabs.find_child("TabPanel", true, false) as Control
	if panel != null:
		ThemeKit.apply_lobby_chrome(panel)
	var body := tabs.find_child("TabBody", true, false) as RichTextLabel
	if body != null:
		body.add_theme_font_size_override("normal_font_size", Scale.FONT_BODY)
		body.add_theme_font_size_override("bold_font_size", Scale.FONT_BODY + 1)
	Scale.apply_fonts(tabs)


func _bind_overlay_panel(panel: Node) -> void:
	var host := panel as Control
	if host != null:
		host.theme = ThemeKit.shared_theme()
	for shell_name in ["LotteryShell", "Shell", "RankingShell"]:
		var shell := panel.get_node_or_null(shell_name) as Control
		if shell != null:
			ThemeKit.style_panel(shell)
	Scale.apply_fonts(panel)


func _bind_shop(shop: Node) -> void:
	var host := shop as Control
	if host != null:
		host.theme = ThemeKit.shared_theme()
	ThemeKit.apply_scene_dim(shop, "ShopBG")
	var panel := shop.get_node_or_null("Panel") as Control
	ThemeKit.style_panel(panel)
	_style_labels(shop)
	_style_buttons(shop, {"Buy": "Comprar Item", "Back": "Voltar ao Lobby", "RotateBtn": "Novas ofertas"})
	var title := shop.get_node_or_null("Panel/Title") as Label
	ThemeKit.style_label(title, true)


func _refresh_gem_grades(root: Node) -> void:
	var bag := root.find_child("BagOverlay", true, false)
	if bag == null:
		bag = root.find_child("Bag", true, false)
	if bag != null:
		var Strip := load("res://ui/bag/gem_grade_strip.gd")
		if Strip != null:
			Strip.refresh(bag)


func _polish_lobby_chrome(root: Node) -> void:
	if root == null:
		return
	_fill_currency_icons(root.find_child("TopARBar", true, false))
	_ensure_button_states(root)
	_soften_combat_panels(root)


func _fill_currency_icons(bar: Node) -> void:
	if bar == null:
		return
	var keys: PackedStringArray = ["ouro", "cristais", "jade"]
	var rects: Array[TextureRect] = []
	_collect_texture_rects(bar, rects)
	for i in mini(rects.size(), keys.size()):
		var rect := rects[i]
		if rect.texture != null:
			continue
		var tex: Texture2D = Catalog.texture_for_material(keys[i])
		if tex != null:
			rect.texture = tex
			rect.custom_minimum_size = Vector2(maxf(rect.custom_minimum_size.x, 24.0), maxf(rect.custom_minimum_size.y, 24.0))


func _collect_texture_rects(node: Node, out: Array[TextureRect]) -> void:
	if node is TextureRect:
		out.append(node as TextureRect)
	for child in node.get_children():
		_collect_texture_rects(child, out)


func _ensure_button_states(node: Node) -> void:
	if node is Button:
		var btn := node as Button
		if not btn.has_theme_stylebox_override("disabled"):
			btn.add_theme_stylebox_override("disabled", ThemeKit.button_box("disabled"))
		if not btn.has_theme_stylebox_override("hover"):
			btn.add_theme_stylebox_override("hover", ThemeKit.button_box("hover"))
		if not btn.has_theme_stylebox_override("pressed"):
			btn.add_theme_stylebox_override("pressed", ThemeKit.button_box("pressed"))
		if not btn.has_theme_color_override("font_disabled_color"):
			btn.add_theme_color_override("font_disabled_color", Color(0.78, 0.74, 0.66, 0.72))
	for child in node.get_children():
		_ensure_button_states(child)


func _soften_combat_panels(root: Node) -> void:
	var daily := root.find_child("DailyMissionsPanel", true, false)
	if daily != null:
		var panel := daily.find_child("Panel", true, false) as Panel
		if panel != null:
			var sb := panel.get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.35:
				var soft := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
				soft.bg_color.a = 0.30
				panel.add_theme_stylebox_override("panel", soft)
	var card := root.find_child("VisualHUDCardBackdrop", true, false) as ColorRect
	if card != null and card.color.a > 0.35:
		card.color.a = 0.30


func _style_inner_panels(node: Node) -> void:
	if node is PanelContainer and str(node.name) != "HoverTooltip":
		ThemeKit.style_panel(node as Control)
	elif node is Panel and str(node.name) != "Panel":
		ThemeKit.style_panel(node as Control)
	for child in node.get_children():
		_style_inner_panels(child)


func _bind_equip_slot(slot: Node) -> void:
	var host := slot as Control
	if host == null:
		return
	host.custom_minimum_size = Vector2(maxf(host.custom_minimum_size.x, 108.0), maxf(host.custom_minimum_size.y, 124.0))
	var item: ItemData = slot.get("item_data") as ItemData
	var border := Color(0.55, 0.48, 0.32, 0.85)
	if item != null:
		border = item.rarity_color()
	var sb := ThemeKit.slot_box(border, false)
	if host is Button:
		var btn := host as Button
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
	for label_name in ["Plus", "State", "Caption"]:
		var lbl := slot.get_node_or_null(label_name) as Label
		if lbl != null:
			lbl.add_theme_font_size_override("font_size", Scale.FONT_MIN)
	var art := host.get_node_or_null("IconArt") as TextureRect
	if art != null:
		art.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)


func _ensure_equipment_detail_icon(panel: Node) -> void:
	var compare := panel.find_child("CompareBody", true, false) as Control
	if compare == null:
		return
	var host := compare.get_parent() as Control
	if host == null:
		return
	var art := host.get_node_or_null(DETAIL_ART) as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = DETAIL_ART
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		host.add_child(art)
	art.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	art.size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	var inv := panel.get_node_or_null("/root/InventorySys")
	var item: ItemData = null
	if inv != null and int(inv.selected_index) >= 0:
		item = inv.get_item(int(inv.selected_index))
	if item == null:
		item = _selected_or_first_item(panel)
	art.texture = _tex_for(item)
	art.visible = compare.get_parent() != null and (panel.find_child("ItemPicker", true, false) as CanvasItem) != null and (panel.find_child("ItemPicker", true, false) as CanvasItem).visible


func _relabel_forge_actions(forge: Node) -> void:
	var forge_btn := forge.get_node_or_null("Panel/ForgeBtn") as Button
	if forge_btn != null:
		var txt := forge_btn.text
		if txt.begins_with("Forjar"):
			var cleaned := txt.replace("Forjar (", "Forjar +").replace("Forjar ++","Forjar +").replace(" → +", "→+").replace(")", "")
			if cleaned == "Forjar" or cleaned == "Forjar +1 a +12":
				cleaned = "Forjar +1"
			forge_btn.text = cleaned
		ThemeKit.style_button(forge_btn, false)
	var fuse_btn := forge.get_node_or_null("Panel/FuseBtn") as Button
	if fuse_btn != null:
		fuse_btn.text = "Fundir Pedras"
		ThemeKit.style_button(fuse_btn, false)
	var insert_btn := forge.get_node_or_null("Panel/InsertGemBtn") as Button
	if insert_btn != null:
		insert_btn.text = "Engastar Gema"
		ThemeKit.style_button(insert_btn, false)
	var box := forge.get_node_or_null("Panel/SocketBox")
	if box != null:
		for child in box.get_children():
			if child is Button:
				var b := child as Button
				if b.name == "OpenSocketBtn" or b.text.begins_with("Abrir soquete") or b.text.begins_with("Abrir Soquete"):
					b.text = "Abrir Soquete"
				elif b.text == "Remover" or b.text.begins_with("Remover"):
					b.text = "Remover Gema"
				ThemeKit.style_button(b, false)
			elif child is HBoxContainer:
				for sub in child.get_children():
					if sub is Button:
						var rb := sub as Button
						if rb.text == "Remover" or rb.text.begins_with("Remover"):
							rb.text = "Remover Gema"
						ThemeKit.style_button(rb, false)
			elif child is Label:
				ThemeKit.style_label(child as Label, false)


func _style_labels(root: Node) -> void:
	_walk_labels(root)


func _walk_labels(node: Node) -> void:
	if node is Label:
		var lbl := node as Label
		var title := Scale.TITLE_NAMES.has(str(lbl.name)) or lbl.text in ["Mochila", "Forja", "Personagem"]
		ThemeKit.style_label(lbl, title)
	for child in node.get_children():
		_walk_labels(child)


func _style_buttons(root: Node, labels: Dictionary) -> void:
	_walk_buttons(root, labels)


func _walk_buttons(node: Node, labels: Dictionary) -> void:
	if node is Button and not _script_ends(node, "ItemSlotButton.gd") and not _script_ends(node, "equip_slot_view.gd"):
		var btn := node as Button
		if labels.has(str(btn.name)):
			btn.text = str(labels[str(btn.name)])
		var selected := false
		if str(btn.name).begins_with("Filter_"):
			var bag := btn.get_parent()
			while bag != null and not (bag.name == "Bag" or _script_ends(bag, "BagUI.gd")):
				bag = bag.get_parent()
			if bag != null:
				selected = str(btn.name) == "Filter_%s" % str(bag.get("_filter"))
		ThemeKit.style_button(btn, selected)
	for child in node.get_children():
		_walk_buttons(child, labels)


func _bind_slot(slot: Node) -> void:
	var host := slot as Control
	if host == null:
		return
	host.custom_minimum_size = Vector2(maxf(host.custom_minimum_size.x, 80.0), maxf(host.custom_minimum_size.y, 80.0))
	var item: ItemData = slot.get("item_data") as ItemData
	var selected := false
	var border := Color(0.55, 0.48, 0.32, 0.85)
	if item != null:
		border = item.rarity_color()
	var sb := ThemeKit.slot_box(border, selected)
	if host is Button:
		var btn := host as Button
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("disabled", sb)
		btn.add_theme_stylebox_override("focus", sb)
	var fill := slot.get_node_or_null("Fill") as ColorRect
	if fill != null:
		fill.color.a = 0.30
	var plus := slot.get_node_or_null("Plus") as Label
	if plus != null:
		plus.add_theme_font_size_override("font_size", Scale.FONT_MIN)
	var qty := slot.get_node_or_null("Qty") as Label
	if qty != null:
		qty.add_theme_font_size_override("font_size", Scale.FONT_MIN)
	var art := host.get_node_or_null("IconArt") as TextureRect
	if art != null:
		art.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
		if art.size.x < Scale.ICON_SLOT or art.size.y < Scale.ICON_SLOT:
			art.size = Vector2(maxf(art.size.x, float(Scale.ICON_SLOT)), maxf(art.size.y, float(Scale.ICON_SLOT)))


func _bind_tooltip(tip: Node) -> void:
	var panel := tip as PanelContainer
	if panel != null:
		ThemeKit.style_panel(panel)
	var body := tip.get_node_or_null("RichTextLabel") as RichTextLabel
	if body == null:
		for child in tip.get_children():
			if child is RichTextLabel:
				body = child as RichTextLabel
				break
	if body != null:
		body.add_theme_font_size_override("normal_font_size", Scale.FONT_MIN)
		body.add_theme_font_size_override("bold_font_size", Scale.FONT_MIN)
	_ensure_tip_icon(tip)


func _ensure_detail_icon(bag: Node, detail_path: String) -> void:
	var detail := bag.get_node_or_null(detail_path) as Control
	if detail == null:
		return
	var parent := detail.get_parent() as Control
	if parent == null:
		return
	var art := parent.get_node_or_null(DETAIL_ART) as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = DETAIL_ART
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
		art.size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
		parent.add_child(art)
	if not detail.has_meta("theme_detail_top"):
		detail.set_meta("theme_detail_top", detail.offset_top)
		detail.set_meta("theme_detail_left", detail.offset_left)
	var base_top := float(detail.get_meta("theme_detail_top"))
	var base_left := float(detail.get_meta("theme_detail_left"))
	art.position = Vector2(base_left, base_top)
	art.size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	art.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	var item := _selected_or_first_item(bag)
	var tex := _tex_for(item)
	art.texture = tex
	art.visible = tex != null
	detail.offset_left = base_left
	detail.offset_top = base_top + (Scale.ICON_DETAIL + 12.0 if tex != null else 0.0)


func _ensure_forge_detail_icon(forge: Node) -> void:
	var info := forge.get_node_or_null("Panel/Info") as Control
	if info == null:
		return
	var panel := info.get_parent() as Control
	if panel == null:
		return
	var art := panel.get_node_or_null(DETAIL_ART) as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = DETAIL_ART
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(art)
	if not info.has_meta("theme_detail_top"):
		info.set_meta("theme_detail_top", 48.0)
		info.set_meta("theme_detail_left", 296.0)
	var base_top := float(info.get_meta("theme_detail_top"))
	var base_left := float(info.get_meta("theme_detail_left"))
	art.position = Vector2(base_left, base_top)
	art.size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	art.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	var item := _forge_item(forge)
	var tex := _tex_for(item)
	art.texture = tex
	art.visible = tex != null
	info.offset_left = base_left
	info.offset_top = base_top + (Scale.ICON_DETAIL + 6.0 if tex != null else 0.0)


func _ensure_tip_icon(tip: Node) -> void:
	var host := tip.get_parent() as Control
	if host == null:
		return
	var art := host.get_node_or_null("IconTipArt") as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = "IconTipArt"
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		host.add_child(art)
	art.custom_minimum_size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	art.size = Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
	if not (tip as CanvasItem).visible:
		art.visible = false
		return
	var item := _selected_or_first_item(host)
	var tex := _tex_for(item)
	art.texture = tex
	art.visible = tex != null
	if tex != null:
		var tip_ctrl := tip as Control
		var pos := tip_ctrl.global_position + Vector2(tip_ctrl.size.x + 8.0, 8)
		var vp := tip_ctrl.get_viewport_rect().size
		if pos.x + Scale.ICON_DETAIL > vp.x - 4.0:
			pos = tip_ctrl.global_position + Vector2(8, tip_ctrl.size.y + 8.0)
		art.global_position = pos
		art.z_index = 140
		art.z_as_relative = false
		if art.get_parent() != null:
			art.get_parent().move_child(art, art.get_parent().get_child_count() - 1)


func _selected_or_first_item(host: Node) -> ItemData:
	var inv := host.get_node_or_null("/root/InventorySys")
	if inv == null:
		return null
	var idx := int(inv.selected_index)
	if idx >= 0:
		var selected: ItemData = inv.get_item(idx)
		if selected != null:
			return selected
	return inv.get_item(0) if inv.has_method("get_item") else null


func _forge_item(forge: Node) -> ItemData:
	var inv := forge.get_node_or_null("/root/InventorySys")
	if inv == null:
		return null
	var idx := int(forge.get("_item_index"))
	if idx >= 0:
		return inv.get_item(idx)
	return _selected_or_first_item(forge)


func _tex_for(item: ItemData) -> Texture2D:
	if item == null:
		return _placeholder_tex()
	var tex := Catalog.texture_for_item(item, "warrior")
	if tex == null:
		return _placeholder_tex()
	return tex


func _placeholder_tex() -> Texture2D:
	if _placeholder != null:
		return _placeholder
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.16, 0.14, 0.20, 0.95))
	for x in 64:
		img.set_pixel(x, 0, Color(0.95, 0.82, 0.42, 1))
		img.set_pixel(x, 63, Color(0.95, 0.82, 0.42, 1))
		img.set_pixel(0, x, Color(0.95, 0.82, 0.42, 1))
		img.set_pixel(63, x, Color(0.95, 0.82, 0.42, 1))
	_placeholder = ImageTexture.create_from_image(img)
	return _placeholder
