extends Button
## Cartão visual de classe. Só destaca a seleção; não grava save.

signal class_chosen(class_id: String)

const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")

var class_id: String = ""
var _portrait: TextureRect
var _nome: Label
var _papel: Label
var _selected: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(64, 46)
	focus_mode = Control.FOCUS_ALL
	text = ""
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _portrait == null:
		_build()
	pressed.connect(_on_pressed)


func setup(id: String) -> void:
	class_id = id
	name = "ClassCard_" + id
	if _portrait == null:
		_build()
	var info := Catalog.class_by_id(id)
	_nome.text = str(info.get("nome", id)).to_upper()
	_papel.text = str(info.get("papel", ""))
	_portrait.texture = Catalog.portrait_texture(id)
	tooltip_text = "%s — %s" % [str(info.get("nome", id)), str(info.get("arma", ""))]
	_apply_style()


func set_selected(on: bool) -> void:
	_selected = on
	_apply_style()


func is_selected() -> bool:
	return _selected


func _build() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 4
	col.offset_top = 4
	col.offset_right = -4
	col.offset_bottom = -4
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	add_child(col)

	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.custom_minimum_size = Vector2(0, 32)
	_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_portrait)

	_nome = Label.new()
	_nome.name = "Nome"
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Catalog.style_label(_nome, 10, Color(0.96, 0.93, 0.84, 1.0))
	_nome.clip_text = true
	_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_nome)

	_papel = Label.new()
	_papel.name = "Papel"
	_papel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Catalog.style_label(_papel, 10, Color(0.78, 0.74, 0.66, 0.88))
	col.add_child(_papel)
	_apply_style()


func _apply_style() -> void:
	var box := Catalog.selected_box() if _selected else Catalog.inner_box(0.50)
	add_theme_stylebox_override("normal", box)
	add_theme_stylebox_override("hover", Catalog.selected_box())
	add_theme_stylebox_override("pressed", Catalog.selected_box())
	add_theme_stylebox_override("focus", Catalog.selected_box())
	if _nome != null:
		_nome.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55, 1.0) if _selected else Color(0.96, 0.93, 0.84, 1.0))


func _on_pressed() -> void:
	class_chosen.emit(class_id)
