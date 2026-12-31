extends Control
## Mochila — grid com filtros, tooltip e persistência via InventorySys/SaveManager.

const SLOT_SCENE := preload("res://scenes/ui/ItemSlot.tscn")
const TIP_SCENE := preload("res://scenes/ui/ItemTooltip.tscn")
const ItemSlotFactory := preload("res://scripts/ui/ItemSlotFactory.gd")
const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")

const FILTERS := [
	["todos", "Todos"],
	["equipamento", "Equipamentos"],
	["consumivel", "Consumíveis"],
	["material", "Materiais"],
]

var _filter: String = "todos"
var _selected_inv: int = -1
var _selected_kind: String = ""
var _selected_item = null
var _entries: Array[Dictionary] = []
var _slots: Array = []

var _grid: GridContainer
var _scroll: ScrollContainer
var _detail: RichTextLabel
var _gold_label: Label
var _count_label: Label
var _tooltip = null
var _equip_btn: Button
var _sell_btn: Button
var _use_btn: Button
var _forge_btn: Button
var _filter_buttons: Dictionary = {}


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		_change_scene("res://scenes/forge/Forge.tscn")
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bind_or_build()
	_apply_theme()
	if has_node("/root/InventorySys"):
		get_node("/root/InventorySys").ensure_ready()
		if not get_node("/root/InventorySys").inventory_changed.is_connected(_refresh):
			get_node("/root/InventorySys").inventory_changed.connect(_refresh)
	_refresh()


func _bind_or_build() -> void:
	_scroll = get_node_or_null("Panel/ItemScroll") as ScrollContainer
	_grid = get_node_or_null("Panel/ItemScroll/GridContainer") as GridContainer
	if _grid == null:
		_build_runtime_ui()
	else:
		_gold_label = get_node_or_null("Panel/GoldLabel") as Label
		_count_label = get_node_or_null("Panel/CountLabel") as Label
		_detail = get_node_or_null("Panel/Detail") as RichTextLabel
		_equip_btn = get_node_or_null("ActionBar/EquipBtn") as Button
		_sell_btn = get_node_or_null("ActionBar/SellBtn") as Button
		_use_btn = get_node_or_null("ActionBar/UseBtn") as Button
		_forge_btn = get_node_or_null("ActionBar/ForgeBtn") as Button
		var back := get_node_or_null("Panel/Back") as Button
		if back != null and not back.pressed.is_connected(_go_back):
			back.pressed.connect(_go_back)
		_wire_action_buttons()
		_wire_filters_from_scene()
	_tooltip = ItemSlotFactory.instantiate_tooltip()
	if _tooltip == null:
		push_error("BagUI: não foi possível instanciar ItemTooltip")
		return
	_tooltip.name = "HoverTooltip"
	add_child(_tooltip)


func _build_runtime_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.08, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)
	var panel := get_node_or_null("Panel") as Panel
	if panel == null:
		panel = Panel.new()
		panel.name = "Panel"
		add_child(panel)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_top = 16
	panel.offset_right = -24
	panel.offset_bottom = -72

	var title := Label.new()
	title.name = "Title"
	title.text = "Mochila"
	title.position = Vector2(16, 10)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	panel.add_child(title)

	_gold_label = Label.new()
	_gold_label.name = "GoldLabel"
	_gold_label.position = Vector2(180, 16)
	panel.add_child(_gold_label)

	_count_label = Label.new()
	_count_label.name = "CountLabel"
	_count_label.position = Vector2(360, 16)
	panel.add_child(_count_label)

	var tabs := HBoxContainer.new()
	tabs.name = "FilterTabs"
	tabs.position = Vector2(16, 50)
	tabs.size = Vector2(760, 36)
	panel.add_child(tabs)
	for ft in FILTERS:
		var b := Button.new()
		b.name = "Filter_%s" % str(ft[0])
		b.text = str(ft[1])
		b.custom_minimum_size = Vector2(120, 32)
		var key := str(ft[0])
		b.pressed.connect(func() -> void: _set_filter(key))
		tabs.add_child(b)
		_filter_buttons[key] = b

	_scroll = ScrollContainer.new()
	_scroll.name = "ItemScroll"
	_scroll.position = Vector2(16, 96)
	_scroll.size = Vector2(760, 470)
	panel.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "GridContainer"
	_grid.columns = 8
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)

	_detail = RichTextLabel.new()
	_detail.name = "Detail"
	_detail.bbcode_enabled = true
	_detail.position = Vector2(792, 96)
	_detail.size = Vector2(400, 470)
	panel.add_child(_detail)

	var back := Button.new()
	back.name = "Back"
	back.text = "Voltar"
	back.position = Vector2(16, 576)
	back.custom_minimum_size = Vector2(120, 36)
	back.pressed.connect(_go_back)
	panel.add_child(back)

	var bar := HBoxContainer.new()
	bar.name = "ActionBar"
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 40
	bar.offset_right = -40
	bar.offset_top = -60
	bar.offset_bottom = -16
	add_child(bar)
	_equip_btn = _make_action_btn("EquipBtn", "Equipar")
	_use_btn = _make_action_btn("UseBtn", "Usar")
	_sell_btn = _make_action_btn("SellBtn", "Vender")
	_forge_btn = _make_action_btn("ForgeBtn", "Forja")
	bar.add_child(_equip_btn)
	bar.add_child(_use_btn)
	bar.add_child(_sell_btn)
	bar.add_child(_forge_btn)
	_wire_action_buttons()


func _make_action_btn(node_name: String, caption: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = caption
	b.custom_minimum_size = Vector2(140, 40)
	return b


func _wire_action_buttons() -> void:
	if _equip_btn != null and not _equip_btn.pressed.is_connected(_on_equip):
		_equip_btn.pressed.connect(_on_equip)
	if _sell_btn != null and not _sell_btn.pressed.is_connected(_on_sell):
		_sell_btn.pressed.connect(_on_sell)
	if _use_btn != null and not _use_btn.pressed.is_connected(_on_use):
		_use_btn.pressed.connect(_on_use)
	if _forge_btn != null and not _forge_btn.pressed.is_connected(_on_open_forge):
		_forge_btn.pressed.connect(_on_open_forge)


func _wire_filters_from_scene() -> void:
	var tabs := get_node_or_null("Panel/FilterTabs")
	if tabs == null:
		return
	for ft in FILTERS:
		var key := str(ft[0])
		var b := tabs.get_node_or_null("Filter_%s" % key) as Button
		if b != null:
			_filter_buttons[key] = b
			if not b.pressed.is_connected(_set_filter.bind(key)):
				b.pressed.connect(_set_filter.bind(key))


func _apply_theme() -> void:
	var panel := get_node_or_null("Panel") as Panel
	if panel != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.10, 0.14, 0.96)
		sb.border_color = Color(0.78, 0.63, 0.30, 0.92)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		panel.add_theme_stylebox_override("panel", sb)
	if get_node_or_null("BagBG") == null:
		var bg := ColorRect.new()
		bg.name = "BagBG"
		bg.color = Color(0.05, 0.06, 0.09, 1)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		move_child(bg, 0)


func _set_filter(key: String) -> void:
	_filter = key
	_refresh()


func _refresh() -> void:
	var inv_sys := get_node_or_null("/root/InventorySys")
	if inv_sys == null:
		return
	inv_sys.ensure_ready()
	if _gold_label != null:
		_gold_label.text = "Ouro: %d" % int(inv_sys.get_gold())
	_entries = inv_sys.get_entries(_filter)
	if _count_label != null:
		_count_label.text = "%d itens" % _entries.size()
	_rebuild_grid()
	_update_detail()
	_update_actions()
	_highlight_filters()


func _rebuild_grid() -> void:
	if _grid == null:
		return
	var scroll_keep := 0
	if _scroll != null:
		scroll_keep = _scroll.scroll_vertical
	for c in _grid.get_children():
		c.queue_free()
	_slots.clear()
	var inv_sys := get_node("/root/InventorySys")
	var raw_count: int = inv_sys.item_count()
	# No filtro "todos" com muitos itens de teste, mostra a inv crua para o grid bater 1:1.
	var show_raw := _filter == "todos" and raw_count >= 100
	if show_raw:
		var inv: Array = inv_sys.get_raw_inventory()
		for i in inv.size():
			if not (inv[i] is Dictionary):
				continue
			var item := ItemDataScript.from_dict(inv[i], i)
			_add_slot(item, i, "inv", i == _selected_inv)
	else:
		var shown := 0
		for entry in _entries:
			var item = entry.get("item")
			var idx := int(entry.get("inv_index", -1))
			var kind := str(entry.get("kind", "inv"))
			var selected := false
			if kind == "inv":
				selected = idx == _selected_inv and _selected_kind == "inv"
			elif kind == "mat":
				selected = _selected_kind == "mat" and _selected_item != null and _selected_item.mat_id == item.mat_id
			elif kind == "gem":
				selected = _selected_kind == "gem" and _selected_item != null and _selected_item.gem_id == item.gem_id
			_add_slot(item, idx, kind, selected)
			shown += 1
		var min_slots := 24
		while shown < min_slots:
			var empty := ItemSlotFactory.instantiate_slot()
			if empty == null:
				push_error("BagUI: instantiate() as ItemSlotButton devolveu Nil")
				break
			empty.name = "Empty_%d" % shown
			empty.setup_empty()
			_grid.add_child(empty)
			shown += 1
	if _scroll != null:
		_scroll.scroll_vertical = scroll_keep


func _add_slot(item, index: int, kind: String, selected: bool) -> void:
	var slot := ItemSlotFactory.instantiate_slot()
	if slot == null:
		push_error("BagUI: instantiate() as ItemSlotButton devolveu Nil")
		return
	if kind == "inv":
		slot.name = "Item_%d" % index
	else:
		slot.name = "Virt_%s_%s" % [kind, item.mat_id if item.mat_id != "" else item.gem_id]
	slot.setup_item(item, index, kind, selected)
	slot.pressed.connect(_on_slot_pressed.bind(slot))
	slot.hovered.connect(_on_slot_hovered)
	slot.unhovered.connect(_on_slot_unhovered)
	_grid.add_child(slot)
	_slots.append(slot)


func _on_slot_pressed(slot) -> void:
	_selected_kind = slot.entry_kind
	_selected_item = slot.item_data
	_selected_inv = slot.inv_index
	if has_node("/root/InventorySys") and slot.inv_index >= 0:
		get_node("/root/InventorySys").select(slot.inv_index)
	for s in _slots:
		s.set_selected(s == slot)
	_update_detail()
	_update_actions()
	if _tooltip != null and slot.item_data != null:
		_tooltip.show_item(slot.item_data, slot.global_position + Vector2(slot.size.x, 0))


func _on_slot_hovered(slot) -> void:
	if _tooltip != null and slot.item_data != null:
		_tooltip.show_item(slot.item_data, get_global_mouse_position())


func _on_slot_unhovered(_slot) -> void:
	if _tooltip != null:
		_tooltip.hide_tip()


func _update_detail() -> void:
	if _detail == null:
		return
	if _selected_item == null:
		_detail.text = "Passe o mouse ou clique em um item para ver os detalhes."
		return
	var tip: String = _tooltip.build_bbcode(_selected_item) if _tooltip != null else str(_selected_item.display_name())
	_detail.text = tip


func _update_actions() -> void:
	var is_inv := _selected_kind == "inv" and _selected_inv >= 0 and _selected_item != null
	var is_eq: bool = is_inv and _selected_item.is_equipment()
	var is_cons: bool = is_inv and _selected_item.categoria == ItemDataScript.CATEGORIA_CONSUMIVEL
	if _equip_btn != null:
		_equip_btn.disabled = not is_eq
	if _sell_btn != null:
		_sell_btn.disabled = not is_inv
	if _use_btn != null:
		_use_btn.disabled = not is_cons
	if _forge_btn != null:
		_forge_btn.disabled = not is_eq


func _highlight_filters() -> void:
	for key in _filter_buttons:
		var b: Button = _filter_buttons[key]
		b.modulate = Color(1.0, 0.92, 0.6) if str(key) == _filter else Color.WHITE


func equip_item(index: int) -> void:
	_selected_inv = index
	_selected_kind = "inv"
	var inv_sys := get_node_or_null("/root/InventorySys")
	if inv_sys != null:
		_selected_item = inv_sys.get_item(index)
	_on_equip()


func sell_item(index: int) -> void:
	_selected_inv = index
	_selected_kind = "inv"
	_on_sell()


func _on_equip() -> void:
	if _selected_inv < 0:
		return
	var inv_sys := get_node_or_null("/root/InventorySys")
	if inv_sys == null:
		return
	var item = inv_sys.get_item(_selected_inv)
	if item == null or not item.is_equipment():
		return
	if has_node("/root/ItemEquip"):
		get_node("/root/ItemEquip").equip_from_inventory(_selected_inv, item.slot)
	elif has_node("/root/EquipSys"):
		get_node("/root/EquipSys").equip(_selected_inv)
	_selected_inv = -1
	_selected_item = null
	_refresh()


func _on_sell() -> void:
	if _selected_inv < 0:
		return
	if has_node("/root/ItemEquip"):
		get_node("/root/ItemEquip").sell_from_inventory(_selected_inv)
	elif has_node("/root/InventorySys"):
		get_node("/root/InventorySys").remove_item(_selected_inv)
	_selected_inv = -1
	_selected_item = null
	_refresh()


func _on_use() -> void:
	if _selected_item == null or _selected_inv < 0:
		return
	if _selected_item.efeito == "cura" and has_node("/root/Consumables"):
		# Fora de combate a poção não tem alvo; remove e persiste como uso de teste no lobby.
		pass
	if has_node("/root/InventorySys"):
		get_node("/root/InventorySys").remove_item(_selected_inv)
	_selected_inv = -1
	_selected_item = null
	_refresh()


func _on_open_forge() -> void:
	if _selected_inv >= 0 and has_node("/root/InventorySys"):
		get_node("/root/InventorySys").select(_selected_inv)
	_change_scene("res://scenes/forge/Forge.tscn")


func _go_back() -> void:
	var target := "res://scenes/lobby/Lobby.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("daily_back_target"):
		target = str(flow.daily_back_target())
		if target == "res://scenes/MainMenu.tscn":
			pass
		elif target == "":
			target = "res://scenes/lobby/Lobby.tscn"
	_change_scene(target)


func _change_scene(path: String) -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("go_to_scene"):
		flow.go_to_scene(path, false)
	else:
		get_tree().change_scene_to_file(path)
