extends HBoxContainer
## Seletor de classe próprio do painel de Habilidades.
## Pode ser unificado depois com o seletor do painel Herói.

signal class_chosen(class_id: String)

const Mock := preload("res://scripts/ui/habilidades/habilidades_mock.gd")
const ThemeKit := preload("res://scripts/ui/habilidades/habilidades_theme.gd")

var _class_ids: PackedStringArray = PackedStringArray()
var _current: String = "warrior"
var _buttons: Dictionary = {}


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	alignment = BoxContainer.ALIGNMENT_CENTER
	if _class_ids.is_empty():
		set_classes(Mock.class_ids(), _current)


func set_classes(class_ids: PackedStringArray, current_id: String = "") -> void:
	_class_ids = class_ids
	_rebuild()
	var pick := current_id if current_id != "" else _current
	if not _class_ids.has(pick) and _class_ids.size() > 0:
		pick = _class_ids[0]
	select_class(pick, false)


func select_class(class_id: String, emit_signal: bool = false) -> void:
	var key := class_id.to_lower()
	if not _class_ids.has(key):
		return
	_current = key
	_refresh_styles()
	if emit_signal:
		class_chosen.emit(_current)


func current_class_id() -> String:
	return _current


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	for class_id in _class_ids:
		var btn := Button.new()
		btn.name = "Class_%s" % class_id
		btn.text = Mock.class_label(class_id)
		btn.custom_minimum_size = Vector2(132, 40)
		btn.focus_mode = Control.FOCUS_ALL
		btn.pressed.connect(_on_pressed.bind(class_id))
		add_child(btn)
		_buttons[class_id] = btn
	_refresh_styles()


func _refresh_styles() -> void:
	for class_id in _buttons.keys():
		var btn := _buttons[class_id] as Button
		ThemeKit.style_button(btn, str(class_id) == _current)


func _on_pressed(class_id: String) -> void:
	if class_id == _current:
		return
	select_class(class_id, true)
