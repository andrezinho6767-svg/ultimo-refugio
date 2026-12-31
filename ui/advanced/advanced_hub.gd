extends Control
## Hub visual dos 7 sistemas avançados de item.
## Reusa ItemSlot/ItemTooltip da Mochila e a fachada AdvancedItemService.

const Style := preload("res://ui/advanced/advanced_style.gd")
const ServiceScript := preload("res://ui/advanced/advanced_item_service.gd")
const SLOT_SCENE := preload("res://scenes/ui/ItemSlot.tscn")
const TIP_SCENE := preload("res://scenes/ui/ItemTooltip.tscn")

const PANELS: Array[Dictionary] = [
	{"id": "pd", "label": "Pedra Encaixada", "glyph": "●"},
	{"id": "bencao", "label": "Bênção", "glyph": "✧"},
	{"id": "polimento", "label": "Polimento", "glyph": "◆"},
	{"id": "espiritual", "label": "Refino Espiritual", "glyph": "◈"},
	{"id": "compose", "label": "Compose +13", "glyph": "▲"},
	{"id": "evolucao", "label": "Evolução", "glyph": "♛"},
	{"id": "gemas", "label": "Fusão de Gemas", "glyph": "❖"},
]

var service = null
var panel_id: String = "pd"
var item_index: int = -1
var spirit_attr: String = "atk"
var gem_key: String = "dragao"

var _header: Label
var _title: Label
var _tabs: HBoxContainer
var _grid: GridContainer
var _current: RichTextLabel
var _predicted: RichTextLabel
var _costs: RichTextLabel
var _chance: Label
var _effect: RichTextLabel
var _msg: Label
var _action: Button
var _back: Button
var _attr_row: HBoxContainer
var _gem_row: HBoxContainer
var _tooltip: ItemTooltip
var _tab_buttons: Dictionary = {}
var _built: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	service = ServiceScript.new()
	service.bind(self)
	_build()
	var inv := get_node_or_null("/root/InventorySys")
	if inv != null:
		inv.ensure_ready()
		if int(inv.selected_index) >= 0:
			item_index = int(inv.selected_index)
		if inv.has_signal("inventory_changed") and not inv.inventory_changed.is_connected(refresh):
			inv.inventory_changed.connect(refresh)
	_ensure_selection()
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func open_panel(id: String) -> void:
	panel_id = id
	_msg.text = ""
	refresh()


func panel_ids() -> Array[String]:
	var out: Array[String] = []
	for p in PANELS:
		out.append(str(p["id"]))
	return out


func refresh() -> void:
	if not _built:
		return
	_header.text = service.header_text()
	_title.text = _panel_label(panel_id)
	_refresh_tabs()
	_refresh_grid()
	_refresh_detail()
	_attr_row.visible = panel_id == "espiritual"
	_gem_row.visible = panel_id == "gemas"


func _build() -> void:
	_built = true
	var bg := ColorRect.new()
	bg.name = "AdvancedBG"
	bg.color = Style.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := Panel.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 16
	panel.offset_top = 12
	panel.offset_right = -16
	panel.offset_bottom = -12
	panel.add_theme_stylebox_override("panel", Style.panel_box())
	add_child(panel)

	_title = Label.new()
	_title.name = "Title"
	_title.position = Vector2(16, 10)
	_title.size = Vector2(420, 34)
	Style.apply_label(_title, 26, Style.TITLE)
	panel.add_child(_title)

	_header = Label.new()
	_header.name = "MaterialsHeader"
	_header.position = Vector2(16, 44)
	_header.size = Vector2(1100, 22)
	Style.apply_label(_header, 13, Style.GOLD)
	panel.add_child(_header)

	_tabs = HBoxContainer.new()
	_tabs.name = "PanelTabs"
	_tabs.position = Vector2(16, 72)
	_tabs.size = Vector2(1210, 36)
	_tabs.add_theme_constant_override("separation", 6)
	panel.add_child(_tabs)
	for spec in PANELS:
		var b := Button.new()
		b.name = "Tab_" + str(spec["id"])
		b.text = "%s %s" % [str(spec["glyph"]), str(spec["label"])]
		b.custom_minimum_size = Vector2(150, 32)
		var pid := str(spec["id"])
		b.pressed.connect(func() -> void: open_panel(pid))
		_tabs.add_child(b)
		_tab_buttons[pid] = b

	var scroll := ScrollContainer.new()
	scroll.name = "ItemScroll"
	scroll.position = Vector2(16, 118)
	scroll.size = Vector2(430, 430)
	panel.add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "ItemGrid"
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	_current = _make_rich(panel, "CurrentBox", Vector2(460, 118), Vector2(380, 150))
	_predicted = _make_rich(panel, "PredictedBox", Vector2(852, 118), Vector2(380, 150))
	_costs = _make_rich(panel, "CostBox", Vector2(460, 278), Vector2(380, 150))
	_effect = _make_rich(panel, "EffectBox", Vector2(852, 278), Vector2(380, 150))

	_chance = Label.new()
	_chance.name = "ChanceLabel"
	_chance.position = Vector2(460, 436)
	_chance.size = Vector2(760, 22)
	Style.apply_label(_chance, 14, Style.GOLD)
	panel.add_child(_chance)

	_attr_row = HBoxContainer.new()
	_attr_row.name = "SpiritAttrs"
	_attr_row.position = Vector2(460, 462)
	_attr_row.size = Vector2(760, 32)
	_attr_row.add_theme_constant_override("separation", 6)
	panel.add_child(_attr_row)
	for attr in ["atk", "def", "vida", "vel"]:
		var ab := Button.new()
		ab.name = "Attr_" + attr
		ab.text = attr.to_upper()
		ab.custom_minimum_size = Vector2(80, 28)
		var captured: String = str(attr)
		ab.pressed.connect(func() -> void:
			spirit_attr = captured
			refresh()
		)
		_attr_row.add_child(ab)

	_gem_row = HBoxContainer.new()
	_gem_row.name = "GemChoices"
	_gem_row.position = Vector2(460, 462)
	_gem_row.size = Vector2(760, 32)
	_gem_row.add_theme_constant_override("separation", 6)
	panel.add_child(_gem_row)

	_action = Button.new()
	_action.name = "ActionBtn"
	_action.text = "Confirmar"
	_action.position = Vector2(460, 504)
	_action.custom_minimum_size = Vector2(240, 40)
	_action.pressed.connect(_do_action)
	panel.add_child(_action)
	Style.apply_button(_action, true)

	_msg = Label.new()
	_msg.name = "Feedback"
	_msg.position = Vector2(716, 508)
	_msg.size = Vector2(510, 40)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Style.apply_label(_msg, 13, Style.TEXT)
	panel.add_child(_msg)

	_back = Button.new()
	_back.name = "Back"
	_back.text = "Voltar"
	_back.position = Vector2(16, 560)
	_back.custom_minimum_size = Vector2(120, 36)
	_back.pressed.connect(_go_back)
	panel.add_child(_back)
	Style.apply_button(_back)

	_tooltip = TIP_SCENE.instantiate() as ItemTooltip
	_tooltip.name = "HoverTooltip"
	add_child(_tooltip)


func _make_rich(parent: Control, node_name: String, pos: Vector2, size: Vector2) -> RichTextLabel:
	var box := PanelContainer.new()
	box.name = node_name
	box.position = pos
	box.size = size
	box.add_theme_stylebox_override("panel", Style.inner_box())
	parent.add_child(box)
	var rich := RichTextLabel.new()
	rich.name = "Text"
	rich.bbcode_enabled = true
	rich.fit_content = false
	rich.scroll_active = true
	rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rich.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(rich)
	return rich


func _refresh_tabs() -> void:
	for id in _tab_buttons.keys():
		Style.apply_button(_tab_buttons[id], str(id) == panel_id)


func _refresh_grid() -> void:
	for c in _grid.get_children():
		c.queue_free()
	if panel_id == "gemas":
		_refresh_gem_grid()
		return
	var inv: Array = service.inventory()
	var shown := 0
	for i in inv.size():
		if not (inv[i] is Dictionary):
			continue
		var data := ItemData.from_dict(inv[i], i)
		if not data.is_equipment():
			continue
		var slot := SLOT_SCENE.instantiate() as ItemSlotButton
		slot.custom_minimum_size = Vector2(72, 72)
		slot.setup_item(data, i, "inv", i == item_index)
		var idx := i
		slot.pressed.connect(func() -> void:
			item_index = idx
			service.select_item(idx)
			_msg.text = ""
			refresh()
		)
		slot.hovered.connect(_on_slot_hover)
		slot.unhovered.connect(_on_slot_unhover)
		_grid.add_child(slot)
		shown += 1
	if shown == 0:
		var empty := Label.new()
		empty.text = "Nenhum equipamento na mochila."
		Style.apply_label(empty, 14, Style.MUTED)
		_grid.add_child(empty)


func _refresh_gem_grid() -> void:
	for key in service.owned_gem_keys():
		var qty: int = service.gem_count(key)
		var raw := {
			"nome": service.gem_name(key),
			"categoria": "gema",
			"tipo": "gema",
			"gem_id": key,
			"quantidade": maxi(qty, 1),
			"raridade": "raro",
			"virtual_entry": true,
		}
		var data := ItemData.from_dict(raw, -1)
		data.quantidade = qty
		var slot := SLOT_SCENE.instantiate() as ItemSlotButton
		slot.custom_minimum_size = Vector2(72, 72)
		slot.setup_item(data, -1, "gem", key == gem_key)
		slot.disabled = false
		var captured := str(key)
		slot.pressed.connect(func() -> void:
			gem_key = captured
			_msg.text = ""
			refresh()
		)
		slot.hovered.connect(_on_slot_hover)
		slot.unhovered.connect(_on_slot_unhover)
		_grid.add_child(slot)
	_rebuild_gem_buttons()


func _rebuild_gem_buttons() -> void:
	for c in _gem_row.get_children():
		c.queue_free()
	for key in service.owned_gem_keys():
		var b := Button.new()
		b.text = "%s (%d)" % [service.gem_name(key), service.gem_count(key)]
		b.custom_minimum_size = Vector2(0, 28)
		var captured := str(key)
		b.pressed.connect(func() -> void:
			gem_key = captured
			refresh()
		)
		Style.apply_button(b, captured == gem_key)
		_gem_row.add_child(b)


func _refresh_detail() -> void:
	var item: Dictionary = service.item_at(item_index)
	var preview: Dictionary = _preview_for(item)
	var data: ItemData = null
	if not item.is_empty():
		data = ItemData.from_dict(item, item_index)
	var left: PackedStringArray = []
	left.append("[color=#f2d98a][b]Estado atual[/b][/color]")
	if panel_id == "gemas":
		left.append(str(preview.get("atual", "")))
	elif data != null:
		left.append("[color=#%s]%s[/color]" % [data.rarity_color().to_html(false), data.display_name()])
		left.append("Raridade: %s" % _raw_rarity(item, data))
		left.append("Stats: %s" % data.format_stats())
		left.append(str(preview.get("atual", "")))
	else:
		left.append("Selecione um equipamento.")
	_current.text = "\n".join(left)

	var right: PackedStringArray = []
	right.append("[color=#f2d98a][b]Resultado previsto[/b][/color]")
	right.append(str(preview.get("previsto", "")))
	right.append("")
	right.append("Fonte: %s" % str(preview.get("fonte", "")))
	_predicted.text = "\n".join(right)

	var cost_lines: PackedStringArray = []
	cost_lines.append("[color=#f2d98a][b]Custos e materiais[/b][/color]")
	var costs: Array = preview.get("custos", [])
	if costs.is_empty():
		cost_lines.append("Sem custo tabelado.")
	for c in costs:
		if not (c is Dictionary):
			continue
		var precisa := int(c.get("precisa", 0))
		var possui := int(c.get("possui", 0))
		var nome := str(c.get("nome", ""))
		if precisa <= 0:
			cost_lines.append("%s: possui %d  ·  quantidade ainda não está tabelada" % [nome, possui])
		else:
			var col := "#8cf29a" if bool(c.get("ok", false)) else "#ff8c73"
			cost_lines.append("[color=%s]%s: possui %d, precisa %d[/color]" % [col, nome, possui, precisa])
	_costs.text = "\n".join(cost_lines)

	_effect.text = "[color=#f2d98a][b]Regra[/b][/color]\n%s\n\n%s" % [str(preview.get("efeito", "")), str(preview.get("motivo", ""))]
	if bool(preview.get("tem_chance", false)):
		_chance.text = "Chance de sucesso: %d%%" % int(round(float(preview.get("chance", 0.0)) * 100.0))
	else:
		_chance.text = "Chance: não se aplica a esta ação."
	var todo := str(preview.get("todo", ""))
	if todo != "" and _msg.text == "":
		_msg.text = todo
		_msg.add_theme_color_override("font_color", Style.GOLD)
	_action.disabled = not bool(preview.get("pode", false)) and bool(preview.get("executa", false))
	if not bool(preview.get("executa", false)):
		_action.disabled = false
		_action.text = "Ver preview"
	else:
		_action.text = _action_caption()
	Style.apply_button(_action, true)
	for child in _attr_row.get_children():
		if child is Button:
			Style.apply_button(child, (child as Button).text.to_lower() == spirit_attr)


func _preview_for(item: Dictionary) -> Dictionary:
	match panel_id:
		"pd":
			return service.preview_pd(item)
		"bencao":
			return service.preview_bless(item)
		"polimento":
			return service.preview_polish(item)
		"espiritual":
			return service.preview_spirit(item, spirit_attr)
		"compose":
			return service.preview_compose(item)
		"evolucao":
			return service.preview_evolve(item)
		"gemas":
			return service.preview_gem_fuse(gem_key)
		_:
			return {}


func _action_caption() -> String:
	match panel_id:
		"pd":
			return "Encaixar Pedra"
		"bencao":
			return "Abençoar"
		"polimento":
			return "Polir"
		"espiritual":
			return "Refinar %s" % spirit_attr.to_upper()
		"compose":
			return "Compose"
		"evolucao":
			return "Evoluir raridade"
		"gemas":
			return "Fundir gemas"
		_:
			return "Confirmar"


func _do_action() -> void:
	var result: Dictionary = {}
	match panel_id:
		"pd":
			result = service.act_pd(item_index)
		"bencao":
			result = service.act_bless(item_index)
		"polimento":
			result = service.act_polish(item_index)
		"espiritual":
			result = service.act_spirit(item_index, spirit_attr)
		"compose":
			result = service.act_compose(item_index)
		"evolucao":
			result = service.act_evolve(item_index)
		"gemas":
			result = service.act_gem_fuse(gem_key)
	var ok := bool(result.get("success", false))
	_msg.text = str(result.get("msg", ""))
	_msg.add_theme_color_override("font_color", Style.OK if ok else Style.BAD)
	if has_node("/root/Audio") and bool(result.get("executed", false)):
		get_node("/root/Audio").play_sfx("ui_forge_ok" if ok else "ui_forge_fail")
	refresh()
	if _msg.text == "":
		_msg.text = str(result.get("msg", ""))


func _ensure_selection() -> void:
	var inv: Array = service.inventory()
	if item_index >= 0 and item_index < inv.size() and inv[item_index] is Dictionary and service.is_equipment(inv[item_index]):
		return
	item_index = -1
	for i in inv.size():
		if inv[i] is Dictionary and service.is_equipment(inv[i]):
			item_index = i
			service.select_item(i)
			return


func _raw_rarity(item: Dictionary, data: ItemData) -> String:
	var raw := str(item.get("raridade", "")).strip_edges()
	if raw != "" and not raw.is_valid_int():
		return raw.capitalize()
	return data.rarity_label()


func _panel_label(id: String) -> String:
	for p in PANELS:
		if str(p["id"]) == id:
			return str(p["label"])
	return id


func _on_slot_hover(slot: ItemSlotButton) -> void:
	if _tooltip != null and slot.item_data != null:
		_tooltip.show_item(slot.item_data, slot.global_position)


func _on_slot_unhover(_slot: ItemSlotButton) -> void:
	if _tooltip != null:
		_tooltip.hide_tip()


func _go_back() -> void:
	var target := "res://scenes/lobby/Lobby.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("daily_back_target"):
		var back := str(flow.daily_back_target())
		if back.ends_with("Lobby.tscn"):
			target = back
	if flow != null and flow.has_method("go_to_scene"):
		flow.go_to_scene(target, false)
	else:
		get_tree().change_scene_to_file(target)
