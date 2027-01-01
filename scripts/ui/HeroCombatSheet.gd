extends PanelContainer
## Ficha de combate com valores placeholder. Sistemas preenchem via apply_sheet().

signal stat_focused(stat_id: String)

const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")

var _power: Label
var _power_hint: Label
var _value_labels: Dictionary = {}
var _sheet: Dictionary = {}


func _ready() -> void:
	name = "HeroCombatSheet"
	custom_minimum_size = Vector2(168, 0)
	clip_contents = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", Catalog.inner_box(0.46))
	if _power == null:
		_build()
	apply_sheet(Catalog.placeholder_sheet())


func apply_sheet(data: Dictionary) -> void:
	_sheet = data.duplicate(true)
	if _power == null:
		_build()
	_power.text = str(data.get("poder", "—"))
	_power_hint.text = str(data.get("poder_dica", "Poder de Batalha"))
	var stats: Dictionary = data.get("stats", {})
	for stat_id in _value_labels.keys():
		var lbl: Label = _value_labels[stat_id]
		lbl.text = str(stats.get(stat_id, "—"))


func sheet_data() -> Dictionary:
	return _sheet.duplicate(true)


func stat_text(stat_id: String) -> String:
	var lbl: Label = _value_labels.get(stat_id) as Label
	return lbl.text if lbl != null else ""


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var title := Label.new()
	title.name = "SheetTitle"
	title.text = "FICHA DE COMBATE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Catalog.style_label(title, 15, Color(1.0, 0.90, 0.55, 1.0))
	root.add_child(title)

	_power_hint = Label.new()
	_power_hint.name = "PowerHint"
	_power_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Catalog.style_label(_power_hint, 12, Color(0.78, 0.74, 0.66, 0.88))
	root.add_child(_power_hint)

	_power = Label.new()
	_power.name = "PowerValue"
	_power.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Catalog.style_label(_power, 22, Color(1.0, 0.86, 0.38, 1.0))
	root.add_child(_power)

	var scroll := ScrollContainer.new()
	scroll.name = "SheetScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 3)
	scroll.add_child(body)

	for group in Catalog.STAT_GROUPS:
		body.add_child(_build_group(group))


func _build_group(group: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.name = "StatGroup_" + str(group.get("id", ""))
	box.add_theme_constant_override("separation", 2)
	var cap := Label.new()
	cap.text = str(group.get("titulo", ""))
	Catalog.style_label(cap, 13, Color(0.56, 0.92, 0.98, 0.95))
	box.add_child(cap)
	var linhas: Array = group.get("linhas", [])
	for linha in linhas:
		if linha is Dictionary:
			box.add_child(_build_row(linha as Dictionary))
	return box


func _build_row(linha: Dictionary) -> Control:
	var stat_id := str(linha.get("id", ""))
	var row := HBoxContainer.new()
	row.name = "StatRow_" + stat_id
	row.add_theme_constant_override("separation", 6)
	var nome := Label.new()
	nome.text = str(linha.get("nome", stat_id))
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.tooltip_text = str(linha.get("dica", ""))
	Catalog.style_label(nome, 12, Color(0.90, 0.88, 0.80, 0.95))
	row.add_child(nome)
	var valor := Label.new()
	valor.name = "StatValue_" + stat_id
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Catalog.style_label(valor, 12, Color(0.98, 0.96, 0.90, 1.0))
	row.add_child(valor)
	_value_labels[stat_id] = valor
	row.gui_input.connect(_on_row_input.bind(stat_id))
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	return row


func _on_row_input(event: InputEvent, stat_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		stat_focused.emit(stat_id)
