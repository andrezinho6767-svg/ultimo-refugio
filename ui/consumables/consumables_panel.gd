extends Control
## Painel AR de Consumíveis (poções e buffs). Lê inventário, Consumables e Buffs.
## Não altera scripts de sistema. Overlay independente ou cena própria.

const Style := preload("res://ui/consumables/consumable_style.gd")
const Catalog := preload("res://ui/consumables/consumable_catalog.gd")
const Icons := preload("res://ui/consumables/consumable_icons.gd")
const SlotScript := preload("res://ui/consumables/consumable_slot.gd")
const HoldScript := preload("res://ui/quantity/hold_button.gd")
const QtyScene := preload("res://scenes/ui/QuantityPanel.tscn")

const FILTERS := [
	["todos", "Todos"],
	["pocao", "Poções"],
	["buff", "Buffs"],
]

var _overlay_host: Node = null
var _standalone: bool = true
var _filter: String = "todos"
var _selected_key: String = ""
var _entries: Array[Dictionary] = []
var _visible: Array[Dictionary] = []
var _slots: Array[Button] = []
var _preview_quickslot: String = ""

var _grid: GridContainer
var _count_lbl: Label
var _detail_name: Label
var _detail_body: RichTextLabel
var _detail_icon: TextureRect
var _detail_glyph: Label
var _status: Label
var _use_btn: Button
var _quick_btn: Button
var _buffs_box: VBoxContainer
var _filter_btns: Dictionary = {}
var _icon_note: Label
var _qty: QuantityPanel
var _pending_use_qty: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_bind_signals()
	_refresh()
	_qty = QtyScene.instantiate() as QuantityPanel
	_qty.name = "QuantityPanel"
	_qty.confirmed.connect(_on_use_qty_confirmed)
	add_child(_qty)


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func current_filter() -> String:
	return _filter


func visible_count() -> int:
	return _visible.size()


func selected_entry() -> Dictionary:
	return _selected_dict()


func icon_sources() -> PackedStringArray:
	var out: PackedStringArray = []
	for s in _slots:
		if s != null and "icon_source" in s:
			out.append(str(s.icon_source))
	return out


func active_buff_count() -> int:
	if _buffs_box == null:
		return 0
	return _buffs_box.get_child_count()


func set_filter(filtro: String) -> void:
	_filter = filtro
	_refresh()


func select_by_name(nome: String) -> void:
	for e in _visible:
		if str(e.get("nome", "")) == nome:
			_select_entry(e)
			return


func try_use_selected() -> bool:
	return _on_use()


func try_assign_quickslot() -> bool:
	return _on_quickslot()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_refresh_buffs()


func _bind_signals() -> void:
	if has_node("/root/InventorySys"):
		var inv := get_node("/root/InventorySys")
		if inv.has_signal("inventory_changed") and not inv.inventory_changed.is_connected(_refresh):
			inv.inventory_changed.connect(_refresh)
	if has_node("/root/Consumables"):
		var c := get_node("/root/Consumables")
		if c.has_signal("potions_changed") and not c.potions_changed.is_connected(_refresh):
			c.potions_changed.connect(_refresh)
	if has_node("/root/Buffs"):
		var b := get_node("/root/Buffs")
		if b.has_signal("buff_applied") and not b.buff_applied.is_connected(_on_buff_changed):
			b.buff_applied.connect(_on_buff_changed)
		if b.has_signal("buff_expired") and not b.buff_expired.is_connected(_on_buff_expired):
			b.buff_expired.connect(_on_buff_expired)


func _on_buff_changed(_id: String = "", _stat: String = "", _value: float = 0.0, _duration: float = 0.0) -> void:
	_refresh_buffs()


func _on_buff_expired(_id: String = "") -> void:
	_refresh_buffs()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.04, 0.08, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var holo := ColorRect.new()
	holo.name = "HoloWash"
	holo.color = Color(1, 1, 1, 1)
	holo.set_anchors_preset(Control.PRESET_FULL_RECT)
	holo.offset_left = 18
	holo.offset_top = 12
	holo.offset_right = -18
	holo.offset_bottom = -12
	holo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style.apply_holo(holo, Color(0.04, 0.09, 0.17, 0.22), Style.CYAN, Style.GOLD)
	add_child(holo)

	var shell := PanelContainer.new()
	shell.name = "Shell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 18
	shell.offset_top = 12
	shell.offset_right = -18
	shell.offset_bottom = -12
	shell.add_theme_stylebox_override("panel", Style.panel_box())
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)
	root.add_child(_build_header())
	root.add_child(_build_filters())

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 10)
	root.add_child(mid)
	mid.add_child(_build_grid_panel())
	mid.add_child(_build_detail_panel())
	root.add_child(_build_buffs_panel())
	root.add_child(_build_footer())


func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.name = "Header"
	head.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.name = "Title"
	title.text = "Consumíveis"
	Style.style_title(title, 22, Style.GOLD)
	head.add_child(title)
	_count_lbl = Label.new()
	_count_lbl.name = "CountLabel"
	Style.style_label(_count_lbl, 16, Style.CYAN)
	head.add_child(_count_lbl)
	_icon_note = Label.new()
	_icon_note.name = "IconNote"
	_icon_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.style_label(_icon_note, 16, Style.MUTED)
	head.add_child(_icon_note)
	var back := Button.new()
	back.name = "BackBtn"
	back.text = "Voltar"
	back.custom_minimum_size = Vector2(112, 36)
	Style.style_button(back)
	back.pressed.connect(_go_back)
	head.add_child(back)
	return head


func _build_filters() -> Control:
	var row := HBoxContainer.new()
	row.name = "Filters"
	row.add_theme_constant_override("separation", 8)
	for pair in FILTERS:
		var btn := Button.new()
		btn.name = "Filter_%s" % str(pair[0])
		btn.text = str(pair[1])
		btn.custom_minimum_size = Vector2(112, 36)
		Style.style_button(btn)
		btn.pressed.connect(_on_filter.bind(str(pair[0])))
		row.add_child(btn)
		_filter_btns[str(pair[0])] = btn
	return row


func _build_grid_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "GridPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.15
	panel.add_theme_stylebox_override("panel", Style.inner_box(0.70))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var cap := Label.new()
	cap.text = "Inventário"
	Style.style_title(cap, 20, Style.CYAN)
	col.add_child(cap)
	var scroll := ScrollContainer.new()
	scroll.name = "GridScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "ItemGrid"
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)
	return panel


func _build_detail_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "DetailPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(320, 0)
	panel.add_theme_stylebox_override("panel", Style.inner_box(0.74))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var cap := Label.new()
	cap.text = "Detalhe"
	Style.style_title(cap, 20, Style.CYAN)
	col.add_child(cap)
	var icon_row := HBoxContainer.new()
	icon_row.add_theme_constant_override("separation", 10)
	col.add_child(icon_row)
	var icon_wrap := PanelContainer.new()
	icon_wrap.name = "DetailIconWrap"
	icon_wrap.custom_minimum_size = Vector2(80, 80)
	icon_wrap.add_theme_stylebox_override("panel", Style.inner_box(0.80))
	icon_row.add_child(icon_wrap)
	var icon_stack := Control.new()
	icon_stack.custom_minimum_size = Vector2(64, 64)
	icon_wrap.add_child(icon_stack)
	_detail_icon = TextureRect.new()
	_detail_icon.name = "DetailIcon"
	_detail_icon.custom_minimum_size = Vector2(64, 64)
	_detail_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_stack.add_child(_detail_icon)
	_detail_glyph = Label.new()
	_detail_glyph.name = "DetailGlyph"
	_detail_glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail_glyph.add_theme_font_size_override("font_size", 22)
	icon_stack.add_child(_detail_glyph)
	_detail_name = Label.new()
	_detail_name.name = "DetailName"
	_detail_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Style.style_title(_detail_name, 20, Style.GOLD)
	icon_row.add_child(_detail_name)
	_detail_body = RichTextLabel.new()
	_detail_body.name = "DetailBody"
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.bbcode_enabled = true
	_detail_body.fit_content = false
	_detail_body.scroll_active = true
	_detail_body.add_theme_color_override("default_color", Style.TEXT)
	_detail_body.add_theme_font_size_override("normal_font_size", 16)
	_detail_body.add_theme_font_size_override("bold_font_size", 16)
	col.add_child(_detail_body)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)
	_use_btn = Button.new()
	_use_btn.name = "UseBtn"
	_use_btn.text = "Usar Poção"
	_use_btn.custom_minimum_size = Vector2(160, 38)
	Style.style_button(_use_btn)
	actions.add_child(_use_btn)
	_wire_use_hold()
	_quick_btn = Button.new()
	_quick_btn.name = "QuickslotBtn"
	_quick_btn.text = "Definir Atalho"
	_quick_btn.custom_minimum_size = Vector2(160, 38)
	Style.style_button(_quick_btn)
	_quick_btn.pressed.connect(_on_quickslot)
	actions.add_child(_quick_btn)
	return panel


func _build_buffs_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "BuffsPanel"
	panel.custom_minimum_size = Vector2(0, 132)
	panel.add_theme_stylebox_override("panel", Style.inner_box(0.70))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var cap := Label.new()
	cap.name = "BuffsTitle"
	cap.text = "Buffs ativos"
	Style.style_title(cap, 20, Style.CYAN)
	col.add_child(cap)
	_buffs_box = VBoxContainer.new()
	_buffs_box.name = "ActiveBuffs"
	_buffs_box.add_theme_constant_override("separation", 4)
	col.add_child(_buffs_box)
	return panel


func _build_footer() -> Control:
	_status = Label.new()
	_status.name = "StatusLabel"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Style.style_label(_status, 16, Style.MUTED)
	_status.text = "ESC ou Voltar fecha o painel."
	return _status


func _on_filter(filtro: String) -> void:
	_filter = filtro
	_refresh()


func _refresh() -> void:
	_entries = Catalog.collect_from_inventory(_inventory())
	_visible = Catalog.filter_group(_entries, _filter)
	_rebuild_grid()
	_refresh_filter_state()
	if _selected_key != "" and _find_visible(_selected_key).is_empty():
		_selected_key = ""
	if _selected_key == "" and not _visible.is_empty():
		_select_entry(_visible[0])
	else:
		_refresh_detail()
	_refresh_buffs()
	_count_lbl.text = "%d no filtro  ·  %d no total" % [_visible.size(), _entries.size()]
	var real_n := 0
	var ph_n := 0
	for s in _slots:
		if s != null and "icon_source" in s:
			if str(s.icon_source) == "placeholder":
				ph_n += 1
			else:
				real_n += 1
	if real_n > 0 and ph_n == 0:
		_icon_note.text = "Ícones reais carregados"
	elif real_n > 0:
		_icon_note.text = "Ícones reais + placeholder 64x64 onde a arte falta"
	elif Icons.catalog_available():
		_icon_note.text = "Ícones: placeholder 64x64 (arte ausente no catálogo)"
	else:
		_icon_note.text = "Ícones: placeholder 64x64 (IconCatalog / assets/icons ausentes)"


func _any_real_icon() -> bool:
	for s in _slots:
		if s != null and "icon_source" in s and str(s.icon_source) != "placeholder":
			return true
	return false


func _inventory() -> Array:
	if has_node("/root/InventorySys"):
		var inv := get_node("/root/InventorySys")
		if inv.has_method("ensure_ready"):
			inv.ensure_ready()
		if inv.has_method("get_raw_inventory"):
			var raw: Variant = inv.get_raw_inventory()
			return raw if raw is Array else []
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		var bag: Variant = save.save_data.get("inv", [])
		return bag if bag is Array else []
	return []


func _rebuild_grid() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_slots.clear()
	for e in _visible:
		var slot: Button = SlotScript.new()
		slot.name = "Slot_%s" % str(e.get("nome", "item")).replace(" ", "_")
		_grid.add_child(slot)
		slot.setup(e, _stack_key(e) == _selected_key)
		slot.chosen.connect(_on_slot_chosen)
		_slots.append(slot)
	if _visible.is_empty():
		var empty := Label.new()
		empty.name = "EmptyLabel"
		empty.text = "Nenhum consumível neste filtro."
		Style.style_label(empty, 16, Style.MUTED)
		_grid.add_child(empty)


func _refresh_filter_state() -> void:
	for id in _filter_btns:
		var btn: Button = _filter_btns[id]
		btn.modulate = Color(1, 1, 1, Style.HOVER_ALPHA if str(id) == _filter else Style.IDLE_ALPHA)


func _on_slot_chosen(slot: Button) -> void:
	if slot == null or not ("entry" in slot):
		return
	_select_entry(slot.entry)


func _select_entry(entry: Dictionary) -> void:
	_selected_key = _stack_key(entry)
	for s in _slots:
		if s != null and "entry" in s:
			s.set_selected(_stack_key(s.entry) == _selected_key)
	_refresh_detail()


func _stack_key(entry: Dictionary) -> String:
	return "%s|%s|%s" % [str(entry.get("nome", "")), str(entry.get("efeito", "")), str(entry.get("valor", ""))]


func _find_visible(key: String) -> Dictionary:
	for e in _visible:
		if _stack_key(e) == key:
			return e
	return {}


func _selected_dict() -> Dictionary:
	return _find_visible(_selected_key)


func _refresh_detail() -> void:
	var e := _selected_dict()
	if e.is_empty():
		_detail_name.text = "Selecione um item"
		_detail_body.text = "Poções e buffs da mochila aparecem à esquerda."
		_detail_icon.visible = false
		_detail_glyph.visible = true
		_detail_glyph.text = "✚"
		_use_btn.disabled = true
		_quick_btn.disabled = true
		_use_btn.tooltip_text = ""
		_quick_btn.tooltip_text = ""
		return
	_detail_name.text = str(e.get("nome", ""))
	_detail_name.add_theme_color_override("font_color", Style.rarity_color(e.get("raridade", "comum")))
	var resolved: Dictionary = Icons.resolve(e)
	if resolved.get("texture", null) is Texture2D:
		_detail_icon.texture = resolved["texture"]
		_detail_icon.visible = true
		_detail_glyph.visible = false
	else:
		_detail_icon.texture = Icons.placeholder_texture(e)
		_detail_icon.visible = true
		_detail_glyph.visible = false
	var rar := Style.rarity_label(e.get("raridade", "comum"))
	var grupo := "Poção" if str(e.get("grupo", "")) == "pocao" else "Buff"
	var atalho := str(e.get("atalho", ""))
	var lines: PackedStringArray = [
		"[b]Categoria[/b]  %s" % grupo,
		"[b]Raridade[/b]  %s" % rar,
		"[b]Efeito[/b]  %s" % str(e.get("efeito_label", "—")),
		"[b]Valor[/b]  %s" % Catalog.format_value(e),
		"[b]Duração[/b]  %s" % Catalog.format_duration(e),
		"[b]Cooldown[/b]  %s" % Catalog.format_cooldown(e),
		"[b]Quantidade[/b]  %d" % int(e.get("quantidade", 1)),
		"[b]Empilhamento[/b]  %s" % ("Sim (quantidade no slot)" if bool(e.get("empilha", true)) else "Não"),
		"[b]Onde se obtém[/b]  %s" % str(e.get("onde", "—")),
	]
	if atalho != "":
		lines.append("[b]Atalho atual[/b]  %s (somente leitura)" % atalho)
	if _preview_quickslot != "":
		lines.append("[b]Preview de atalho[/b]  %s" % _preview_quickslot)
	_detail_body.text = "\n".join(lines)
	_apply_action_state(e)


func _apply_action_state(e: Dictionary) -> void:
	var use_info := _use_availability(e)
	_use_btn.disabled = not bool(use_info.get("enabled", false))
	_use_btn.tooltip_text = str(use_info.get("reason", ""))
	_use_btn.text = "Usar Poção"
	# Não há API de atribuição de quickslot — só preview / TODO.
	_quick_btn.disabled = true
	_quick_btn.text = "Definir Atalho"
	var hk := str(e.get("atalho", ""))
	if hk != "":
		_quick_btn.tooltip_text = "TODO: não há API de quickslot. Atalho atual só leitura: %s. Preview local, save intacto." % hk
	else:
		_quick_btn.tooltip_text = "TODO: Buffs/elixires não têm atalho nem API de atribuição. Save intacto."


func _use_availability(e: Dictionary) -> Dictionary:
	var efeito := str(e.get("efeito", "")).to_lower()
	var consum := get_node_or_null("/root/Consumables")
	if efeito in ["cura", "heal"]:
		if consum == null or not consum.has_method("use_health_potion"):
			return {"enabled": false, "reason": "TODO: autoload Consumables.use_health_potion ausente."}
		if not _in_combat():
			return {"enabled": false, "reason": "TODO: uso real só em combate (Consumables exige jogador). Save intacto."}
		return {"enabled": true, "reason": "Usa Consumables.use_health_potion()."}
	if efeito in ["energia", "mana"]:
		if consum == null or not (consum.has_method("use_mana_potion_keyed") or consum.has_method("use_mana_potion")):
			return {"enabled": false, "reason": "TODO: API de poção de mana ausente."}
		if not _in_combat():
			return {"enabled": false, "reason": "TODO: uso real só em combate (Consumables exige jogador). Save intacto."}
		return {"enabled": true, "reason": "Usa Consumables.use_mana_potion_keyed()."}
	return {"enabled": false, "reason": "TODO: não há API para consumir elixir/buff. Save intacto."}


func _in_combat() -> bool:
	return get_tree() != null and not get_tree().get_nodes_in_group("player").is_empty()


func _wire_use_hold() -> void:
	if _use_btn == null:
		return
	var hold: Node = HoldScript.new()
	_use_btn.add_child(hold)
	hold.call("attach", _use_btn)
	hold.connect("unit_requested", func() -> void: _on_use())
	hold.connect("quantity_requested", _on_use_hold)


func _selected_stock() -> int:
	var e := _selected_dict()
	return maxi(0, int(e.get("quantidade", 0)))


func _on_use_hold() -> void:
	_pending_use_qty = true
	if _qty == null:
		return
	_qty.open_for("Usar Poção", func() -> int: return _selected_stock(), func(n: int) -> int: return n, 0, "poções")


func _on_use_qty_confirmed(amount: int) -> void:
	if not _pending_use_qty:
		return
	_pending_use_qty = false
	var used := 0
	for _i in amount:
		if not _on_use():
			break
		used += 1
	if used > 1:
		_status.text = "Usou %d poções." % used


func _on_use() -> bool:
	var e := _selected_dict()
	if e.is_empty():
		_status.text = "Nenhum item selecionado."
		return false
	var info := _use_availability(e)
	if not bool(info.get("enabled", false)):
		_status.text = str(info.get("reason", "Uso indisponível."))
		return false
	var efeito := str(e.get("efeito", "")).to_lower()
	var consum := get_node("/root/Consumables")
	var ok := false
	if efeito in ["cura", "heal"]:
		ok = bool(consum.call("use_health_potion"))
	elif consum.has_method("use_mana_potion_keyed"):
		ok = bool(consum.call("use_mana_potion_keyed"))
	else:
		ok = bool(consum.call("use_mana_potion"))
	_status.text = "Consumível usado." if ok else "Não foi possível usar (vida/mana cheia, recarga ou estoque)."
	_refresh()
	return ok


func _on_quickslot() -> bool:
	var e := _selected_dict()
	if e.is_empty():
		_status.text = "Nenhum item selecionado."
		return false
	# Preview local apenas — não grava save.
	var hk := str(e.get("atalho", ""))
	_preview_quickslot = hk if hk != "" else "sem tecla"
	_status.text = "TODO: API de atribuição de quickslot inexistente. Preview: %s. Save intacto." % _preview_quickslot
	_refresh_detail()
	return false


func _refresh_buffs() -> void:
	if _buffs_box == null:
		return
	var buffs := get_node_or_null("/root/Buffs")
	var active: Dictionary = {}
	if buffs != null:
		var raw: Variant = buffs.get("active")
		if raw is Dictionary:
			active = raw
	# Recria só se a lista de ids mudou; senão atualiza barras.
	var ids: Array = active.keys()
	ids.sort()
	var current: PackedStringArray = []
	for child in _buffs_box.get_children():
		current.append(str(child.name))
	var wanted: PackedStringArray = []
	for id in ids:
		wanted.append("Buff_%s" % str(id).replace(":", "_"))
	if wanted.is_empty():
		if current.size() == 1 and current[0] == "BuffEmpty":
			return
		_clear_buffs()
		var empty := Label.new()
		empty.name = "BuffEmpty"
		empty.text = "Nenhum buff ativo. Buffs.apply / add_buff expõem tempo restante em Buffs.active."
		Style.style_label(empty, 16, Style.MUTED)
		_buffs_box.add_child(empty)
		return
	if current != wanted:
		_clear_buffs()
		for id in ids:
			_buffs_box.add_child(_make_buff_row(str(id), active[id] if active[id] is Dictionary else {}))
	else:
		for id in ids:
			var row := _buffs_box.get_node_or_null("Buff_%s" % str(id).replace(":", "_"))
			if row != null:
				_update_buff_row(row, str(id), active[id] if active[id] is Dictionary else {})


func _clear_buffs() -> void:
	for child in _buffs_box.get_children():
		_buffs_box.remove_child(child)
		child.free()


func _make_buff_row(id: String, data: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "Buff_%s" % id.replace(":", "_")
	row.add_theme_constant_override("separation", 8)
	var glyph := Label.new()
	glyph.name = "BuffGlyph"
	glyph.text = "✦"
	glyph.custom_minimum_size = Vector2(22, 22)
	Style.style_label(glyph, 16, Style.GOLD)
	row.add_child(glyph)
	var name_lbl := Label.new()
	name_lbl.name = "BuffName"
	name_lbl.custom_minimum_size = Vector2(160, 0)
	Style.style_label(name_lbl, 16)
	row.add_child(name_lbl)
	var bar := ProgressBar.new()
	bar.name = "BuffBar"
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(80, 12)
	bar.show_percentage = false
	bar.max_value = 1.0
	row.add_child(bar)
	var time_lbl := Label.new()
	time_lbl.name = "BuffTime"
	time_lbl.custom_minimum_size = Vector2(52, 0)
	Style.style_label(time_lbl, 16, Style.CYAN)
	row.add_child(time_lbl)
	_update_buff_row(row, id, data)
	return row


func _update_buff_row(row: Node, id: String, data: Dictionary) -> void:
	var restante := float(data.get("restante", 0))
	var stat := str(data.get("stat", ""))
	var value := float(data.get("value", 0))
	var name_lbl := row.get_node_or_null("BuffName") as Label
	if name_lbl != null:
		var shown := Catalog.buff_label(id)
		if stat != "":
			shown += "  %s +%s" % [stat, Catalog.format_value({"efeito": "atk_temp", "valor": value}) if value <= 2.0 else str(value)]
		name_lbl.text = shown
	var time_lbl := row.get_node_or_null("BuffTime") as Label
	if time_lbl != null:
		time_lbl.text = "%.0fs" % maxf(0.0, restante)
	var bar := row.get_node_or_null("BuffBar") as ProgressBar
	if bar != null:
		# Sem duração original no BuffManager: usa o restante atual como teto visual mínimo.
		var ceiling := maxf(restante, float(bar.get_meta("ceil", restante)))
		if restante > ceiling:
			ceiling = restante
		bar.set_meta("ceil", ceiling)
		bar.max_value = maxf(ceiling, 0.001)
		bar.value = restante


func _go_back() -> void:
	if _overlay_host != null and is_instance_valid(_overlay_host):
		if _overlay_host.has_method("close_tab"):
			_overlay_host.call("close_tab")
			return
		if _overlay_host.has_method("close_consumables"):
			_overlay_host.call("close_consumables")
			return
		queue_free()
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
