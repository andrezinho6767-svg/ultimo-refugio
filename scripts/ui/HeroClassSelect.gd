extends PanelContainer
## Seleção visual de classe. Navega entre cartões e emite a escolha.

signal class_previewed(class_id: String)
signal class_confirm_requested(class_id: String)

const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")
const CARD_SCENE := preload("res://scenes/ui/hero/HeroClassCard.tscn")

var _cards: Dictionary = {}
var _desc: Label
var _current: String = "warrior"
var _index: int = 0


func _ready() -> void:
	name = "HeroClassSelect"
	add_theme_stylebox_override("panel", Catalog.inner_box(0.40))
	if _desc == null:
		_build()
	preview_class(_current)


func preview_class(class_id: String) -> void:
	var ids := Catalog.class_ids()
	var key := class_id.strip_edges().to_lower()
	if not ids.has(key):
		key = ids[0]
	_current = key
	_index = ids.find(key)
	for id in _cards.keys():
		var card: Button = _cards[id]
		if card.has_method("set_selected"):
			card.call("set_selected", str(id) == key)
	var info := Catalog.class_by_id(key)
	if _desc != null:
		_desc.text = "%s  ·  %s  ·  %s" % [str(info.get("nome", key)), str(info.get("arma", "")), str(info.get("blurb", ""))]
	class_previewed.emit(key)


func step(delta: int) -> void:
	var ids := Catalog.class_ids()
	if ids.is_empty():
		return
	_index = (_index + delta) % ids.size()
	if _index < 0:
		_index += ids.size()
	preview_class(ids[_index])


func current_class() -> String:
	return _current


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	root.add_child(head)

	var title := Label.new()
	title.name = "ClassTitle"
	title.text = "CLASSE DO HERÓI"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Catalog.style_label(title, 14, Color(1.0, 0.90, 0.55, 1.0))
	head.add_child(title)

	var row := HBoxContainer.new()
	row.name = "ClassRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	root.add_child(row)

	var prev := Button.new()
	prev.name = "ClassPrev"
	prev.text = "<"
	prev.custom_minimum_size = Vector2(28, 48)
	Catalog.style_button(prev, false)
	prev.pressed.connect(func() -> void: step(-1))
	row.add_child(prev)

	for class_id in Catalog.class_ids():
		var card: Button = CARD_SCENE.instantiate() as Button
		card.call("setup", class_id)
		card.connect("class_chosen", _on_card)
		_cards[class_id] = card
		row.add_child(card)

	var nxt := Button.new()
	nxt.name = "ClassNext"
	nxt.text = ">"
	nxt.custom_minimum_size = Vector2(28, 48)
	Catalog.style_button(nxt, false)
	nxt.pressed.connect(func() -> void: step(1))
	row.add_child(nxt)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	root.add_child(foot)

	_desc = Label.new()
	_desc.name = "ClassDesc"
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Catalog.style_label(_desc, 12, Color(0.86, 0.82, 0.72, 0.92))
	foot.add_child(_desc)

	var confirm := Button.new()
	confirm.name = "ClassConfirm"
	confirm.text = "Confirmar classe"
	confirm.custom_minimum_size = Vector2(140, 30)
	Catalog.style_button(confirm, false)
	confirm.pressed.connect(func() -> void: class_confirm_requested.emit(_current))
	foot.add_child(confirm)


func _on_card(class_id: String) -> void:
	preview_class(class_id)
