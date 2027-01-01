class_name MochilaPanel
extends Control
## Painel base da Mochila / Inventário (Bag).
## Grade, filtros e detalhe com ações placeholder. Não chama systems:
## systems popula com set_items() e reage aos sinais de pedido.

signal closed
signal opened
signal item_selected(id: String)
signal item_equip_requested(id: String)
signal item_unequip_requested(id: String)
signal item_break_requested(id: String)
signal filter_changed(filter_id: String)

const ThemeKit := preload("res://scripts/ui/mochila/mochila_theme.gd")
const Model := preload("res://scripts/ui/mochila/mochila_item_model.gd")
const SLOT_SCENE := preload("res://scenes/ui/mochila/MochilaSlot.tscn")

var _items: Array[Dictionary] = []
var _filter: String = Model.FILTER_TODOS
var _selected_id: String = ""
var _slots: Array[MochilaSlot] = []
var _filter_buttons: Dictionary = {}
var _use_mock_if_empty: bool = true
var _overlay_host: Node = null

var _count_label: Label
var _grid: GridContainer
var _scroll: ScrollContainer
var _empty_hint: Label
var _detail_name: Label
var _detail_meta: Label
var _detail_stats: RichTextLabel
var _detail_glyph: Label
var _detail_icon: TextureRect
var _detail_fill: ColorRect
var _status: Label
var _equip_btn: Button
var _unequip_btn: Button
var _break_btn: Button
var _close_btn: Button
var _shell: PanelContainer
var _aba_itens: String = "bag"
var _aba_botoes: Dictionary = {}
var _meu_set_box: Control
var _equipar_view: Control
var _tooltip: Control
var _corpo: HBoxContainer
var _filtros: Control


func _ready() -> void:
	name = "MochilaPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = ThemeKit.load_theme()
	_build()
	if _items.is_empty() and _use_mock_if_empty:
		set_items(Model.mock_items())
	else:
		_refresh()
	mostrar_aba(_aba_itens)
	opened.emit()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func set_use_mock_if_empty(enabled: bool) -> void:
	_use_mock_if_empty = enabled


func set_items(items: Array) -> void:
	## Systems chama isto para popular a grade. Aceita Dictionary ou objeto com to_dict().
	_items.clear()
	for i in items.size():
		var normalized := Model.normalize(items[i], i)
		if str(normalized.get("uid", "")) == "":
			continue
		_items.append(normalized)
	if _selected_id != "" and _find_item(_selected_id).is_empty():
		_selected_id = ""
	_refresh()
	if _equipar_view != null and _equipar_view.visible and _equipar_view.has_method("definir"):
		_equipar_view.call("definir", _items, _classe_atual())


func get_items() -> Array[Dictionary]:
	return _items.duplicate(true)


func get_selected_id() -> String:
	return _selected_id


func get_selected_item() -> Dictionary:
	return _find_item(_selected_id).duplicate(true)


func get_filter() -> String:
	return _filter


func set_filter(filter_id: String) -> void:
	var key := filter_id if filter_id != "" else Model.FILTER_TODOS
	if not _is_known_filter(key):
		key = Model.FILTER_TODOS
	if _filter == key:
		_highlight_filters()
		return
	_filter = key
	if _selected_id != "":
		var current := _find_item(_selected_id)
		if current.is_empty() or not Model.matches_filter(current, _filter):
			_selected_id = ""
	filter_changed.emit(_filter)
	_refresh()


func select_item(id: String) -> void:
	if id == "":
		_clear_selection()
		return
	var found := _find_item(id)
	if found.is_empty():
		return
	if not Model.matches_filter(found, _filter):
		_filter = Model.FILTER_TODOS
		filter_changed.emit(_filter)
	_selected_id = id
	item_selected.emit(_selected_id)
	_refresh()


func open_panel() -> void:
	visible = true
	opened.emit()


func close_panel() -> void:
	visible = false
	closed.emit()
	if _overlay_host != null and is_instance_valid(_overlay_host):
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_panel()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "MochilaDim"
	dim.color = ThemeKit.dim_color()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	_shell = PanelContainer.new()
	_shell.name = "MochilaShell"
	_shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shell.offset_left = 28.0
	_shell.offset_top = 56.0
	_shell.offset_right = -28.0
	_shell.offset_bottom = -16.0
	ThemeKit.style_panel(_shell)
	add_child(_shell)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_shell.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	root.add_child(_build_header())
	root.add_child(_build_abas_itens())
	_filtros = _build_filters()
	root.add_child(_filtros)

	var body := HBoxContainer.new()
	_corpo = body
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)
	var esquerda := VBoxContainer.new()
	esquerda.name = "ItensColuna"
	esquerda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esquerda.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esquerda.add_theme_constant_override("separation", 8)
	body.add_child(esquerda)
	esquerda.add_child(_build_grid_column())
	_meu_set_box = _build_meu_set()
	esquerda.add_child(_meu_set_box)
	body.add_child(_build_detail_column())
	var Equipar := preload("res://scripts/ui/mochila/meu_set_painel.gd")
	_equipar_view = Equipar.new()
	_equipar_view.visible = false
	_equipar_view.equip_pedido.connect(_on_equipar_pedido)
	root.add_child(_equipar_view)

	_status = Label.new()
	_status.name = "MochilaStatus"
	_status.text = "Estrutura base: ações emitem sinais, sem lógica de systems."
	ThemeKit.style_label(_status, false, true)
	_status.add_theme_font_size_override("font_size", ThemeKit.FONT_MIN)
	root.add_child(_status)
	var TooltipScene := preload("res://scenes/ui/TooltipComparacao.tscn")
	_tooltip = TooltipScene.instantiate() as Control
	add_child(_tooltip)


func _build_header() -> Control:
	var header := HBoxContainer.new()
	header.name = "MochilaHeader"
	header.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.name = "Title"
	title.text = "Mochila"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_label(title, true)
	header.add_child(title)
	_count_label = Label.new()
	_count_label.name = "CountLabel"
	_count_label.text = "0 itens"
	ThemeKit.style_label(_count_label, false, true)
	header.add_child(_count_label)
	_close_btn = Button.new()
	_close_btn.name = "CloseBtn"
	_close_btn.text = "Fechar"
	_close_btn.custom_minimum_size = Vector2(96, 36)
	ThemeKit.style_button(_close_btn)
	_close_btn.pressed.connect(close_panel)
	header.add_child(_close_btn)
	return header


func mostrar_aba(aba: String) -> void:
	if aba == "meu_set" or aba == "itens":
		_aba_itens = "meu_set"
	elif aba == "equipar":
		_aba_itens = "equipar"
	else:
		_aba_itens = "bag"
	_aplicar_aba_itens()


func aba_itens() -> String:
	return _aba_itens


func _build_abas_itens() -> Control:
	var row := HBoxContainer.new()
	row.name = "ItensTabs"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for spec in [["meu_set", "Meu Set"], ["bag", "Bag"], ["equipar", "Equipar"]]:
		var btn := Button.new()
		btn.name = "AbaItens_%s" % str(spec[0])
		btn.text = str(spec[1])
		btn.custom_minimum_size = Vector2(120, 32)
		ThemeKit.style_button(btn)
		btn.pressed.connect(mostrar_aba.bind(str(spec[0])))
		row.add_child(btn)
		_aba_botoes[str(spec[0])] = btn
	return row


func _build_meu_set() -> Control:
	var box := PanelContainer.new()
	box.name = "MeuSetEquipamentos"
	box.visible = false
	box.custom_minimum_size = Vector2(0, 108)
	ThemeKit.style_inner(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	var titulo := Label.new()
	titulo.name = "MeuSetTitulo"
	titulo.text = "EQUIPAMENTOS"
	ThemeKit.style_label(titulo, true)
	col.add_child(titulo)
	var grade := GridContainer.new()
	grade.name = "MeuSetGrade"
	grade.columns = 8
	grade.add_theme_constant_override("h_separation", 6)
	grade.add_theme_constant_override("v_separation", 6)
	col.add_child(grade)
	return box


func _aplicar_aba_itens() -> void:
	for id in _aba_botoes.keys():
		var btn := _aba_botoes[id] as Button
		if btn != null:
			ThemeKit.style_button(btn, str(id) == _aba_itens)
	var no_equipar := _aba_itens == "equipar"
	if _meu_set_box != null:
		_meu_set_box.visible = _aba_itens == "meu_set"
		_preencher_meu_set()
	if _equipar_view != null:
		_equipar_view.visible = no_equipar
		if no_equipar and _equipar_view.has_method("definir"):
			_equipar_view.call("definir", _items, _classe_atual())
	if _corpo != null:
		_corpo.visible = not no_equipar
	if _filtros != null:
		_filtros.visible = not no_equipar
	if _status != null:
		var altura := get_viewport().get_visible_rect().size.y if get_viewport() != null else 720.0
		_status.visible = not no_equipar and altura >= 640.0
	if _close_btn != null:
		_close_btn.text = "Fechar"
	var caption := find_child("GridCaption", true, false) as Label
	if caption != null:
		caption.text = "ITENS" if _aba_itens == "bag" else "MEU SET"
	if _aba_itens == "meu_set":
		set_filter(Model.FILTER_EQUIPAMENTO)
	elif _filter == Model.FILTER_EQUIPAMENTO:
		set_filter(Model.FILTER_TODOS)
	_refresh_title()


func _refresh_title() -> void:
	var title := find_child("Title", true, false) as Label
	if title == null:
		return
	if _aba_itens == "bag":
		title.text = "Bag"
	elif _aba_itens == "equipar":
		title.text = "Equipar"
	else:
		title.text = "Meu Set"


func _preencher_meu_set() -> void:
	if _meu_set_box == null:
		return
	var grade := _meu_set_box.find_child("MeuSetGrade", true, false) as GridContainer
	if grade == null:
		return
	for child in grade.get_children():
		grade.remove_child(child)
		child.queue_free()
	var escolhidos: Array[Dictionary] = []
	for item in _items:
		if bool(item.get("equipado", false)):
			escolhidos.append(item)
	if escolhidos.is_empty():
		for item in _items:
			if Model.is_equipment(item):
				escolhidos.append(item)
	for item in escolhidos:
		var slot := SLOT_SCENE.instantiate() as MochilaSlot
		grade.add_child(slot)
		slot.setup_item(item, str(item.get("uid", "")) == _selected_id)
		slot.slot_pressed.connect(_on_slot_pressed)
		slot.slot_hovered.connect(_on_slot_hovered)
		slot.slot_unhovered.connect(_on_slot_unhovered)


func _build_filters() -> Control:
	var row := HBoxContainer.new()
	row.name = "FilterTabs"
	row.add_theme_constant_override("separation", 8)
	for ft in Model.FILTERS:
		var key := str(ft[0])
		var btn := Button.new()
		btn.name = "Filter_%s" % key
		btn.text = str(ft[1])
		btn.custom_minimum_size = Vector2(132, 34)
		btn.pressed.connect(_on_filter_pressed.bind(key))
		row.add_child(btn)
		_filter_buttons[key] = btn
	_highlight_filters()
	return row


func _build_grid_column() -> Control:
	var col := VBoxContainer.new()
	col.name = "GridColumn"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.15
	col.add_theme_constant_override("separation", 6)

	var caption := Label.new()
	caption.name = "GridCaption"
	caption.text = "ITENS"
	ThemeKit.style_label(caption, true)
	caption.add_theme_font_size_override("font_size", 18)
	col.add_child(caption)

	var frame := PanelContainer.new()
	frame.name = "GridFrame"
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeKit.style_inner(frame)
	col.add_child(frame)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	frame.add_child(inner)

	_scroll = ScrollContainer.new()
	_scroll.name = "ItemScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(_scroll)

	_grid = GridContainer.new()
	_grid.name = "ItemGrid"
	_grid.columns = ThemeKit.GRID_COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_grid)

	_empty_hint = Label.new()
	_empty_hint.name = "EmptyHint"
	_empty_hint.text = "Nenhum item neste filtro."
	_empty_hint.visible = false
	ThemeKit.style_label(_empty_hint, false, true)
	inner.add_child(_empty_hint)
	return col


func _build_detail_column() -> Control:
	var col := VBoxContainer.new()
	col.name = "DetailColumn"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(240, 0)
	col.add_theme_constant_override("separation", 6)

	var caption := Label.new()
	caption.name = "DetailCaption"
	caption.text = "DETALHES"
	ThemeKit.style_label(caption, true)
	caption.add_theme_font_size_override("font_size", 18)
	col.add_child(caption)

	var frame := PanelContainer.new()
	frame.name = "DetailFrame"
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeKit.style_inner(frame)
	col.add_child(frame)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	frame.add_child(inner)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	inner.add_child(head)

	var icon_wrap := Control.new()
	icon_wrap.custom_minimum_size = Vector2(64, 64)
	head.add_child(icon_wrap)
	_detail_fill = ColorRect.new()
	_detail_fill.name = "DetailFill"
	_detail_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_fill.color = Color(0.10, 0.11, 0.15, 0.70)
	icon_wrap.add_child(_detail_fill)
	_detail_icon = TextureRect.new()
	_detail_icon.name = "DetailIcon"
	_detail_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_icon.visible = false
	icon_wrap.add_child(_detail_icon)
	_detail_glyph = Label.new()
	_detail_glyph.name = "DetailGlyph"
	_detail_glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail_glyph.add_theme_font_size_override("font_size", 28)
	_detail_glyph.add_theme_color_override("font_color", ThemeKit.TEXT)
	icon_wrap.add_child(_detail_glyph)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	_detail_name = Label.new()
	_detail_name.name = "DetailName"
	_detail_name.text = "Nenhum item selecionado"
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_detail_name, true)
	_detail_name.add_theme_font_size_override("font_size", 20)
	titles.add_child(_detail_name)
	_detail_meta = Label.new()
	_detail_meta.name = "DetailMeta"
	_detail_meta.text = "Selecione um slot ocupado na grade."
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_detail_meta, false, true)
	titles.add_child(_detail_meta)

	_detail_stats = RichTextLabel.new()
	_detail_stats.name = "DetailStats"
	_detail_stats.bbcode_enabled = true
	_detail_stats.fit_content = false
	_detail_stats.scroll_active = true
	_detail_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_stats.custom_minimum_size = Vector2(0, 96)
	inner.add_child(_detail_stats)

	var actions := VBoxContainer.new()
	actions.name = "ActionBar"
	actions.add_theme_constant_override("separation", 6)
	inner.add_child(actions)
	_equip_btn = _make_action_button("EquipBtn", "Equipar", "gold")
	_unequip_btn = _make_action_button("UnequipBtn", "Desequipar", "normal")
	_break_btn = _make_action_button("BreakBtn", "Quebrar", "danger")
	_equip_btn.pressed.connect(_on_equip_pressed)
	_unequip_btn.pressed.connect(_on_unequip_pressed)
	_break_btn.pressed.connect(_on_break_pressed)
	actions.add_child(_equip_btn)
	actions.add_child(_unequip_btn)
	actions.add_child(_break_btn)
	return col


func _make_action_button(node_name: String, caption: String, kind: String) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = caption
	btn.custom_minimum_size = Vector2(0, 32)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_button(btn, false, kind)
	btn.disabled = true
	return btn


func _refresh() -> void:
	_rebuild_grid()
	_update_detail()
	_update_actions()
	_highlight_filters()
	_update_count()


func _rebuild_grid() -> void:
	if _grid == null:
		return
	var scroll_keep := 0
	if _scroll != null:
		scroll_keep = _scroll.scroll_vertical
	for child in _grid.get_children():
		child.queue_free()
	_slots.clear()
	var visible_items := _filtered_items()
	if _empty_hint != null:
		_empty_hint.visible = visible_items.is_empty()
	for item in visible_items:
		_add_slot(item, str(item.get("uid", "")) == _selected_id)
	var shown := visible_items.size()
	var min_slots := ThemeKit.MIN_SLOTS
	if shown > min_slots:
		min_slots = int(ceil(float(shown) / float(ThemeKit.GRID_COLUMNS))) * ThemeKit.GRID_COLUMNS
	while shown < min_slots:
		_add_empty_slot(shown)
		shown += 1
	if _scroll != null:
		_scroll.scroll_vertical = scroll_keep


func _add_slot(item: Dictionary, is_selected: bool) -> void:
	var slot := _instantiate_slot()
	if slot == null:
		return
	slot.name = "Item_%s" % str(item.get("uid", "x"))
	slot.setup_item(item, is_selected)
	slot.slot_pressed.connect(_on_slot_pressed)
	slot.slot_hovered.connect(_on_slot_hovered)
	slot.slot_unhovered.connect(_on_slot_unhovered)
	_grid.add_child(slot)
	_slots.append(slot)


func _add_empty_slot(index: int) -> void:
	var slot := _instantiate_slot()
	if slot == null:
		return
	slot.name = "Empty_%d" % index
	slot.setup_empty()
	slot.slot_pressed.connect(_on_slot_pressed)
	_grid.add_child(slot)
	_slots.append(slot)


func _instantiate_slot() -> MochilaSlot:
	var node := SLOT_SCENE.instantiate()
	if node == null:
		push_warning("MochilaPanel: MochilaSlot.tscn não instanciou")
		return null
	if node is MochilaSlot:
		return node as MochilaSlot
	if node.has_method("setup_item") and node.has_method("setup_empty"):
		return node as MochilaSlot
	push_warning("MochilaPanel: o root de MochilaSlot.tscn não é MochilaSlot")
	node.queue_free()
	return null


func _on_slot_hovered(slot: MochilaSlot) -> void:
	if slot == null or not slot.occupied:
		return
	mostrar_comparacao(slot.item)


func _on_slot_unhovered(_slot: MochilaSlot) -> void:
	if _tooltip != null and _tooltip.has_method("esconder"):
		_tooltip.call("esconder")


func mostrar_comparacao(item: Dictionary, ancora: Vector2 = Vector2.INF) -> void:
	if _tooltip == null or not _tooltip.has_method("mostrar"):
		return
	var Tooltip := preload("res://scripts/ui/TooltipComparacao.gd")
	var equipado := {}
	if Model.is_equipment(item):
		equipado = Tooltip.equipado_no_slot(_items, str(item.get("slot", "")))
	var ponto := get_global_mouse_position() if ancora == Vector2.INF else ancora
	_tooltip.call("mostrar", item, equipado, ponto)


func _comparacao_bbcode(item: Dictionary) -> String:
	var Tooltip := preload("res://scripts/ui/TooltipComparacao.gd")
	var equipado: Dictionary = Tooltip.equipado_no_slot(_items, str(item.get("slot", "")))
	return Tooltip.bbcode(item, equipado)


func _on_slot_pressed(slot: MochilaSlot) -> void:
	if slot == null or not slot.occupied:
		_clear_selection()
		return
	_selected_id = slot.item_id
	item_selected.emit(_selected_id)
	for s in _slots:
		s.set_selected(s == slot)
	_update_detail()
	_update_actions()


func _clear_selection() -> void:
	_selected_id = ""
	for s in _slots:
		s.set_selected(false)
	_update_detail()
	_update_actions()


func _update_detail() -> void:
	var item := _find_item(_selected_id)
	if item.is_empty():
		_detail_name.text = "Nenhum item selecionado"
		_detail_meta.text = "Selecione um slot ocupado na grade."
		_detail_glyph.text = ""
		_detail_glyph.visible = true
		_detail_icon.texture = null
		_detail_icon.visible = false
		_detail_fill.visible = true
		_detail_fill.color = Color(0.10, 0.11, 0.15, 0.70)
		_detail_stats.text = "[color=#c8c2b0]Os atributos, a raridade e o estado de equipamento aparecem aqui.[/color]"
		return
	_detail_name.text = Model.display_name(item)
	_detail_name.add_theme_color_override("font_color", Model.rarity_color(item))
	var meta := "%s · %s" % [Model.rarity_label(item), Model.category_label(item)]
	if Model.is_equipment(item):
		meta += " · %s" % Model.slot_label(item)
		if int(item.get("forge", 0)) > 0:
			meta += " · Forja +%d" % int(item.get("forge", 0))
	if bool(item.get("equipado", false)):
		meta += " · Equipado"
	_detail_meta.text = meta
	var tex := Model.texture_for(item)
	if tex != null:
		_detail_icon.texture = tex
		_detail_icon.visible = true
		_detail_glyph.visible = false
		_detail_fill.visible = false
	else:
		_detail_icon.texture = null
		_detail_icon.visible = false
		_detail_glyph.visible = true
		_detail_glyph.text = Model.glyph(item)
		_detail_fill.visible = true
		_detail_fill.color = Model.fill_color(item)
		_detail_fill.color.a = 0.90
	_detail_stats.text = _detail_bbcode(item)
	if Model.is_equipment(item):
		_detail_stats.text += "\n" + _comparacao_bbcode(item)


func _detail_bbcode(item: Dictionary) -> String:
	var lines: PackedStringArray = []
	var stats := Model.format_stats(item)
	if stats.is_empty():
		lines.append("[color=#c8c2b0]Sem atributos listados.[/color]")
	else:
		for line in stats:
			lines.append(line)
	if Model.is_equipment(item):
		var sockets := int(item.get("sockets", 0))
		var gems: Variant = item.get("gems", [])
		var filled := 0
		if gems is Array:
			filled = (gems as Array).size()
		if sockets <= 0:
			lines.append("Soquetes: nenhum")
		else:
			lines.append("Soquetes: %d/%d ocupados" % [filled, sockets])
	if int(item.get("quantidade", 1)) > 1:
		lines.append("Quantidade: %d" % int(item.get("quantidade", 1)))
	var desc := str(item.get("descricao", ""))
	if desc != "":
		lines.append("")
		lines.append("[color=#c8c2b0]%s[/color]" % desc)
	lines.append("")
	lines.append("[color=#9a9488]Ações abaixo são placeholders: só emitem sinais.[/color]")
	return "\n".join(lines)


func _update_actions() -> void:
	var item := _find_item(_selected_id)
	var has_item := not item.is_empty()
	var is_eq := has_item and Model.is_equipment(item)
	var equipped := has_item and bool(item.get("equipado", false))
	if _equip_btn != null:
		_equip_btn.disabled = not (is_eq and not equipped)
	if _unequip_btn != null:
		_unequip_btn.disabled = not (is_eq and equipped)
	if _break_btn != null:
		_break_btn.disabled = not has_item


func _update_count() -> void:
	if _count_label == null:
		return
	var visible_n := _filtered_items().size()
	var total := _items.size()
	if _filter == Model.FILTER_TODOS:
		_count_label.text = "%d itens" % total
	else:
		_count_label.text = "%d / %d itens" % [visible_n, total]


func _highlight_filters() -> void:
	for key in _filter_buttons:
		var btn: Button = _filter_buttons[key]
		ThemeKit.style_button(btn, str(key) == _filter)


func _on_filter_pressed(filter_id: String) -> void:
	set_filter(filter_id)


func _classe_atual() -> String:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return "warrior"
	var sd: Variant = save.get("save_data")
	if sd is Dictionary:
		return str((sd as Dictionary).get("classe", "warrior")).to_lower()
	return "warrior"


func _on_equipar_pedido(item_id: String) -> void:
	_selected_id = item_id
	item_equip_requested.emit(item_id)
	_flash_status("Pedido: equipar %s" % item_id)


func _on_equip_pressed() -> void:
	if _selected_id == "":
		return
	item_equip_requested.emit(_selected_id)
	_flash_status("Pedido: equipar %s" % _selected_id)


func _on_unequip_pressed() -> void:
	if _selected_id == "":
		return
	item_unequip_requested.emit(_selected_id)
	_flash_status("Pedido: desequipar %s" % _selected_id)


func _on_break_pressed() -> void:
	if _selected_id == "":
		return
	item_break_requested.emit(_selected_id)
	_flash_status("Pedido: quebrar %s" % _selected_id)


func _flash_status(text: String) -> void:
	if _status != null:
		_status.text = text


func _filtered_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in _items:
		if Model.matches_filter(item, _filter):
			out.append(item)
	return out


func _find_item(id: String) -> Dictionary:
	if id == "":
		return {}
	for item in _items:
		if str(item.get("uid", "")) == id:
			return item
	return {}


func _is_known_filter(filter_id: String) -> bool:
	for ft in Model.FILTERS:
		if str(ft[0]) == filter_id:
			return true
	return false
