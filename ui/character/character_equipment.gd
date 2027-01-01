extends Control
## Painel AR de Personagem e Equipamentos. Lê InventorySys/EquipSys/ItemEquip;
## não altera scripts de sistema. Overlay no Lobby ou cena própria.

const Style := preload("res://ui/character/character_style.gd")
const Data := preload("res://ui/character/character_data.gd")
const PortraitScript := preload("res://ui/character/class_portrait.gd")
const SlotScript := preload("res://ui/character/equip_slot_view.gd")
const TIP_SCENE := preload("res://scenes/ui/ItemTooltip.tscn")
const SLOT_SCENE := preload("res://scenes/ui/ItemSlot.tscn")
const SlotFactory := preload("res://ui/item_slot_factory.gd")
const Motion := preload("res://ui/theme/panel_motion.gd")

const LEFT_SLOTS := ["capacete", "armadura", "cinto", "luvas", "botas"]
const RIGHT_SLOTS := ["arma", "secundaria", "colar", "anel", "pulseira"]
const BOTTOM_SLOTS := ["asas", "montaria", "reliquia", "mascote", "acessorio"]

var _overlay_host: Node = null
var _standalone: bool = true
var _selected_slot: String = ""
var _selected_inv: int = -1
var _selected_item: ItemData = null
var _stats_open: bool = false
var _class_preview: String = ""

var _name_lbl: Label
var _class_lbl: Label
var _level_lbl: Label
var _xp_bar: ProgressBar
var _power_lbl: Label
var _portrait: Control
var _class_desc: RichTextLabel
var _class_row: HBoxContainer
var _slot_views: Dictionary = {}
var _stats_body: RichTextLabel
var _stats_detail: RichTextLabel
var _sets_body: RichTextLabel
var _rarity_row: HBoxContainer
var _bag_list: VBoxContainer
var _compare: RichTextLabel
var _status: Label
var _equip_btn: Button
var _unequip_btn: Button
var _stats_btn: Button
var _tooltip: ItemTooltip
var _picker: PanelContainer
var _detail_panel: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_refresh()
	if has_node("/root/InventorySys"):
		var inv := get_node("/root/InventorySys")
		if inv.has_signal("inventory_changed") and not inv.inventory_changed.is_connected(_refresh):
			inv.inventory_changed.connect(_refresh)


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func slot_ids() -> Array:
	return Data.slot_ids()


func class_ids() -> Array:
	return Data.class_ids()


func selected_slot() -> String:
	return _selected_slot


func comparison_visible() -> bool:
	return _picker != null and _picker.visible


func stats_detail_visible() -> bool:
	return _stats_open


func select_slot(slot_id: String) -> void:
	_on_slot_chosen(slot_id)


func select_bag_index(index: int) -> void:
	_select_candidate(index)


func expand_stats(on: bool) -> void:
	_stats_open = on
	_apply_stats_detail()


func try_equip_selected() -> bool:
	return _do_equip()


func try_unequip_selected() -> bool:
	return _do_unequip()


func preview_class(class_key: String) -> void:
	_class_preview = class_key
	_refresh()


func apply_class(class_key: String) -> bool:
	if not Data.class_ids().has(class_key):
		_status.text = "Classe desconhecida."
		return false
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		_status.text = "TODO: SaveManager indisponível para gravar a classe."
		return false
	save.save_data["classe"] = class_key
	if save.has_method("store"):
		save.store()
	_class_preview = class_key
	_status.text = "Classe alterada para %s." % Data.class_name_pt(class_key)
	_refresh()
	return true


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.04, 0.08, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "Shell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 18
	shell.offset_top = 64
	shell.offset_right = -18
	shell.offset_bottom = -12
	shell.add_theme_stylebox_override("panel", Style.panel_box(0.82))
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	root.add_child(_build_header())
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 10)
	root.add_child(mid)
	mid.add_child(_build_left())
	mid.add_child(_build_center())
	mid.add_child(_build_right())
	root.add_child(_build_footer())

	_tooltip = TIP_SCENE.instantiate() as ItemTooltip
	_tooltip.name = "HoverTooltip"
	add_child(_tooltip)


func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.name = "Header"
	head.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "Personagem"
	Style.style_label(title, 22, Style.GOLD)
	head.add_child(title)

	_name_lbl = Label.new()
	_name_lbl.name = "HeroName"
	Style.style_label(_name_lbl, 15)
	head.add_child(_name_lbl)

	_class_lbl = Label.new()
	_class_lbl.name = "HeroClass"
	Style.style_label(_class_lbl, 15, Style.CYAN)
	head.add_child(_class_lbl)

	var xp_col := VBoxContainer.new()
	xp_col.add_theme_constant_override("separation", 2)
	_level_lbl = Label.new()
	_level_lbl.name = "HeroLevel"
	Style.style_label(_level_lbl, 13)
	xp_col.add_child(_level_lbl)
	_xp_bar = ProgressBar.new()
	_xp_bar.name = "XpBar"
	_xp_bar.custom_minimum_size = Vector2(150, 12)
	_xp_bar.show_percentage = false
	_xp_bar.max_value = 100
	xp_col.add_child(_xp_bar)
	head.add_child(xp_col)

	_power_lbl = Label.new()
	_power_lbl.name = "HeroPower"
	_power_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.style_label(_power_lbl, 15, Style.GOLD)
	head.add_child(_power_lbl)

	var back := Button.new()
	back.name = "BackBtn"
	back.text = "Voltar"
	back.custom_minimum_size = Vector2(96, 32)
	Style.style_button(back)
	back.pressed.connect(_go_back)
	head.add_child(back)
	return head


func _build_left() -> Control:
	var panel := PanelContainer.new()
	panel.name = "ClassPanel"
	panel.custom_minimum_size = Vector2(250, 0)
	panel.add_theme_stylebox_override("panel", Style.inner_box(0.74))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var cap := Label.new()
	cap.text = "Classes"
	Style.style_label(cap, 15, Style.GOLD)
	box.add_child(cap)
	_class_row = HBoxContainer.new()
	_class_row.name = "ClassRow"
	_class_row.add_theme_constant_override("separation", 4)
	box.add_child(_class_row)
	_class_desc = RichTextLabel.new()
	_class_desc.name = "ClassDesc"
	_class_desc.bbcode_enabled = true
	_class_desc.fit_content = false
	_class_desc.scroll_active = true
	_class_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_class_desc.custom_minimum_size = Vector2(0, 280)
	_class_desc.add_theme_font_size_override("normal_font_size", 12)
	box.add_child(_class_desc)
	return panel


func _build_center() -> Control:
	var wrap := VBoxContainer.new()
	wrap.name = "CenterCol"
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_theme_constant_override("separation", 6)

	var stage := HBoxContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_constant_override("separation", 8)
	wrap.add_child(stage)

	stage.add_child(_slot_column("LeftSlots", LEFT_SLOTS))

	var portrait_host := PanelContainer.new()
	portrait_host.name = "PortraitHost"
	portrait_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_host.add_theme_stylebox_override("panel", Style.inner_box(0.55))
	_portrait = PortraitScript.new()
	_portrait.name = "ClassPortrait"
	portrait_host.add_child(_portrait)
	stage.add_child(portrait_host)

	stage.add_child(_slot_column("RightSlots", RIGHT_SLOTS))

	var bottom := HBoxContainer.new()
	bottom.name = "BottomSlots"
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 8)
	wrap.add_child(bottom)
	for sid in _ordered_slots(BOTTOM_SLOTS):
		bottom.add_child(_make_slot(sid))

	# Qualquer slot de data/slots.json que não esteja no layout entra numa faixa extra.
	var known: Array = LEFT_SLOTS + RIGHT_SLOTS + BOTTOM_SLOTS
	var extra: Array[String] = []
	for sid in Data.slot_ids():
		if not known.has(sid):
			extra.append(sid)
	if not extra.is_empty():
		var extra_row := HBoxContainer.new()
		extra_row.name = "ExtraSlots"
		extra_row.alignment = BoxContainer.ALIGNMENT_CENTER
		wrap.add_child(extra_row)
		for sid in extra:
			extra_row.add_child(_make_slot(sid))
	return wrap


func _slot_column(node_name: String, ids: Array) -> Control:
	var col := VBoxContainer.new()
	col.name = node_name
	col.add_theme_constant_override("separation", 6)
	for sid in _ordered_slots(ids):
		col.add_child(_make_slot(sid))
	return col


func _ordered_slots(preferred: Array) -> Array[String]:
	var have := Data.slot_ids()
	var out: Array[String] = []
	for sid in preferred:
		if have.has(str(sid)):
			out.append(str(sid))
	return out


func _make_slot(slot_id: String) -> Control:
	var slot: Button = SlotScript.new()
	slot.call("setup", slot_id, Data.slot_label(slot_id))
	slot.connect("slot_chosen", _on_slot_chosen)
	slot.mouse_entered.connect(_on_slot_hover.bind(slot_id))
	slot.mouse_exited.connect(_on_slot_unhover)
	_slot_views[slot_id] = slot
	return slot


func _build_right() -> Control:
	var panel := PanelContainer.new()
	panel.name = "StatsPanel"
	panel.custom_minimum_size = Vector2(280, 0)
	panel.add_theme_stylebox_override("panel", Style.inner_box(0.74))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	var cap := Label.new()
	cap.text = "Atributos"
	Style.style_label(cap, 15, Style.GOLD)
	box.add_child(cap)

	_stats_body = RichTextLabel.new()
	_stats_body.name = "StatsBody"
	_stats_body.bbcode_enabled = true
	_stats_body.fit_content = true
	_stats_body.scroll_active = false
	_stats_body.custom_minimum_size = Vector2(240, 110)
	_stats_body.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_stats_body)

	_stats_btn = Button.new()
	_stats_btn.name = "StatsDetailBtn"
	_stats_btn.text = "Detalhar atributos"
	Style.style_button(_stats_btn)
	_stats_btn.pressed.connect(func() -> void: expand_stats(not _stats_open))
	box.add_child(_stats_btn)

	_detail_panel = PanelContainer.new()
	_detail_panel.name = "StatsDetail"
	_detail_panel.visible = false
	_detail_panel.add_theme_stylebox_override("panel", Style.inner_box(0.80))
	_stats_detail = RichTextLabel.new()
	_stats_detail.name = "StatsDetailBody"
	_stats_detail.bbcode_enabled = true
	_stats_detail.fit_content = true
	_stats_detail.scroll_active = false
	_stats_detail.custom_minimum_size = Vector2(240, 180)
	_stats_detail.add_theme_font_size_override("normal_font_size", 12)
	_detail_panel.add_child(_stats_detail)
	box.add_child(_detail_panel)

	var set_cap := Label.new()
	set_cap.text = "Bônus de set"
	Style.style_label(set_cap, 15, Style.GOLD)
	box.add_child(set_cap)
	_sets_body = RichTextLabel.new()
	_sets_body.name = "SetsBody"
	_sets_body.bbcode_enabled = true
	_sets_body.fit_content = true
	_sets_body.scroll_active = false
	_sets_body.custom_minimum_size = Vector2(240, 90)
	_sets_body.add_theme_font_size_override("normal_font_size", 12)
	box.add_child(_sets_body)

	var rar_cap := Label.new()
	rar_cap.text = "Raridades"
	Style.style_label(rar_cap, 15, Style.GOLD)
	box.add_child(rar_cap)
	_rarity_row = HBoxContainer.new()
	_rarity_row.name = "RarityLegend"
	_rarity_row.add_theme_constant_override("separation", 6)
	box.add_child(_rarity_row)
	_fill_rarity_legend()
	return panel


func _fill_rarity_legend() -> void:
	for child in _rarity_row.get_children():
		child.queue_free()
	var keys := ["comum", "incomum", "raro", "epico", "lendario", "mitico"]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 3)
	_rarity_row.add_child(grid)
	for key in keys:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(12, 12)
		swatch.color = ItemData.color_for_rarity(key)
		row.add_child(swatch)
		var lbl := Label.new()
		lbl.text = ItemData.label_for_rarity(key)
		Style.style_label(lbl, 12, ItemData.color_for_rarity(key))
		row.add_child(lbl)
		grid.add_child(row)


func _build_footer() -> Control:
	_picker = PanelContainer.new()
	_picker.name = "ItemPicker"
	_picker.visible = false
	_picker.custom_minimum_size = Vector2(0, 196)
	_picker.add_theme_stylebox_override("panel", Style.inner_box(0.84))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_picker.add_child(box)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(left)
	var cap := Label.new()
	cap.name = "PickerTitle"
	cap.text = "Itens compatíveis da mochila"
	Style.style_label(cap, 14, Style.GOLD)
	left.add_child(cap)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 128)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(scroll)
	_bag_list = VBoxContainer.new()
	_bag_list.name = "BagList"
	_bag_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_bag_list)

	_compare = RichTextLabel.new()
	_compare.name = "CompareBody"
	_compare.bbcode_enabled = true
	_compare.custom_minimum_size = Vector2(280, 140)
	_compare.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_compare.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_compare)

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	box.add_child(actions)
	_equip_btn = Button.new()
	_equip_btn.name = "EquipBtn"
	_equip_btn.text = "Equipar"
	_equip_btn.custom_minimum_size = Vector2(120, 32)
	Style.style_button(_equip_btn)
	_equip_btn.pressed.connect(func() -> void: _do_equip())
	actions.add_child(_equip_btn)
	_unequip_btn = Button.new()
	_unequip_btn.name = "UnequipBtn"
	_unequip_btn.text = "Desequipar"
	_unequip_btn.custom_minimum_size = Vector2(120, 32)
	Style.style_button(_unequip_btn)
	_unequip_btn.pressed.connect(func() -> void: _do_unequip())
	actions.add_child(_unequip_btn)

	var footer := VBoxContainer.new()
	footer.add_theme_constant_override("separation", 4)
	footer.add_child(_picker)
	_status = Label.new()
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Style.style_label(_status, 12, Color(0.70, 0.96, 0.86))
	footer.add_child(_status)
	return footer


func _refresh() -> void:
	if has_node("/root/InventorySys"):
		get_node("/root/InventorySys").ensure_ready()
	var snap := Data.snapshot(self)
	var sd: Dictionary = snap.get("save", {})
	var live_class := str(snap.get("class_key", "warrior"))
	if _class_preview == "":
		_class_preview = live_class
	var shown := _class_preview
	_name_lbl.text = str(sd.get("nome", "Herói"))
	_class_lbl.text = Data.class_name_pt(shown)
	_level_lbl.text = "Nv. %d    XP %s / %s" % [int(snap.get("level", 1)), str(snap.get("xp", 0)), str(snap.get("xp_needed", 100))]
	_xp_bar.max_value = maxf(1.0, float(snap.get("xp_needed", 100)))
	_xp_bar.value = float(snap.get("xp", 0))
	_power_lbl.text = "Poder %s" % Data.format_num(float(snap.get("power", 0)))
	if _portrait != null and _portrait.has_method("set_class_key"):
		_portrait.call("set_class_key", shown)
	_rebuild_classes(live_class)
	_fill_class_desc(shown)
	_refresh_slots()
	_fill_stats(snap)
	_fill_sets(snap)
	_apply_stats_detail()
	if _selected_slot != "":
		_fill_picker()
	_update_actions()


func _rebuild_classes(live_class: String) -> void:
	for c in _class_row.get_children():
		c.queue_free()
	for key in Data.class_ids():
		var b := Button.new()
		b.name = "Class_" + key
		var Palette := preload("res://ui/theme/class_palette.gd")
		b.text = Data.class_name_pt(key)
		b.icon = Palette.icon_of(key)
		b.expand_icon = true
		b.tooltip_text = str(Palette.style_of(key).get("titulo", Data.class_name_pt(key)))
		b.custom_minimum_size = Vector2(92, 40)
		Style.style_button(b)
		b.add_theme_color_override("font_color", Palette.frame_of(key))
		if key == _class_preview:
			b.modulate = Color(1.08, 1.04, 0.92, 1.0)
		var ck := key
		b.pressed.connect(func() -> void: preview_class(ck))
		_class_row.add_child(b)
	var apply := Button.new()
	apply.name = "ApplyClassBtn"
	apply.text = "Usar"
	apply.custom_minimum_size = Vector2(52, 32)
	Style.style_button(apply)
	apply.disabled = _class_preview == live_class or not Data.can_change_class(self)
	apply.pressed.connect(func() -> void: apply_class(_class_preview))
	_class_row.add_child(apply)


func _fill_class_desc(key: String) -> void:
	var cdef: Dictionary = Data.class_defs().get(key, {})
	var mult: Dictionary = Data.class_multipliers().get(key, {})
	var skills: Dictionary = Data.skills_defs().get(key, {})
	var pas: Dictionary = skills.get("passiva", {})
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % Data.class_name_pt(key))
	lines.append(str(Data.CLASS_BLURB.get(key, "")))
	lines.append("")
	lines.append("Arma: %s    Alcance: %s" % [str(cdef.get("arma", "-")), str(cdef.get("alcance", "-"))])
	lines.append("Classe — dano %s  vida %s  vel %s  crit %s" % [
		str(cdef.get("dano", "-")), str(cdef.get("vida", "-")), str(cdef.get("vel", "-")), str(cdef.get("crit", "-"))
	])
	lines.append("Multiplicadores — dano %s  vida %s  vel %s  crit %s" % [
		str(mult.get("dano", "-")), str(mult.get("vida", "-")), str(mult.get("vel", "-")), str(mult.get("crit", "-"))
	])
	var passiva: Variant = cdef.get("passiva", [])
	if passiva is Array and (passiva as Array).size() >= 2:
		lines.append("Passiva de combate: %s %s" % [str((passiva as Array)[0]), str((passiva as Array)[1])])
	if not pas.is_empty():
		lines.append("Passiva de skill: %s" % str(pas.get("nome", "-")))
		var bonus: Dictionary = pas.get("bonus", {})
		for bk in bonus.keys():
			lines.append("  • %s %s" % [str(bk), str(bonus[bk])])
	var habs: Array = skills.get("habilidades", [])
	if not habs.is_empty():
		lines.append("Skills: %s" % ", ".join(PackedStringArray(habs)))
	_class_desc.text = "\n".join(lines)


func _refresh_slots() -> void:
	for slot_id in _slot_views.keys():
		var view: Button = _slot_views[slot_id]
		var raw := Data.equipped_item(self, str(slot_id))
		if raw.is_empty():
			view.call("show_empty")
		else:
			view.call("show_item", Data.item_from_raw(raw))
		view.call("set_selected", str(slot_id) == _selected_slot)


func _fill_stats(snap: Dictionary) -> void:
	var total: Dictionary = snap.get("total", {})
	var lines: PackedStringArray = []
	for k in Data.STAT_ORDER:
		lines.append("%s  [b]%s[/b]" % [str(Data.STAT_LABELS.get(k, k)), Data.format_num(float(total.get(k, 0.0)))])
	_stats_body.text = "\n".join(lines)
	var base: Dictionary = snap.get("base", {})
	var equip: Dictionary = snap.get("equip", {})
	var gems: Dictionary = snap.get("gems", {})
	var sets: Dictionary = snap.get("sets", {})
	var detail: PackedStringArray = []
	detail.append("[b]Detalhe dos atributos[/b]")
	detail.append("Base: fórmula de combate × classe + passiva.")
	detail.append("Equip: soma dos itens. Gema/Set: catálogo.")
	detail.append("")
	for k in Data.STAT_ORDER:
		detail.append("[b]%s[/b]  base %s  ·  equip +%s" % [
			str(Data.STAT_LABELS.get(k, k)),
			Data.format_num(float(base.get(k, 0.0))),
			Data.format_num(float(equip.get(k, 0.0))),
		])
		detail.append("  gema %s  ·  set %s  ·  total %s" % [
			Data.format_num(float(gems.get(k, 0.0))),
			Data.format_num(float(sets.get(k, 0.0))),
			Data.format_num(float(total.get(k, 0.0))),
		])
	_stats_detail.text = "\n".join(detail)


func _fill_sets(snap: Dictionary) -> void:
	var lines: PackedStringArray = []
	var rows: Array = snap.get("set_rows", [])
	if rows.is_empty():
		lines.append("Nenhum set em data/sets.json.")
	for row in rows:
		if not (row is Dictionary):
			continue
		var ativo := bool(row.get("ativo", false))
		var mark := "[color=#62e084]ativo[/color]" if ativo else "[color=#9ab0c0]inativo[/color]"
		lines.append("%s  %d/%d  %s" % [str(row.get("nome", "?")), int(row.get("equipadas", 0)), int(row.get("pecas", 3)), mark])
		var bonus: Variant = row.get("bonus", {})
		if bonus is Dictionary:
			var parts: PackedStringArray = []
			for bk in (bonus as Dictionary).keys():
				parts.append("%s %s" % [str(bk), str((bonus as Dictionary)[bk])])
			lines.append("  %s" % ", ".join(parts))
	_sets_body.text = "\n".join(lines)


func _apply_stats_detail() -> void:
	if _detail_panel != null:
		_detail_panel.visible = _stats_open
	if _stats_btn != null:
		_stats_btn.text = "Ocultar detalhe" if _stats_open else "Detalhar atributos"


func _on_slot_chosen(slot_id: String) -> void:
	_selected_slot = slot_id
	_selected_inv = -1
	_selected_item = null
	_refresh_slots()
	_fill_picker()
	_update_actions()
	var raw := Data.equipped_item(self, slot_id)
	if not raw.is_empty() and _tooltip != null:
		_tooltip.show_item(Data.item_from_raw(raw), get_global_mouse_position())


func _on_slot_hover(slot_id: String) -> void:
	var raw := Data.equipped_item(self, slot_id)
	if raw.is_empty() or _tooltip == null:
		return
	_tooltip.show_item(Data.item_from_raw(raw), get_global_mouse_position())


func _on_slot_unhover() -> void:
	if _tooltip != null:
		_tooltip.hide_tip()


func _fill_picker() -> void:
	_picker.visible = _selected_slot != ""
	for c in _bag_list.get_children():
		c.queue_free()
	if _selected_slot == "":
		return
	var title := _picker.find_child("PickerTitle", true, false) as Label
	if title != null:
		title.text = "Mochila · %s" % Data.slot_label(_selected_slot)
	var items := Data.compatible_bag_items(self, _selected_slot)
	if items.is_empty():
		var empty := Label.new()
		empty.text = "Nenhum item compatível na mochila."
		Style.style_label(empty, 13, Style.MUTED)
		_bag_list.add_child(empty)
	for entry in items:
		var item: ItemData = entry.get("item") as ItemData
		var idx := int(entry.get("inv_index", -1))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var slot_btn := SlotFactory.create()
		if slot_btn == null:
			continue
		slot_btn.custom_minimum_size = Vector2(80, 80)
		slot_btn.call("setup_item", item, idx, "inv", idx == _selected_inv)
		slot_btn.pressed.connect(_select_candidate.bind(idx))
		if slot_btn.has_signal("hovered"):
			slot_btn.connect("hovered", _on_bag_hover)
		if slot_btn.has_signal("unhovered"):
			slot_btn.connect("unhovered", _on_slot_unhover)
		row.add_child(slot_btn)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s  ·  %s" % [item.display_name(), item.rarity_label()]
		Style.style_label(lbl, 13, item.rarity_color())
		row.add_child(lbl)
		_bag_list.add_child(row)
	_fill_compare()


func _select_candidate(index: int) -> void:
	_selected_inv = index
	var inv := get_node_or_null("/root/InventorySys")
	_selected_item = inv.get_item(index) if inv != null else null
	_fill_picker()
	_update_actions()
	if _selected_item != null and _tooltip != null:
		_tooltip.show_item(_selected_item, get_global_mouse_position())


func _fill_compare() -> void:
	if _selected_slot == "":
		_compare.text = ""
		return
	var equipped := Data.equipped_item(self, _selected_slot)
	if _selected_item == null:
		_compare.text = "Selecione um item da lista para comparar com o slot."
		return
	var rows := Data.compare_stats(equipped, _selected_item)
	var lines: PackedStringArray = []
	lines.append("[b]Comparação[/b]")
	lines.append("Atual: %s" % (str(equipped.get("nome", "Vazio")) if not equipped.is_empty() else "Vazio"))
	lines.append("Novo: %s" % _selected_item.display_name())
	lines.append("")
	if rows.is_empty():
		lines.append("Sem diferença de atributos.")
	for row in rows:
		var delta := float(row.get("delta", 0.0))
		var col := "#9ab0c0"
		var sign := ""
		if delta > 0.01:
			col = "#62e084"
			sign = "+"
		elif delta < -0.01:
			col = "#f5626b"
		lines.append("%s  %s → %s  [color=%s]%s%s[/color]" % [
			str(row.get("label", "")),
			Data.format_num(float(row.get("equipped", 0.0))),
			Data.format_num(float(row.get("candidate", 0.0))),
			col, sign, Data.format_num(delta),
		])
	_compare.text = "\n".join(lines)


func _on_bag_hover(slot: ItemSlotButton) -> void:
	if _tooltip != null and slot.item_data != null:
		_tooltip.show_item(slot.item_data, get_global_mouse_position())


func _update_actions() -> void:
	var api := Data.can_equip_api(self)
	var equipped := Data.equipped_item(self, _selected_slot) if _selected_slot != "" else {}
	if _equip_btn != null:
		_equip_btn.disabled = (not api) or _selected_item == null or _selected_inv < 0
		_equip_btn.tooltip_text = "" if api else "TODO: ItemEquip.equip_from_inventory indisponível"
	if _unequip_btn != null:
		_unequip_btn.disabled = (not api) or equipped.is_empty()
		_unequip_btn.tooltip_text = "" if api else "TODO: ItemEquip.unequip_to_inventory indisponível"
	if not api:
		_status.text = "TODO: API ItemEquip ausente. Equipar/desequipar fica em preview e o save não é alterado."
	elif _status.text.begins_with("TODO:"):
		_status.text = ""


func _do_equip() -> bool:
	if _selected_inv < 0 or _selected_item == null or _selected_slot == "":
		return false
	if not Data.can_equip_api(self):
		_status.text = "TODO: sem ItemEquip.equip_from_inventory — preview apenas, save intacto."
		Motion.pulse(_equip_btn, false)
		Motion.flash_label(_status, false)
		return false
	var slot := _selected_item.slot if _selected_item.slot != "" else _selected_slot
	if not Data.slots_match(slot, _selected_slot) and _selected_item.slot != "":
		_status.text = "Item incompatível com este slot."
		return false
	var ok := bool(get_node("/root/ItemEquip").call("equip_from_inventory", _selected_inv, slot))
	_status.text = "Item equipado." if ok else "Não foi possível equipar."
	Motion.pulse(_equip_btn, ok)
	Motion.flash_label(_status, ok)
	var slot_view := _slot_views.get(_selected_slot) as Control
	if slot_view != null:
		Motion.pulse(slot_view, ok)
	_selected_inv = -1
	_selected_item = null
	_refresh()
	return ok


func _do_unequip() -> bool:
	if _selected_slot == "":
		return false
	if not Data.can_equip_api(self):
		_status.text = "TODO: sem ItemEquip.unequip_to_inventory — preview apenas, save intacto."
		return false
	var raw := Data.equipped_item(self, _selected_slot)
	var slot := str(raw.get("slot", _selected_slot))
	if slot == "":
		slot = _selected_slot
	var ok := bool(get_node("/root/ItemEquip").call("unequip_to_inventory", slot))
	if not ok and slot != _selected_slot:
		ok = bool(get_node("/root/ItemEquip").call("unequip_to_inventory", _selected_slot))
	_status.text = "Item devolvido à mochila." if ok else "Nada para desequipar."
	_refresh()
	return ok


func _go_back() -> void:
	if _overlay_host != null and is_instance_valid(_overlay_host) and _overlay_host.has_method("close_tab"):
		_overlay_host.call("close_tab")
		return
	var target := "res://scenes/lobby/Lobby.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("daily_back_target"):
		var t := str(flow.daily_back_target())
		if t != "":
			target = t
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", target, false)
	else:
		get_tree().change_scene_to_file(target)
