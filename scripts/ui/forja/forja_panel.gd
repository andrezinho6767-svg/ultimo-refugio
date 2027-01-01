class_name ForjaPanel
extends Control
## Painel visual da Forja: Aprimorar, Gemas, Bênção, Qualidade/Polimento e Refino.
## Só desenha e emite sinais. Custo, chance e save ficam para a ligação posterior.

signal action_requested(section: String, action: String)
signal section_changed(section: String)
signal closed
signal close_requested
signal opened
signal target_slot_pressed
signal input_slot_pressed(slot_id: String)
signal gem_chosen(gem_id: String, grade: int)
signal refine_attr_chosen(attr_id: String)
signal open_workshop_requested

const ThemeKit := preload("res://scripts/ui/forja/forja_theme.gd")
const Catalog := preload("res://scripts/ui/forja/forja_catalog.gd")
const Icons := preload("res://scripts/ui/forja/forja_icons.gd")
const SlotScene := preload("res://scenes/ui/forja/ForjaSlot.tscn")

var _overlay_host: Node = null
var _section: String = "aprimorar"
var _target_item: Dictionary = {}
var _material_counts: Dictionary = {}
var _input_slots: Dictionary = {}
var _action_enabled: Dictionary = {}
var _selected_gem: String = "dragao"
var _selected_gem_grade: int = 0
var _selected_refine: String = "atk"
var _built: bool = false
var _origem: String = "ferreiro"
var _roda: Control
var _compose_alvo: int = 13

var _title: Label
var _hint: Label
var _status: Label
var _item_name: Label
var _item_meta: Label
var _action_title: Label
var _detail: RichTextLabel
var _target_slot: ForjaSlot
var _tab_buttons: Dictionary = {}
var _section_pages: Dictionary = {}
var _count_labels: Dictionary = {}
var _action_buttons: Dictionary = {}
var _section_slots: Dictionary = {}
var _gem_buttons: Dictionary = {}
var _refine_buttons: Dictionary = {}


func _ready() -> void:
	name = "ForjaPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	theme = ThemeKit.shared_theme()
	_ensure_built()
	if _material_counts.is_empty():
		_material_counts = Catalog.placeholder_counts()
	if _target_item.is_empty():
		_target_item = Catalog.placeholder_item()
	_refresh()
	open(_section)


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func definir_origem(origem: String) -> void:
	## Ferreiro abre a Forja normal. Forja Espiritual abre a roda Compose / Evolução / Refino.
	_ensure_built()
	var espiritual := origem == "espiritual" or origem == "forja_espiritual"
	_origem = "espiritual" if espiritual else "ferreiro"
	if _title != null:
		_title.text = "Forja Espiritual" if espiritual else "Ferreiro"
	_aplicar_modo()
	if espiritual:
		set_section("compose")
	elif str(_section) in Catalog.SECOES_ESPIRITUAL and _section != "refino":
		set_section("aprimorar")


func open(section: String = "") -> void:
	_ensure_built()
	visible = true
	if section != "":
		set_section(section)
	else:
		_refresh()
	opened.emit()


func close() -> void:
	close_requested.emit()
	visible = false
	closed.emit()


func fechar() -> void:
	close()


func set_section(section: String) -> void:
	_ensure_built()
	var next := section if Catalog.is_section(section) else "aprimorar"
	var changed := next != _section
	_section = next
	_show_section_page()
	_refresh_tabs()
	_refresh_section_copy()
	_refresh_detail()
	_refresh_actions()
	if changed:
		section_changed.emit(_section)


func get_section() -> String:
	return _section


func set_target_item(item: Dictionary) -> void:
	_target_item = item.duplicate(true) if item != null else {}
	_refresh_target()
	_refresh_inputs()
	_refresh_detail()
	_refresh_refine_selection()


func clear_target_item() -> void:
	_target_item = {}
	_refresh_target()
	_refresh_inputs()
	_refresh_detail()
	_refresh_refine_selection()


func get_target_item() -> Dictionary:
	return _target_item.duplicate(true)


func set_material_counts(counts: Dictionary) -> void:
	_material_counts = counts.duplicate(true) if counts != null else {}
	_refresh_counts()
	_refresh_inputs()
	_refresh_detail()


func get_material_counts() -> Dictionary:
	return _material_counts.duplicate(true)


func set_input_slot(slot_id: String, data: Dictionary) -> void:
	_input_slots[slot_id] = data.duplicate(true)
	_refresh_inputs()


func clear_input_slot(slot_id: String) -> void:
	_input_slots.erase(slot_id)
	_refresh_inputs()


func set_status(text: String, ok: bool = true) -> void:
	_ensure_built()
	if _status == null:
		return
	_status.text = text
	_status.add_theme_color_override("font_color", ThemeKit.OK if ok else ThemeKit.WARN)


func set_action_enabled(section: String, action: String, enabled: bool) -> void:
	_action_enabled["%s:%s" % [section, action]] = enabled
	_refresh_actions()


func get_selected_gem() -> Dictionary:
	return {"id": _selected_gem, "grade": _selected_gem_grade}


func get_selected_refine_attr() -> String:
	return _selected_refine


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE:
			close()
			_mark_handled()
			return
		if key.keycode == KEY_LEFT:
			_cycle_section(-1)
			_mark_handled()
			return
		if key.keycode == KEY_RIGHT:
			_cycle_section(1)
			_mark_handled()
			return
		var index := _section_index_from_key(key.keycode)
		if index >= 0:
			set_section(str(Catalog.SECTIONS[index].get("id", "aprimorar")))
			_mark_handled()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = ThemeKit.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "ForjaShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 28
	shell.offset_top = 56
	shell.offset_right = -28
	shell.offset_bottom = -16
	ThemeKit.style_panel(shell)
	add_child(shell)

	var root := VBoxContainer.new()
	root.name = "Root"
	root.add_theme_constant_override("separation", 10)
	shell.add_child(root)

	root.add_child(_build_header())
	root.add_child(_build_material_bar())
	root.add_child(_build_roda_espiritual())
	root.add_child(_build_tabs())
	root.add_child(_build_body())

	_status = Label.new()
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false, true)
	_status.text = "Escolha o item e a seção. Compose, Evolução e Refino usam o inventário atual."
	root.add_child(_status)


func _build_header() -> HBoxContainer:
	var head := HBoxContainer.new()
	head.name = "Header"
	head.add_theme_constant_override("separation", 10)
	_title = Label.new()
	_title.name = "Title"
	_title.text = "Forja"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_label(_title, true)
	head.add_child(_title)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_hint, false, true)
	head.add_child(_hint)
	var close_btn := Button.new()
	close_btn.name = "CloseBtn"
	close_btn.text = "Fechar"
	close_btn.custom_minimum_size = Vector2(110, 36)
	close_btn.pressed.connect(close)
	ThemeKit.style_action(close_btn, false)
	head.add_child(close_btn)
	return head


func _build_material_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "MaterialBar"
	bar.add_theme_constant_override("separation", 6)
	for row in Catalog.HEADER_MATERIALS:
		var mat_id := str(row.get("id", ""))
		var chip := PanelContainer.new()
		chip.name = "Count_%s" % mat_id
		chip.add_theme_stylebox_override("panel", ThemeKit.chip_box())
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		chip.add_child(line)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(22, 22)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = Icons.texture(mat_id)
		line.add_child(icon)
		var lab := Label.new()
		lab.name = "Value"
		ThemeKit.style_label(lab, false)
		lab.add_theme_font_size_override("font_size", 13)
		line.add_child(lab)
		_count_labels[mat_id] = lab
		bar.add_child(chip)
	return bar


func _build_tabs() -> HBoxContainer:
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 6)
	for row in Catalog.SECTIONS:
		var section_id := str(row.get("id", ""))
		var btn := Button.new()
		btn.name = "Tab_%s" % section_id
		btn.text = str(row.get("label", section_id))
		btn.icon = Icons.texture(str(row.get("icon", section_id)))
		btn.expand_icon = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.pressed.connect(set_section.bind(section_id))
		tabs.add_child(btn)
		_tab_buttons[section_id] = btn
	return tabs


func _build_body() -> HBoxContainer:
	var body := HBoxContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	body.add_child(_build_target_column())
	body.add_child(_build_section_host())
	body.add_child(_build_action_column())
	return body


func _build_target_column() -> PanelContainer:
	var col := PanelContainer.new()
	col.name = "TargetColumn"
	col.custom_minimum_size = Vector2(230, 0)
	ThemeKit.style_inner(col)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	col.add_child(box)
	var caption := Label.new()
	caption.text = "Item alvo"
	ThemeKit.style_label(caption, true)
	caption.add_theme_font_size_override("font_size", 18)
	box.add_child(caption)
	_target_slot = _make_slot("TargetSlot", "target")
	_target_slot.custom_minimum_size = Vector2(120, 132)
	_target_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_target_slot)
	_item_name = Label.new()
	_item_name.name = "ItemName"
	_item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_item_name, true)
	_item_name.add_theme_font_size_override("font_size", 16)
	box.add_child(_item_name)
	_item_meta = Label.new()
	_item_meta.name = "ItemMeta"
	_item_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_item_meta, false, true)
	box.add_child(_item_meta)
	var pick := Button.new()
	pick.name = "PickItemBtn"
	pick.text = "Escolher item"
	pick.pressed.connect(_on_pick_item)
	ThemeKit.style_action(pick, false)
	box.add_child(pick)
	return col


func _build_section_host() -> PanelContainer:
	var host := PanelContainer.new()
	host.name = "SectionHost"
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_inner(host)
	var stack := Control.new()
	stack.name = "SectionStack"
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.add_child(stack)
	_section_pages["aprimorar"] = _page_aprimorar()
	_section_pages["gemas"] = _page_gemas()
	_section_pages["bencao"] = _page_bencao()
	_section_pages["qualidade"] = _page_qualidade()
	_section_pages["refino"] = _page_refino()
	_section_pages["compose"] = _page_compose()
	_section_pages["evolucao"] = _page_evolucao()
	for section_id in _section_pages:
		var page: Control = _section_pages[section_id]
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		stack.add_child(page)
	return host


func _build_action_column() -> PanelContainer:
	var col := PanelContainer.new()
	col.name = "ActionColumn"
	col.custom_minimum_size = Vector2(250, 0)
	ThemeKit.style_inner(col)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	col.add_child(box)
	_action_title = Label.new()
	_action_title.name = "ActionTitle"
	_action_title.text = "Ação"
	ThemeKit.style_label(_action_title, true)
	_action_title.add_theme_font_size_override("font_size", 18)
	box.add_child(_action_title)
	_detail = RichTextLabel.new()
	_detail.name = "Detail"
	_detail.bbcode_enabled = true
	_detail.fit_content = false
	_detail.scroll_active = true
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.custom_minimum_size = Vector2(0, 180)
	box.add_child(_detail)
	box.add_child(_action_group("aprimorar", [
		{"id": "aprimorar", "label": "Aprimorar (+)", "primary": true},
		{"id": "fundir_pedras", "label": "Fundir pedras", "primary": false},
	]))
	box.add_child(_action_group("gemas", [
		{"id": "abrir_soquete", "label": "Abrir soquete", "primary": false},
		{"id": "encaixar_gema", "label": "Encaixar gema", "primary": true},
		{"id": "remover_gema", "label": "Remover gema", "primary": false},
	]))
	box.add_child(_action_group("bencao", [
		{"id": "abencoar", "label": "Abençoar", "primary": true},
	]))
	box.add_child(_action_group("qualidade", [
		{"id": "polir", "label": "Polir qualidade", "primary": true},
	]))
	box.add_child(_action_group("refino", [
		{"id": "refinar", "label": "Refinar atributo", "primary": true},
	]))
	box.add_child(_action_group("compose", [
		{"id": "compose", "label": "Compose", "primary": true},
	]))
	box.add_child(_action_group("evolucao", [
		{"id": "evoluir_raridade", "label": "Evoluir raridade", "primary": true},
		{"id": "evoluir_estrela", "label": "Evoluir estrela", "primary": false},
	]))
	var estrela := _action_buttons.get("evolucao:evoluir_estrela") as Button
	if estrela != null:
		estrela.tooltip_text = "Evolução por estrelas ainda não tem sistema ligado."
	set_action_enabled("evolucao", "evoluir_estrela", false)
	return col


func _action_group(section_id: String, actions: Array) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.name = "Actions_%s" % section_id
	group.add_theme_constant_override("separation", 6)
	for row in actions:
		var action_id := str(row.get("id", ""))
		var btn := Button.new()
		btn.name = "Action_%s_%s" % [section_id, action_id]
		btn.text = str(row.get("label", action_id))
		btn.custom_minimum_size = Vector2(0, 40)
		btn.pressed.connect(_emit_action.bind(section_id, action_id))
		ThemeKit.style_action(btn, bool(row.get("primary", false)))
		group.add_child(btn)
		_action_buttons["%s:%s" % [section_id, action_id]] = btn
	return group


func _page_aprimorar() -> VBoxContainer:
	var page := _page_root("aprimorar", "Aprimorar (+)")
	page.add_child(_section_label("Pedra do próximo nível e ouro. Placeholder visual."))
	var slots := _slot_row("AprimorarSlots")
	slots.add_child(_named_slot("aprimorar", "pedra", "Pedra"))
	slots.add_child(_named_slot("aprimorar", "pedra_extra", "Pedra extra"))
	page.add_child(slots)
	page.add_child(_section_label("A pedra extra aparece no +0 → +1, quando o mapa pede 2 Pedras +1."))
	var stones := HBoxContainer.new()
	stones.name = "StoneStrip"
	stones.add_theme_constant_override("separation", 4)
	for lv in range(1, 13):
		var chip := Button.new()
		chip.name = "Stone_%d" % lv
		chip.text = "+%d" % lv
		chip.icon = Icons.stone_texture(lv)
		chip.expand_icon = true
		chip.custom_minimum_size = Vector2(52, 36)
		chip.pressed.connect(_on_stone_preview.bind(lv))
		ThemeKit.style_action(chip, false)
		stones.add_child(chip)
	page.add_child(stones)
	return page


func _page_gemas() -> VBoxContainer:
	var page := _page_root("gemas", "Gemas")
	page.add_child(_section_label("Encaixe no item. A Oficina continua com a fusão e a compra de gemas."))
	var sockets := _slot_row("GemSocketSlots")
	sockets.add_child(_named_slot("gemas", "soquete_1", "Soquete 1"))
	sockets.add_child(_named_slot("gemas", "soquete_2", "Soquete 2"))
	sockets.add_child(_named_slot("gemas", "gema", "Gema"))
	page.add_child(sockets)
	var tools := _slot_row("GemToolSlots")
	tools.add_child(_named_slot("gemas", "perola", "Pérola"))
	tools.add_child(_named_slot("gemas", "broca", "Broca"))
	page.add_child(tools)
	var grid := GridContainer.new()
	grid.name = "GemPicker"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for gem in Catalog.GEMS:
		var gem_id := str(gem.get("id", ""))
		for grade in [0, 1, 2]:
			var btn := Button.new()
			btn.name = "Gem_%s_%d" % [gem_id, grade]
			btn.text = "%s %s" % [str(gem.get("nome", gem_id)), ["I", "II", "III"][grade]]
			btn.icon = Icons.gem_texture(gem_id, grade)
			btn.expand_icon = true
			btn.custom_minimum_size = Vector2(0, 34)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.pressed.connect(_on_gem_chosen.bind(gem_id, grade))
			grid.add_child(btn)
			_gem_buttons["%s:%d" % [gem_id, grade]] = btn
	page.add_child(grid)
	var oficina := Button.new()
	oficina.name = "AbrirOficina"
	oficina.text = "Abrir Oficina"
	oficina.custom_minimum_size = Vector2(160, 34)
	oficina.pressed.connect(func() -> void: open_workshop_requested.emit())
	ThemeKit.style_action(oficina, false)
	page.add_child(oficina)
	return page


func _page_bencao() -> VBoxContainer:
	var page := _page_root("bencao", "Bênção")
	page.add_child(_section_label("Níveis 0 a 4. Cada nível usa Selo Sagrado e ouro."))
	var pips := HBoxContainer.new()
	pips.name = "BencaoPips"
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	pips.add_theme_constant_override("separation", 8)
	for lv in range(0, 5):
		var pip := Label.new()
		pip.name = "Bencao_%d" % lv
		pip.text = str(lv)
		pip.custom_minimum_size = Vector2(36, 36)
		pip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ThemeKit.style_label(pip, true)
		pips.add_child(pip)
	page.add_child(pips)
	var slots := _slot_row("BencaoSlots")
	slots.add_child(_named_slot("bencao", "selo", "Selo"))
	page.add_child(slots)
	return page


func _page_qualidade() -> VBoxContainer:
	var page := _page_root("qualidade", "Qualidade/Polimento")
	page.add_child(_section_label("Polimento sobe a qualidade. Custo visual: Jade e Fragmento Espiritual."))
	var slots := _slot_row("QualidadeSlots")
	slots.add_child(_named_slot("qualidade", "jade", "Jade"))
	slots.add_child(_named_slot("qualidade", "frag", "Fragmento"))
	page.add_child(slots)
	var names := Label.new()
	names.name = "QualidadeNomes"
	names.text = "Bronze → Prata → Ouro → Platina → Diamante → Supremo"
	names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(names, false, true)
	page.add_child(names)
	return page


func _page_refino() -> VBoxContainer:
	var page := _page_root("refino", "Refino")
	page.add_child(_section_label("Quatro atributos espirituais. Escolha um e peça o refino."))
	var grid := GridContainer.new()
	grid.name = "RefineGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for attr in Catalog.REFINE_ATTRS:
		var attr_id := str(attr.get("id", ""))
		var btn := Button.new()
		btn.name = "Refine_%s" % attr_id
		btn.text = "%s\n%s" % [str(attr.get("nome", attr_id)), str(attr.get("stat", ""))]
		btn.custom_minimum_size = Vector2(0, 64)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_refine_chosen.bind(attr_id))
		grid.add_child(btn)
		_refine_buttons[attr_id] = btn
	page.add_child(grid)
	var slots := _slot_row("RefinoSlots")
	slots.add_child(_named_slot("refino", "frag", "Fragmento"))
	slots.add_child(_named_slot("refino", "essencia", "Essência"))
	page.add_child(slots)
	return page


func _build_roda_espiritual() -> Control:
	_roda = Control.new()
	_roda.name = "RodaEspiritual"
	_roda.custom_minimum_size = Vector2(0, 148)
	_roda.visible = false
	var centros := {"compose": 0.50, "refino": 0.22, "evolucao": 0.78}
	for section_id in Catalog.SECOES_ESPIRITUAL:
		var btn := Button.new()
		btn.name = "Roda_%s" % section_id
		btn.text = str(Catalog.section_of(section_id).get("label", section_id))
		btn.icon = Icons.texture(section_id)
		btn.expand_icon = true
		btn.custom_minimum_size = Vector2(168, 58)
		btn.anchor_left = float(centros.get(section_id, 0.5))
		btn.anchor_right = btn.anchor_left
		btn.offset_left = -84
		btn.offset_right = 84
		btn.offset_top = 6 if section_id == "compose" else 82
		btn.offset_bottom = btn.offset_top + 58
		btn.pressed.connect(set_section.bind(section_id))
		_roda.add_child(btn)
	return _roda


func _aplicar_modo() -> void:
	var espiritual := _origem == "espiritual"
	if _roda != null:
		_roda.visible = espiritual
	var tabs := find_child("Tabs", true, false) as CanvasItem
	if tabs != null:
		tabs.visible = not espiritual
	for section_id in _tab_buttons:
		var btn := _tab_buttons[section_id] as CanvasItem
		if btn == null:
			continue
		if espiritual:
			btn.visible = false
		else:
			btn.visible = str(section_id) in Catalog.SECOES_FERREIRO
		if _roda != null:
			var roda_btn := _roda.find_child("Roda_%s" % section_id, true, false) as Button
			if roda_btn != null:
				ThemeKit.style_tab(roda_btn, str(section_id) == _section)


func _page_compose() -> VBoxContainer:
	var page := _page_root("compose", "Compose")
	page.add_child(_section_label("Depois do +12 o item sobe só com Pontos Espirituais. Item no máximo: +20."))
	var niveis := HBoxContainer.new()
	niveis.name = "ComposeNiveis"
	niveis.alignment = BoxContainer.ALIGNMENT_CENTER
	niveis.add_theme_constant_override("separation", 4)
	for lv in range(13, 21):
		var btn := Button.new()
		btn.name = "Compose_%d" % lv
		btn.text = "+%d" % lv
		btn.custom_minimum_size = Vector2(52, 36)
		btn.pressed.connect(_on_compose_nivel.bind(lv))
		ThemeKit.style_action(btn, lv == _compose_alvo)
		niveis.add_child(btn)
	page.add_child(niveis)
	var slots := _slot_row("ComposeSlots")
	slots.add_child(_named_slot("compose", "pontos", "Pontos"))
	page.add_child(slots)
	return page


func _page_evolucao() -> VBoxContainer:
	var page := _page_root("evolucao", "Evolução")
	page.add_child(_section_label("Raridade Divino → Celestial → Ancestral → Primordial. Estrelas até 10."))
	for row in Catalog.EVOLUCAO_RARIDADE:
		var lab := Label.new()
		lab.name = "Evo_%s" % str(row.get("para", ""))
		lab.text = "%s → %s   +%d   XP %d   Essência %d" % [
			str(row.get("de", "")), str(row.get("para", "")), int(row.get("plus", 0)), int(row.get("xp", 0)), int(row.get("essencia", 0))
		]
		ThemeKit.style_label(lab, false)
		page.add_child(lab)
	var estrelas := HBoxContainer.new()
	estrelas.name = "EvolucaoEstrelas"
	estrelas.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(1, 11):
		var pip := Label.new()
		pip.name = "Estrela_%d" % i
		pip.text = "★"
		pip.custom_minimum_size = Vector2(28, 28)
		pip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeKit.style_label(pip, i <= 3)
		estrelas.add_child(pip)
	page.add_child(estrelas)
	var slots := _slot_row("EvolucaoSlots")
	slots.add_child(_named_slot("evolucao", "essencia", "Essência"))
	slots.add_child(_named_slot("evolucao", "frag", "Fragmento"))
	page.add_child(slots)
	return page


func _on_compose_nivel(nivel: int) -> void:
	_compose_alvo = clampi(nivel, 13, 20)
	_refresh_detail()


func _page_root(section_id: String, title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = "Page_%s" % section_id
	page.add_theme_constant_override("separation", 10)
	var lab := Label.new()
	lab.name = "PageTitle"
	lab.text = title
	ThemeKit.style_label(lab, true)
	lab.add_theme_font_size_override("font_size", 20)
	page.add_child(lab)
	return page


func _section_label(text: String) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(lab, false, true)
	return lab


func _slot_row(node_name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = node_name
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	return row


func _named_slot(section_id: String, slot_id: String, caption: String) -> ForjaSlot:
	var slot := _make_slot("%s_%s" % [section_id, slot_id], "input")
	slot.slot_id = slot_id
	slot.setup_empty(caption)
	_section_slots["%s:%s" % [section_id, slot_id]] = slot
	return slot


func _make_slot(node_name: String, role: String) -> ForjaSlot:
	var slot := SlotScene.instantiate() as ForjaSlot
	slot.name = node_name
	slot.slot_role = role
	slot.slot_pressed.connect(_on_slot_pressed)
	return slot


func _refresh() -> void:
	_refresh_tabs()
	_refresh_counts()
	_refresh_target()
	_refresh_inputs()
	_refresh_detail()
	_refresh_actions()
	_refresh_section_copy()
	_show_section_page()
	_refresh_gem_selection()
	_refresh_refine_selection()


func _refresh_tabs() -> void:
	for section_id in _tab_buttons:
		ThemeKit.style_tab(_tab_buttons[section_id] as Button, str(section_id) == _section)
	_aplicar_modo()


func _refresh_counts() -> void:
	for mat_id in _count_labels:
		var lab := _count_labels[mat_id] as Label
		if lab == null:
			continue
		var qty := int(_material_counts.get(mat_id, 0))
		lab.text = "%s %d" % [Catalog.material_name(str(mat_id)), qty]


func _refresh_target() -> void:
	if _target_slot == null:
		return
	if _target_item.is_empty():
		_target_slot.setup_empty("Item")
		_item_name.text = "Nenhum item"
		_item_meta.text = "Toque em Escolher item para o sistema preencher."
		return
	var plus := int(_target_item.get("forge", _target_item.get("plus", 0)))
	_target_slot.setup_filled({
		"id": str(_target_item.get("id", "item")),
		"nome": "",
		"glyph": str(_target_item.get("glyph", "It")),
		"forge": plus,
		"icon": str(_target_item.get("icon", "")),
		"texture": _target_item.get("icone", _target_item.get("texture", null)),
		"tooltip": str(_target_item.get("nome", "Item")),
	})
	_item_name.text = str(_target_item.get("nome", "Item"))
	_item_meta.text = "%s  ·  +%d\n%s  ·  Bênção %d" % [
		str(_target_item.get("raridade", "—")),
		plus,
		Catalog.quality_name(int(_target_item.get("qualidade", 0))),
		int(_target_item.get("bencao", 0)),
	]


func _refresh_inputs() -> void:
	_paint_slot("aprimorar", "pedra", _stone_payload_for_item(), "Pedra")
	_paint_slot("aprimorar", "pedra_extra", _extra_stone_payload(), "Pedra extra")
	_paint_gem_sockets()
	_paint_slot("gemas", "gema", _selected_gem_payload(), "Gema")
	_paint_slot("gemas", "perola", _mat_payload("perola", "Pérola"), "Pérola")
	_paint_slot("gemas", "broca", _mat_payload("broca", "Broca"), "Broca")
	_paint_slot("bencao", "selo", _mat_payload("selo", "Selo"), "Selo")
	_paint_slot("qualidade", "jade", _mat_payload("jade", "Jade"), "Jade")
	_paint_slot("qualidade", "frag", _mat_payload("frag", "Fragmento"), "Fragmento")
	_paint_slot("refino", "frag", _mat_payload("frag", "Fragmento"), "Fragmento")
	_paint_slot("refino", "essencia", _mat_payload("essencia", "Essência"), "Essência")
	_refresh_blessing_pips()
	_refresh_stone_strip()


func _paint_slot(section_id: String, slot_id: String, fallback: Dictionary, empty_caption: String) -> void:
	var slot := _section_slots.get("%s:%s" % [section_id, slot_id], null) as ForjaSlot
	if slot == null:
		return
	var override: Variant = _input_slots.get(slot_id, null)
	if override is Dictionary and not (override as Dictionary).is_empty():
		slot.setup_filled(override as Dictionary)
		return
	if fallback.is_empty():
		slot.setup_empty(empty_caption)
		return
	slot.setup_filled(fallback)


func _paint_gem_sockets() -> void:
	var sockets := int(_target_item.get("sockets", 0))
	var gems: Array = _target_item.get("gems", []) if _target_item.get("gems", []) is Array else []
	for i in [1, 2]:
		var slot := _section_slots.get("gemas:soquete_%d" % i, null) as ForjaSlot
		if slot == null:
			continue
		if i > sockets:
			slot.setup_empty("Fechado")
			continue
		if i - 1 < gems.size() and str(gems[i - 1]) != "":
			var gem_id := str(gems[i - 1])
			slot.setup_filled({
				"id": gem_id,
				"nome": _short_gem_name(gem_id),
				"icon": gem_id,
				"glyph": gem_id.substr(0, 2),
				"tooltip": Catalog.material_name(gem_id),
			})
		else:
			slot.setup_empty("Soquete %d" % i)


func _stone_payload_for_item() -> Dictionary:
	var plus := int(_target_item.get("forge", _target_item.get("plus", 0)))
	var need := clampi(plus + 1, 1, 12)
	var mat_id := "pedra_%d" % need
	return {
		"id": mat_id,
		"nome": "Pedra +%d" % need,
		"icon": mat_id,
		"qty": int(_material_counts.get(mat_id, _material_counts.get("pedra", 0) if need == 1 else 0)),
	}


func _extra_stone_payload() -> Dictionary:
	var plus := int(_target_item.get("forge", _target_item.get("plus", 0)))
	if plus > 0:
		return {}
	return {
		"id": "pedra_1",
		"nome": "Pedra +1",
		"icon": "pedra_1",
		"qty": int(_material_counts.get("pedra_1", _material_counts.get("pedra", 0))),
	}


func _selected_gem_payload() -> Dictionary:
	return {
		"id": _selected_gem,
		"nome": "%s %s" % [_short_gem_name(_selected_gem), ["I", "II", "III"][_selected_gem_grade]],
		"icon": "gema-%s-%d" % [_selected_gem, _selected_gem_grade],
		"qty": int(_material_counts.get("%s_g%d" % [_selected_gem, _selected_gem_grade], _material_counts.get(_selected_gem, 0))),
		"texture": Icons.gem_texture(_selected_gem, _selected_gem_grade),
		"tooltip": Catalog.material_name(_selected_gem),
	}


func _mat_payload(mat_id: String, caption: String) -> Dictionary:
	return {
		"id": mat_id,
		"nome": caption,
		"icon": mat_id,
		"qty": int(_material_counts.get(mat_id, 0)),
	}


func _refresh_detail() -> void:
	if _detail == null:
		return
	var lines: PackedStringArray = []
	var nome := str(_target_item.get("nome", "Nenhum item"))
	lines.append("[b]%s[/b]" % nome)
	match _section:
		"aprimorar":
			var plus := int(_target_item.get("forge", _target_item.get("plus", 0)))
			lines.append("Nível atual: +%d" % plus)
			lines.append("Próximo nível: +%d" % mini(plus + 1, 12))
			lines.append("Pedra: %s" % _stone_payload_for_item().get("nome", "Pedra"))
			lines.append("Ouro: %d" % int(_material_counts.get("ouro", 0)))
			lines.append("Chance: aguardando sistema")
		"gemas":
			lines.append("Soquetes: %d / 2" % int(_target_item.get("sockets", 0)))
			lines.append("Gema escolhida: %s" % _selected_gem_payload().get("nome", _selected_gem))
			lines.append("Pérola: %d   Broca: %d" % [int(_material_counts.get("perola", 0)), int(_material_counts.get("broca", 0))])
			lines.append("1º soquete: Pérola")
			lines.append("2º soquete: Broca")
		"bencao":
			var nivel := int(_target_item.get("bencao", 0))
			lines.append("Bênção atual: %d / 4" % nivel)
			lines.append("Selo: %d   Ouro: %d" % [int(_material_counts.get("selo", 0)), int(_material_counts.get("ouro", 0))])
			lines.append("Redução visual sobe com o nível.")
		"qualidade":
			var q := int(_target_item.get("qualidade", 0))
			lines.append("Qualidade: %s (%d)" % [Catalog.quality_name(q), q])
			lines.append("Jade: %d   Frag: %d" % [int(_material_counts.get("jade", 0)), int(_material_counts.get("frag", 0))])
			lines.append("Cada nível: +5% vida e dano (mapa).")
		"refino":
			var esp: Dictionary = _target_item.get("espiritual", {}) if _target_item.get("espiritual", {}) is Dictionary else {}
			lines.append("Atributo: %s" % _selected_refine)
			for attr in Catalog.REFINE_ATTRS:
				var attr_id := str(attr.get("id", ""))
				lines.append("%s: %d" % [str(attr.get("nome", attr_id)), int(esp.get(attr_id, 0))])
			lines.append("Frag: %d   Essência: %d   Ouro: %d" % [
				int(_material_counts.get("frag", 0)),
				int(_material_counts.get("essencia", 0)),
				int(_material_counts.get("ouro", 0)),
			])
		"compose":
			var plus := int(_target_item.get("forge", _target_item.get("plus", 0)))
			lines.append("Nível atual: +%d" % plus)
			lines.append("Alvo: +%d" % _compose_alvo)
			lines.append("Pontos: %d" % int(Catalog.COMPOSE_CUSTOS.get(_compose_alvo, 0)))
			lines.append("Pontos Espirituais: %d" % int(_material_counts.get("pontos_espirituais", _material_counts.get("esp", 0))))
		"evolucao":
			lines.append("Raridade: %s" % str(_target_item.get("raridade", "—")))
			lines.append("Estrelas: até 10, +20% atributos por estrela.")
			lines.append("Essência: %d" % int(_material_counts.get("essencia", 0)))
	_detail.text = "\n".join(lines)


func _refresh_actions() -> void:
	for key in _action_buttons:
		var btn := _action_buttons[key] as Button
		if btn == null:
			continue
		var parts := str(key).split(":")
		var group := btn.get_parent() as CanvasItem
		if group != null and parts.size() > 0:
			group.visible = parts[0] == _section
		btn.disabled = not bool(_action_enabled.get(key, true))


func _refresh_section_copy() -> void:
	var row := Catalog.section_of(_section)
	if _hint != null:
		_hint.text = str(row.get("hint", ""))
	if _action_title != null:
		_action_title.text = str(row.get("label", "Ação"))


func _show_section_page() -> void:
	for section_id in _section_pages:
		var page := _section_pages[section_id] as CanvasItem
		if page != null:
			page.visible = str(section_id) == _section


func _refresh_gem_selection() -> void:
	for key in _gem_buttons:
		var btn := _gem_buttons[key] as Button
		if btn == null:
			continue
		var selected := str(key) == "%s:%d" % [_selected_gem, _selected_gem_grade]
		ThemeKit.style_action(btn, selected)


func _refresh_refine_selection() -> void:
	var esp: Dictionary = _target_item.get("espiritual", {}) if _target_item.get("espiritual", {}) is Dictionary else {}
	for attr in Catalog.REFINE_ATTRS:
		var attr_id := str(attr.get("id", ""))
		var btn := _refine_buttons.get(attr_id, null) as Button
		if btn == null:
			continue
		btn.text = "%s\n%s %d" % [str(attr.get("nome", attr_id)), str(attr.get("stat", "")), int(esp.get(attr_id, 0))]
		ThemeKit.style_action(btn, attr_id == _selected_refine)


func _refresh_blessing_pips() -> void:
	var nivel := int(_target_item.get("bencao", 0))
	for lv in range(0, 5):
		var pip := find_child("Bencao_%d" % lv, true, false) as Label
		if pip == null:
			continue
		pip.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT if lv <= nivel else ThemeKit.TEXT_DIM)


func _refresh_stone_strip() -> void:
	var plus := int(_target_item.get("forge", _target_item.get("plus", 0)))
	var need := clampi(plus + 1, 1, 12)
	for lv in range(1, 13):
		var chip := find_child("Stone_%d" % lv, true, false) as Button
		if chip == null:
			continue
		var qty := int(_material_counts.get("pedra_%d" % lv, 0))
		chip.text = "+%d\n%d" % [lv, qty]
		ThemeKit.style_action(chip, lv == need)


func _emit_action(section_id: String, action_id: String) -> void:
	action_requested.emit(section_id, action_id)
	set_status("Pedido: %s / %s. Aguardando o sistema." % [section_id, action_id], true)


func _on_slot_pressed(slot: ForjaSlot) -> void:
	if slot == null:
		return
	if slot.slot_role == "target":
		target_slot_pressed.emit()
		set_status("Slot do item alvo. O sistema pode abrir a escolha.", true)
		return
	input_slot_pressed.emit(slot.slot_id)
	set_status("Slot de insumo: %s" % slot.slot_id, true)


func _on_pick_item() -> void:
	target_slot_pressed.emit()
	action_requested.emit(_section, "escolher_item")
	set_status("Pedido: escolher item. Aguardando o sistema.", true)


func _on_gem_chosen(gem_id: String, grade: int) -> void:
	_selected_gem = gem_id
	_selected_gem_grade = grade
	gem_chosen.emit(gem_id, grade)
	_refresh_gem_selection()
	_refresh_inputs()
	_refresh_detail()


func _on_refine_chosen(attr_id: String) -> void:
	_selected_refine = attr_id
	refine_attr_chosen.emit(attr_id)
	_refresh_refine_selection()
	_refresh_detail()


func _on_stone_preview(level: int) -> void:
	input_slot_pressed.emit("pedra_%d" % level)
	set_status("Pedra +%d selecionada só como prévia visual." % level, true)


func _short_gem_name(gem_id: String) -> String:
	for gem in Catalog.GEMS:
		if str(gem.get("id", "")) == gem_id:
			return str(gem.get("nome", gem_id))
	return gem_id


func _cycle_section(step: int) -> void:
	var ids := Catalog.section_ids()
	var idx := ids.find(_section)
	if idx < 0:
		idx = 0
	idx = (idx + step + ids.size()) % ids.size()
	set_section(ids[idx])


func _section_index_from_key(keycode: Key) -> int:
	match keycode:
		KEY_1:
			return 0
		KEY_2:
			return 1
		KEY_3:
			return 2
		KEY_4:
			return 3
		KEY_5:
			return 4
		KEY_6:
			return 5
		KEY_7:
			return 6
		_:
			return -1


func _mark_handled() -> void:
	if get_viewport() != null:
		get_viewport().set_input_as_handled()
