extends Control
## Painel Herói: ficha, classes e slots. Estrutura visual e navegação.
## Systems ligam dados depois pelos métodos apply_* e pelos sinais abaixo.

signal closed
signal section_changed(section_id: String)
signal class_previewed(class_id: String)
signal class_confirm_requested(class_id: String)
signal slot_selected(slot_id: String)
signal pose_selected(pose_id: String)
signal stat_focused(stat_id: String)
signal equip_best_requested
signal unequip_all_requested
signal evolution_tree_requested

const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")
const SHEET_SCENE := preload("res://scenes/ui/hero/HeroCombatSheet.tscn")
const CLASS_SCENE := preload("res://scenes/ui/hero/HeroClassSelect.tscn")
const EQUIP_SCENE := preload("res://scenes/ui/hero/HeroEquipBoard.tscn")

var _overlay_host: Node = null
var _section: String = Catalog.SECTION_PERSONAGEM
var _class_id: String = "warrior"
var _sheet: Control
var _classes: Control
var _equip: Control
var _personagem: Control
var _habilidades: Control
var _trajes: Control
var _status: Label
var _section_btns: Dictionary = {}
var _shell: PanelContainer


func _ready() -> void:
	name = "HeroPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Catalog.shared_theme()
	if _shell == null:
		_build()
	apply_placeholder_state()
	select_section(Catalog.SECTION_PERSONAGEM)
	preview_class(_class_id)


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func open() -> void:
	visible = true
	apply_placeholder_state()


func close() -> void:
	visible = false
	closed.emit()


func apply_placeholder_state() -> void:
	apply_combat_sheet(Catalog.placeholder_sheet())
	apply_equipment(Catalog.placeholder_equipment())
	preview_class(_class_id)


func apply_combat_sheet(data: Dictionary) -> void:
	if _sheet != null and _sheet.has_method("apply_sheet"):
		_sheet.call("apply_sheet", data)


func apply_equipment(slots: Dictionary) -> void:
	if _equip != null and _equip.has_method("apply_equipment"):
		_equip.call("apply_equipment", slots)


func apply_class_state(class_id: String) -> void:
	preview_class(class_id)


func preview_class(class_id: String) -> void:
	_class_id = class_id
	if _classes != null and _classes.has_method("preview_class"):
		if str(_classes.call("current_class")) != class_id:
			_classes.call("preview_class", class_id)
	if _equip != null and _equip.has_method("preview_class"):
		_equip.call("preview_class", class_id)


func select_section(section_id: String) -> void:
	_section = section_id
	if _personagem != null:
		_personagem.visible = section_id == Catalog.SECTION_PERSONAGEM
		var rolagem := _personagem.get_parent() as CanvasItem
		if rolagem != null and str(rolagem.name) == "HeroPersonagemScroll":
			rolagem.visible = _personagem.visible
	if _habilidades != null:
		_habilidades.visible = section_id == Catalog.SECTION_HABILIDADES
	if _trajes != null:
		_trajes.visible = section_id == Catalog.SECTION_TRAJES
	for id in _section_btns.keys():
		Catalog.style_button(_section_btns[id] as Button, str(id) == section_id)
	section_changed.emit(section_id)


func select_slot(slot_id: String) -> void:
	if _equip != null and _equip.has_method("select_slot"):
		_equip.call("select_slot", slot_id)


func current_section() -> String:
	return _section


func current_class() -> String:
	return _class_id


func selected_slot() -> String:
	if _equip != null and _equip.has_method("selected_slot"):
		return str(_equip.call("selected_slot"))
	return ""


func panel_alpha() -> float:
	if _shell == null:
		return Catalog.PANEL_ALPHA
	var box := _shell.get_theme_stylebox("panel")
	if box is StyleBoxFlat:
		return (box as StyleBoxFlat).bg_color.a
	return Catalog.PANEL_ALPHA


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "HeroDim"
	dim.color = Catalog.scene_dim()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	_shell = PanelContainer.new()
	_shell.name = "HeroShell"
	_shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shell.offset_left = 12
	_shell.offset_top = 56
	_shell.offset_right = -12
	_shell.offset_bottom = -6
	_shell.add_theme_stylebox_override("panel", Catalog.panel_box(Catalog.PANEL_ALPHA))
	add_child(_shell)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 8)
	margem.add_theme_constant_override("margin_right", 8)
	margem.add_theme_constant_override("margin_top", 6)
	margem.add_theme_constant_override("margin_bottom", 6)
	_shell.add_child(margem)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margem.add_child(root)

	root.add_child(_build_header())

	_personagem = _build_personagem()
	var rolagem := ScrollContainer.new()
	rolagem.name = "HeroPersonagemScroll"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.custom_minimum_size = Vector2(0, 160)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_personagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_personagem)
	root.add_child(rolagem)

	_habilidades = _build_placeholder_section(
		"HabilidadesSection",
		"Habilidades",
		"Estrutura visual da aba Habilidades. Os quatro slots, a passiva e os níveis entram quando os systems ligarem os dados."
	)
	root.add_child(_habilidades)

	_trajes = _build_placeholder_section(
		"TrajesSection",
		"Trajes",
		"Estrutura visual da aba Trajes. A lista, o preço e o visual aplicado entram quando os systems ligarem os dados."
	)
	root.add_child(_trajes)

	_status = Label.new()
	_status.name = "HeroStatus"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size = Vector2(0, 16)
	Catalog.style_label(_status, 11, Color(0.78, 0.74, 0.66, 0.88))
	_status.text = "Nível, vida, mana e XP vêm do save do lobby."
	root.add_child(_status)


func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.name = "HeroHeader"
	head.add_theme_constant_override("separation", 8)

	var title := Label.new()
	title.name = "HeroTitle"
	title.text = "Herói"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Catalog.style_label(title, 20, Color(1.0, 0.90, 0.55, 1.0))
	head.add_child(title)

	for section in Catalog.SECTIONS:
		var btn := Button.new()
		var sid := str(section.get("id", ""))
		btn.name = "Section_" + sid
		btn.text = str(section.get("label", sid))
		btn.custom_minimum_size = Vector2(118, 32)
		Catalog.style_button(btn, sid == _section)
		btn.pressed.connect(select_section.bind(sid))
		_section_btns[sid] = btn
		head.add_child(btn)

	var fechar := Button.new()
	fechar.name = "HeroClose"
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(88, 32)
	Catalog.style_button(fechar, false)
	fechar.pressed.connect(close)
	head.add_child(fechar)
	return head


func _build_personagem() -> Control:
	var body := HBoxContainer.new()
	body.name = "PersonagemSection"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)

	_sheet = SHEET_SCENE.instantiate() as Control
	body.add_child(_sheet)
	if _sheet.has_signal("stat_focused"):
		_sheet.connect("stat_focused", _on_stat_focused)

	var center := VBoxContainer.new()
	center.name = "HeroCenter"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 6)
	body.add_child(center)

	_classes = CLASS_SCENE.instantiate() as Control
	center.add_child(_classes)
	if _classes.has_signal("class_previewed"):
		_classes.connect("class_previewed", _on_class_previewed)
	if _classes.has_signal("class_confirm_requested"):
		_classes.connect("class_confirm_requested", _on_class_confirm)

	_equip = EQUIP_SCENE.instantiate() as Control
	center.add_child(_equip)
	if _equip.has_signal("slot_selected"):
		_equip.connect("slot_selected", _on_slot_selected)
	if _equip.has_signal("pose_selected"):
		_equip.connect("pose_selected", _on_pose_selected)

	body.add_child(_build_actions())
	return body


func _build_actions() -> Control:
	var panel := PanelContainer.new()
	panel.name = "HeroActions"
	panel.custom_minimum_size = Vector2(148, 0)
	panel.add_theme_stylebox_override("panel", Catalog.inner_box(0.42))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	var cap := Label.new()
	cap.text = "AÇÕES"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Catalog.style_label(cap, 14, Color(1.0, 0.90, 0.55, 1.0))
	col.add_child(cap)

	col.add_child(_action_btn("EquipBest", "Equipar melhores", func() -> void:
		_set_status("Pedido: equipar melhores. Aguardando systems.")
		equip_best_requested.emit()
	))
	col.add_child(_action_btn("UnequipAll", "Desequipar tudo", func() -> void:
		_set_status("Pedido: desequipar tudo. Aguardando systems.")
		unequip_all_requested.emit()
	))
	col.add_child(_action_btn("EvolutionTree", "Árvore de evolução", func() -> void:
		_set_status("Pedido: árvore de evolução. Aguardando systems.")
		evolution_tree_requested.emit()
	))

	var hint := Label.new()
	hint.name = "ActionsHint"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	Catalog.style_label(hint, 12, Color(0.78, 0.74, 0.66, 0.88))
	hint.text = "Os botões só emitem sinais. Nenhum item é alterado nesta etapa."
	col.add_child(hint)
	return panel


func _action_btn(node_name: String, label: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 36)
	Catalog.style_button(btn, false)
	btn.pressed.connect(cb)
	return btn


func _build_placeholder_section(node_name: String, title_text: String, body_text: String) -> Control:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.visible = false
	panel.add_theme_stylebox_override("panel", Catalog.inner_box(0.40))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var title := Label.new()
	title.text = title_text
	Catalog.style_label(title, 20, Color(1.0, 0.90, 0.55, 1.0))
	col.add_child(title)
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Catalog.style_label(body, 15, Color(0.90, 0.88, 0.80, 0.95))
	body.text = body_text
	col.add_child(body)
	return panel


func _on_class_previewed(class_id: String) -> void:
	_class_id = class_id
	if _equip != null and _equip.has_method("preview_class"):
		_equip.call("preview_class", class_id)
	var info := Catalog.class_by_id(class_id)
	_set_status("Classe em prévia: %s." % str(info.get("nome", class_id)))
	class_previewed.emit(class_id)


func _on_class_confirm(class_id: String) -> void:
	_set_status("Pedido: confirmar %s. Aguardando systems." % str(Catalog.class_by_id(class_id).get("nome", class_id)))
	class_confirm_requested.emit(class_id)


func _on_slot_selected(slot_id: String) -> void:
	_set_status("Slot selecionado: %s." % Catalog.slot_label(slot_id))
	slot_selected.emit(slot_id)


func _on_pose_selected(pose_id: String) -> void:
	_set_status("Pose visual: %s." % pose_id)
	pose_selected.emit(pose_id)


func _on_stat_focused(stat_id: String) -> void:
	_set_status("Atributo em foco: %s." % stat_id)
	stat_focused.emit(stat_id)


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = text
