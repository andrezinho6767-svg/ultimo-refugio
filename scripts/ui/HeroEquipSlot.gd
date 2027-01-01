extends Button
## Slot visual de equipamento. Emite a escolha; não equipa nem lê inventário.

signal slot_chosen(slot_id: String)

const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")

var slot_id: String = ""
var _icon: TextureRect
var _plus: Label
var _caption: Label
var _selected: bool = false
var _class_id: String = "warrior"


func _ready() -> void:
	custom_minimum_size = Vector2(58, 58)
	focus_mode = Control.FOCUS_ALL
	text = ""
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _icon == null:
		_build()
	pressed.connect(_on_pressed)


func setup(id: String, class_id: String = "warrior") -> void:
	slot_id = id
	_class_id = class_id
	name = "EquipSlot_" + id
	if _icon == null:
		_build()
	if _caption != null:
		_caption.text = Catalog.slot_label(id)
	tooltip_text = Catalog.slot_label(id)
	_refresh_icon()
	_apply_style()


func apply_item(data: Dictionary) -> void:
	if _icon == null:
		_build()
	var vazio := bool(data.get("vazio", data.is_empty()))
	var nivel := int(data.get("nivel", 0))
	_plus.text = "" if vazio or nivel <= 0 else "+%d" % nivel
	_icon.modulate = Color(1, 1, 1, 0.35) if vazio else Color.WHITE
	var nome := str(data.get("nome", Catalog.slot_label(slot_id)))
	tooltip_text = "%s — vazio" % Catalog.slot_label(slot_id) if vazio else "%s  +%d" % [nome, nivel]
	_refresh_icon()


func set_class_preview(class_id: String) -> void:
	_class_id = class_id
	_refresh_icon()


func set_selected(on: bool) -> void:
	_selected = on
	_apply_style()


func is_selected() -> bool:
	return _selected


func _build() -> void:
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 6
	_icon.offset_top = 8
	_icon.offset_right = -6
	_icon.offset_bottom = -6
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)

	_plus = Label.new()
	_plus.name = "Plus"
	_plus.position = Vector2(6, 2)
	_plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Catalog.style_label(_plus, 12, Color(1.0, 0.90, 0.55, 1.0))
	add_child(_plus)

	_caption = Label.new()
	_caption.name = "Caption"
	_caption.visible = false
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	_apply_style()


func _refresh_icon() -> void:
	if _icon == null:
		return
	_icon.texture = Catalog.slot_texture(slot_id, _class_id)


func _apply_style() -> void:
	var box := Catalog.slot_box(_selected)
	add_theme_stylebox_override("normal", box)
	add_theme_stylebox_override("hover", Catalog.slot_box(true))
	add_theme_stylebox_override("pressed", Catalog.slot_box(true))
	add_theme_stylebox_override("focus", Catalog.slot_box(true))


func _on_pressed() -> void:
	slot_chosen.emit(slot_id)
