extends Control
## Hub AR com os 5 painéis v99: Bênção, Qualidade, Refino Espiritual, Evolução e Sets.

const Style := preload("res://ui/v99/v99_style.gd")
const ServiceScript := preload("res://ui/v99/v99_service.gd")
const SlotFactory := preload("res://ui/item_slot_factory.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")

const PANELS: Array[Dictionary] = [
	{"id": "bencao", "label": "Bênção"},
	{"id": "qualidade", "label": "Qualidade"},
	{"id": "espiritual", "label": "Refino Espiritual"},
	{"id": "evolucao", "label": "Evolução"},
	{"id": "sets", "label": "Sets"},
]

signal closed

var service: V99Service = null
var panel_id: String = "bencao"
var item_index: int = -1
var spirit_attr: String = "atk"
var overlay_mode: bool = false

var _title: Label
var _status: Label
var _feedback: Label
var _grid: GridContainer
var _detail_icon: TextureRect
var _detail_placeholder: ColorRect
var _detail_name: Label
var _current: RichTextLabel
var _predicted: RichTextLabel
var _costs: VBoxContainer
var _effect: RichTextLabel
var _extra: RichTextLabel
var _action: Button
var _back: Button
var _attr_row: HBoxContainer
var _tab_buttons: Dictionary = {}
var _built: bool = false
var _slot_buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	service = V99Service.new()
	service.bind(self)
	_build()
	service.ensure_inventory()
	var inv := service.inventory()
	if inv != null:
		if int(inv.selected_index) >= 0:
			item_index = int(inv.selected_index)
		if inv.has_signal("inventory_changed") and not inv.inventory_changed.is_connected(refresh):
			inv.inventory_changed.connect(refresh)
	_ensure_selection()
	refresh()


func setup_as_overlay() -> void:
	overlay_mode = true


func open_panel(id: String) -> void:
	if _tab_buttons.has(id):
		panel_id = id
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	if _built:
		return
	_built = true
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Style.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_top = 18
	panel.offset_right = -24
	panel.offset_bottom = -18
	panel.add_theme_stylebox_override("panel", Style.panel_box())
	add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	panel.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)
	_title = Label.new()
	_title.name = "Title"
	_title.text = "Sistemas v99"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.apply_label(_title, Style.FONT_TITLE, Style.TITLE)
	header.add_child(_title)
	_status = Label.new()
	_status.name = "StatusLine"
	Style.apply_label(_status, Style.FONT_MIN, Style.MUTED)
	header.add_child(_status)
	_back = Button.new()
	_back.name = "BackButton"
	_back.text = "Voltar"
	Style.apply_button(_back)
	_back.pressed.connect(_close)
	header.add_child(_back)

	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	for spec in PANELS:
		var btn := Button.new()
		btn.name = "Tab_" + str(spec["id"])
		btn.text = str(spec["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Style.apply_button(btn, str(spec["id"]) == panel_id)
		btn.pressed.connect(_on_tab.bind(str(spec["id"])))
		tabs.add_child(btn)
		_tab_buttons[str(spec["id"])] = btn

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(340, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_stylebox_override("panel", Style.inner_box())
	body.add_child(left)
	var left_col := VBoxContainer.new()
	left.add_child(left_col)
	var bag_title := Label.new()
	bag_title.name = "BagTitle"
	bag_title.text = "Mochila"
	Style.apply_label(bag_title, Style.FONT_TITLE, Style.TITLE)
	left_col.add_child(bag_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "BagGrid"
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", Style.inner_box())
	body.add_child(right)
	var right_wrap := VBoxContainer.new()
	right_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_wrap.add_theme_constant_override("separation", 8)
	right.add_child(right_wrap)
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_wrap.add_child(right_scroll)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)
	right_scroll.add_child(right_col)

	var detail_row := HBoxContainer.new()
	detail_row.add_theme_constant_override("separation", 12)
	right_col.add_child(detail_row)
	var icon_host := Control.new()
	icon_host.custom_minimum_size = Vector2(Style.ICON_DETAIL, Style.ICON_DETAIL)
	detail_row.add_child(icon_host)
	_detail_placeholder = ColorRect.new()
	_detail_placeholder.name = "DetailPlaceholder"
	_detail_placeholder.color = Color(0.18, 0.20, 0.28, 0.85)
	_detail_placeholder.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_host.add_child(_detail_placeholder)
	_detail_icon = TextureRect.new()
	_detail_icon.name = "DetailIcon"
	_detail_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.custom_minimum_size = Vector2(Style.ICON_DETAIL, Style.ICON_DETAIL)
	icon_host.add_child(_detail_icon)
	_detail_name = Label.new()
	_detail_name.name = "DetailName"
	_detail_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Style.apply_label(_detail_name, Style.FONT_TITLE, Style.TITLE)
	detail_row.add_child(_detail_name)

	_attr_row = HBoxContainer.new()
	_attr_row.name = "AttrRow"
	_attr_row.add_theme_constant_override("separation", 6)
	right_col.add_child(_attr_row)

	_current = _make_rich("CurrentText")
	right_col.add_child(_section("Estado atual", _current))
	_predicted = _make_rich("PredictedText")
	right_col.add_child(_section("Próximo", _predicted))
	_costs = VBoxContainer.new()
	_costs.name = "CostsBox"
	right_col.add_child(_section_box("Custo / materiais", _costs))
	_effect = _make_rich("EffectText")
	right_col.add_child(_section("Efeito / bônus", _effect))
	_extra = _make_rich("ExtraText")
	right_col.add_child(_section("Detalhe", _extra))

	_action = Button.new()
	_action.name = "ActionButton"
	_action.text = "Abençoar +1"
	Style.apply_button(_action, true)
	_action.pressed.connect(_on_action)
	right_wrap.add_child(_action)

	_feedback = Label.new()
	_feedback.name = "Feedback"
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Style.apply_label(_feedback, Style.FONT_MIN, Style.MUTED)
	right_wrap.add_child(_feedback)


func _make_rich(node_name: String) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.name = node_name
	Style.apply_rich(rtl)
	rtl.custom_minimum_size = Vector2(0, 48)
	return rtl


func _section(title: String, body: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	var lbl := Label.new()
	lbl.text = title
	Style.apply_label(lbl, Style.FONT_MIN, Style.GOLD_STRONG)
	box.add_child(lbl)
	box.add_child(body)
	return box


func _section_box(title: String, body: Control) -> VBoxContainer:
	return _section(title, body)


func _on_tab(id: String) -> void:
	panel_id = id
	_feedback.text = ""
	refresh()


func _ensure_selection() -> void:
	var entries: Array[Dictionary] = service.equipment_entries()
	if entries.is_empty():
		item_index = -1
		return
	for e in entries:
		if int(e.get("inv_index", -1)) == item_index:
			return
	item_index = int(entries[0].get("inv_index", -1))


func refresh() -> void:
	if not _built:
		return
	_rebuild_grid()
	_refresh_tabs()
	_refresh_status()
	_refresh_detail_icon()
	_attr_row.visible = panel_id == "espiritual"
	_rebuild_attr_row()
	match panel_id:
		"bencao":
			_fill_bless()
		"qualidade":
			_fill_quality()
		"espiritual":
			_fill_spirit()
		"evolucao":
			_fill_evolve()
		"sets":
			_fill_sets()
		_:
			_fill_bless()


func _refresh_tabs() -> void:
	for id in _tab_buttons:
		Style.apply_button(_tab_buttons[id], str(id) == panel_id)
	var labels := {
		"bencao": "Bênção (0–4)",
		"qualidade": "Qualidade (Bronze → Supremo)",
		"espiritual": "Refino Espiritual",
		"evolucao": "Evolução de Raridade",
		"sets": "Sets — bônus ativos",
	}
	_title.text = str(labels.get(panel_id, "Sistemas v99"))


func _refresh_status() -> void:
	_status.text = "Ouro %d  ·  Selo %d  ·  Frag %d  ·  Essência %d  ·  Jade %d" % [
		service.gold(),
		service.mat_count("selo"),
		service.mat_count("frag"),
		service.mat_count("essencia"),
		service.jade(),
	]


func _rebuild_grid() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_slot_buttons.clear()
	var entries: Array[Dictionary] = service.equipment_entries()
	for entry in entries:
		var item: ItemData = entry.get("item") as ItemData
		var idx := int(entry.get("inv_index", -1))
		var slot := SlotFactory.create()
		if slot == null:
			continue
		slot.custom_minimum_size = Vector2(64, 64)
		if slot.has_method("setup_item"):
			slot.call("setup_item", item, idx, "inv", idx == item_index)
		_paint_slot_icon(slot, item)
		slot.pressed.connect(_on_slot.bind(idx))
		_grid.add_child(slot)
		_slot_buttons.append(slot)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "Nenhum equipamento na mochila."
		Style.apply_label(empty, Style.FONT_MIN, Style.MUTED)
		_grid.add_child(empty)


func _paint_slot_icon(slot: Button, item: ItemData) -> void:
	var art := TextureRect.new()
	art.name = "V99SlotArt"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_CENTER)
	art.offset_left = -Style.ICON_SLOT / 2.0
	art.offset_top = -Style.ICON_SLOT / 2.0
	art.offset_right = Style.ICON_SLOT / 2.0
	art.offset_bottom = Style.ICON_SLOT / 2.0
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(Style.ICON_SLOT, Style.ICON_SLOT)
	var tex: Texture2D = null
	if item != null:
		tex = Icons.texture_for_item(item, "")
	art.texture = tex
	art.visible = tex != null
	slot.add_child(art)
	var glyph := slot.get_node_or_null("Glyph") as CanvasItem
	if glyph != null:
		glyph.visible = tex == null


func _on_slot(index: int) -> void:
	item_index = index
	var inv := service.inventory()
	if inv != null and inv.has_method("select"):
		inv.select(index)
	_feedback.text = ""
	refresh()


func _refresh_detail_icon() -> void:
	var item := service.item_data(item_index)
	_detail_icon.custom_minimum_size = Vector2(Style.ICON_DETAIL, Style.ICON_DETAIL)
	if item == null:
		_detail_name.text = "Selecione um item"
		_detail_icon.texture = null
		_detail_icon.visible = false
		_detail_placeholder.visible = true
		return
	_detail_name.text = item.display_name()
	var tex: Texture2D = Icons.texture_for_item(item, "")
	_detail_icon.texture = tex
	_detail_icon.visible = tex != null
	_detail_placeholder.visible = tex == null


func _rebuild_attr_row() -> void:
	for child in _attr_row.get_children():
		child.queue_free()
	if panel_id != "espiritual":
		return
	var attrs: Array = service.spirit_table().get("atributos", ["atk", "def", "vida", "vel"])
	for attr in attrs:
		var btn := Button.new()
		btn.name = "Attr_" + str(attr)
		var nomes: Dictionary = service.spirit_table().get("nomes", {})
		btn.text = str(nomes.get(str(attr), str(attr))).to_upper()
		Style.apply_button(btn, str(attr) == spirit_attr)
		btn.pressed.connect(_on_attr.bind(str(attr)))
		_attr_row.add_child(btn)


func _on_attr(attr: String) -> void:
	spirit_attr = attr
	refresh()


func _clear_costs() -> void:
	for child in _costs.get_children():
		child.queue_free()


func _add_cost_row(mat_id: String, need: int, have: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(Style.ICON_SLOT, Style.ICON_SLOT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tex: Texture2D = Icons.texture_for_material(mat_id)
	icon.texture = tex
	if tex == null:
		var ph := ColorRect.new()
		ph.custom_minimum_size = Vector2(Style.ICON_SLOT, Style.ICON_SLOT)
		ph.color = Color(0.22, 0.24, 0.30, 0.9)
		row.add_child(ph)
	else:
		row.add_child(icon)
	var lbl := Label.new()
	var need_txt := "—" if need < 0 else str(need)
	lbl.text = "%s  %s / %d" % [service.material_name(mat_id), need_txt, have]
	Style.apply_label(lbl, Style.FONT_MIN, Style.OK if have >= need and need >= 0 else Style.BAD)
	row.add_child(lbl)
	_costs.add_child(row)


func _fill_bless() -> void:
	var item := service.item_dict(item_index)
	var prev: Dictionary = service.preview_bless(item)
	_current.text = "Bênção %d / %d\n%s" % [int(prev["atual"]), int(prev["max"]), str(prev["efeito_atual"])]
	_predicted.text = "—" if prev.get("at_max", false) else "Bênção %d\n%s" % [int(prev["proximo"]), str(prev["efeito_proximo"])]
	_clear_costs()
	if prev.get("at_max", false):
		_add_cost_row("selo", -1, service.mat_count("selo"))
	else:
		_add_cost_row("selo", int(prev.get("selo", 0)), service.mat_count("selo"))
		_add_cost_row("ouro", int(prev.get("ouro", 0)), service.gold())
	_effect.text = "Mapa 3.6: redução de dano recebido.\n%s\nTeto com tartaruga: %.0f%%." % [
		"\n".join(prev.get("niveis_lista", PackedStringArray())),
		float(prev.get("teto", 0.60)) * 100.0,
	]
	_extra.text = "Chance: o mapa 3.6 não informa falha.\nAPI: %s" % (
		"ForgeSys.bless_item" if prev.get("live", false) else str(prev.get("todo", "preview"))
	)
	_action.text = str(prev.get("botao", "Abençoar +1"))
	_action.disabled = item.is_empty() or bool(prev.get("at_max", false))
	Style.apply_button(_action, true)


func _fill_quality() -> void:
	var item := service.item_dict(item_index)
	var prev: Dictionary = service.preview_quality(item)
	_current.text = "Qualidade %s (nível %d / %d)\nBônus: +%.0f%% vida e dano" % [
		str(prev["nome_atual"]), int(prev["atual"]), int(prev["max"]), float(prev["bonus_atual"]) * 100.0
	]
	_predicted.text = "—" if prev.get("at_max", false) else "Qualidade %s (nível %d)\nBônus: +%.0f%% vida e dano" % [
		str(prev["nome_proximo"]), int(prev["proximo"]), float(prev["bonus_proximo"]) * 100.0
	]
	_clear_costs()
	if prev.get("at_max", false):
		_add_cost_row("frag", -1, service.mat_count("frag"))
	else:
		_add_cost_row("frag", int(prev.get("frag", 0)), service.mat_count("frag"))
		_add_cost_row("jade", int(prev.get("jade", 0)), service.jade())
	var nomes: Array = service.quality_table().get("nomes", [])
	var ladder: PackedStringArray = []
	for i in nomes.size():
		ladder.append("%d %s" % [i, str(nomes[i])])
	_effect.text = "Mapa 3.7: QUALIDADE_BONUS = 0.05 (+5%% vida e dano por nível).\nQUALIDADE_MAX = 5 (configurável até 99).\nCusto do nível N+1: Jade = 5×(N+1), Fragmentos = 20×(N+1).\nEscada: %s" % " → ".join(ladder)
	_extra.text = "Nomes intermediários: — (o mapa não os nomeia).\nChance: o mapa 3.7 não informa falha.\nA API deste branch cobra %d Fragmento(s) fixos e não cobra Jade." % int(prev.get("api_frag", 2))
	_action.text = str(prev.get("botao", "Melhorar Qualidade"))
	_action.disabled = item.is_empty() or bool(prev.get("at_max", false))
	Style.apply_button(_action, true)


func _fill_spirit() -> void:
	var item := service.item_dict(item_index)
	var prev: Dictionary = service.preview_spirit(item, spirit_attr)
	_current.text = "%s · %s %d\n%s\nTeto do mapa: %d · teto da API neste branch: %d" % [
		str(prev.get("nome", spirit_attr)), spirit_attr, int(prev["atual"]), str(prev["efeito_atual"]), int(prev["max_tabela"]), int(prev["max_api"])
	]
	_predicted.text = "—" if prev.get("at_max", false) else "%s %d\n%s" % [
		str(prev.get("nome", spirit_attr)), int(prev["proximo"]), str(prev["efeito_proximo"])
	]
	_clear_costs()
	if prev.get("at_max", false):
		_add_cost_row("frag", -1, service.mat_count("frag"))
	else:
		_add_cost_row("frag", int(prev.get("frag", 1)), service.mat_count("frag"))
		_add_cost_row("ouro", int(prev.get("ouro", 0)), service.gold())
	_effect.text = "Mapa 3.8: Lâmina Afiada +3 atk · Couraça +3 def · Vitalidade +15 vida · Leveza +2 vel.\nCusto do nível q+1: fragmentos = 1+floor(q/4) · ouro = 100×(q+1)."
	_extra.text = "Chance: o mapa 3.8 não informa falha.\nAPI: %s" % ("ForgeSys.forge_spiritual" if prev.get("live", false) else str(prev.get("todo", "")))
	_action.text = str(prev.get("botao", "Refinar +1"))
	_action.disabled = item.is_empty() or bool(prev.get("at_max", false))
	Style.apply_button(_action, true)


func _fill_evolve() -> void:
	var item := service.item_dict(item_index)
	var prev: Dictionary = service.preview_evolve(item)
	_current.text = "%s  ·  +%d  ·  XP %d\nMultiplicador: %s" % [str(prev["atual_nome"]), int(prev["plus"]), int(prev.get("xp", 0)), str(prev["atual_mult"])]
	_predicted.text = "—" if prev.get("at_max", false) else "%s\nMultiplicador de evolução: ×%s" % [str(prev["proximo_nome"]), str(prev["proximo_mult"])]
	_clear_costs()
	var custos: Dictionary = prev.get("custos", {})
	if prev.get("at_max", false):
		_add_cost_row("essencia", -1, service.mat_count("essencia"))
	else:
		_add_cost_row("essencia", int(custos.get("essencia", 0)), service.mat_count("essencia"))
	_effect.text = "Mapa 3.10: Divino → Celestial → Ancestral → Primordial.\nAPI deste branch: Divino +12 → %s." % str(prev.get("api_destino", "transcendente"))
	_extra.text = "Exige +%s · XP %s · Essência %s\nXP atual do item: %d\nChance: o mapa 3.10 não informa falha.\n%s\nAPI: %s" % [
		str(custos.get("plus_min", "—")),
		str(custos.get("xp", "—")),
		str(custos.get("essencia", "—")),
		int(prev.get("xp", 0)),
		str(prev.get("bloqueio", "")),
		"EvolutionSystem.evolve_item" if prev.get("live", false) else str(prev.get("todo", "")),
	]
	_action.text = str(prev.get("botao", "Evoluir Raridade"))
	_action.disabled = item.is_empty() or bool(prev.get("at_max", false)) or str(prev.get("bloqueio", "")) != ""
	Style.apply_button(_action, true)


func _fill_sets() -> void:
	_detail_name.text = "Set Bonus"
	_detail_icon.visible = false
	_detail_placeholder.visible = true
	var equipped_lines := service.equipped_eff_lines()
	_current.text = "Itens equipados:\n%s" % ("\n".join(equipped_lines) if not equipped_lines.is_empty() else "Nenhum item equipado.")
	var chosen := "Nenhuma combinação atinge 3, 5 ou 8 itens."
	var lines: PackedStringArray = []
	for st in service.sets_status():
		if not bool(st.get("ativo", false)):
			continue
		var marca := "ESCOLHIDO" if bool(st.get("escolhido", false)) else "ATIVO"
		if bool(st.get("escolhido", false)):
			chosen = "%d itens com effR ≥ %s (%s) · produto %d" % [
				int(st.get("quantidade", 0)),
				str(st.get("raridade", "—")),
				str(st.get("raridade_nome", "—")),
				int(st.get("produto", 0)),
			]
		lines.append("%s · limiar %d · r≥%d %s · q=%d · produto %d · bônus —" % [
			marca,
			int(st.get("limiar", 0)),
			int(st.get("raridade", 0)),
			str(st.get("raridade_nome", "—")),
			int(st.get("quantidade", 0)),
			int(st.get("produto", 0)),
		])
	_predicted.text = chosen
	_clear_costs()
	var note := Label.new()
	note.text = "Set não consome materiais."
	Style.apply_label(note, Style.FONT_MIN, Style.MUTED)
	_costs.add_child(note)
	_effect.text = "Mapa 2.4: conta itens equipados com effR ≥ r (effR = raridade + evo).\nLimiares: 3, 5 ou 8. Escolhe o maior produto quantidade × raridade.\n%s" % (
		"\n".join(lines) if not lines.is_empty() else "Nenhum limiar ativo."
	)
	_extra.text = "Valores de bônus: — (a seção 2.4 não lista os números).\ndata/sets.json deste branch ainda descreve sets nomeados de 3 peças; o painel segue o mapa."
	_action.text = "Sets são passivos"
	_action.disabled = true
	Style.apply_button(_action, false)
	_highlight_active_sets()


func _highlight_active_sets() -> void:
	var any_active := false
	for st in service.sets_status():
		if bool(st.get("escolhido", false)):
			any_active = true
			break
	_current.add_theme_color_override("default_color", Style.ACTIVE if any_active else Style.TEXT)


func _on_action() -> void:
	if item_index < 0:
		_feedback.text = "Selecione um equipamento."
		_feedback.add_theme_color_override("font_color", Style.BAD)
		return
	var result: Dictionary = {}
	match panel_id:
		"bencao":
			result = service.execute_bless(item_index)
		"qualidade":
			result = service.execute_quality(item_index)
		"espiritual":
			result = service.execute_spirit(item_index, spirit_attr)
		"evolucao":
			result = service.execute_evolve(item_index)
		_:
			result = {"success": false, "msg": "Sets não têm ação de gasto."}
	var ok := bool(result.get("success", false))
	_feedback.text = str(result.get("msg", "—"))
	_feedback.add_theme_color_override("font_color", Style.OK if ok else Style.BAD)
	refresh()
	_feedback.text = str(result.get("msg", "—"))
	_feedback.add_theme_color_override("font_color", Style.OK if ok else Style.BAD)


func _close() -> void:
	closed.emit()
	if overlay_mode:
		queue_free()
		return
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", "res://scenes/lobby/Lobby.tscn", true)
	else:
		get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")


func action_button() -> Button:
	return _action


func feedback_label() -> Label:
	return _feedback
