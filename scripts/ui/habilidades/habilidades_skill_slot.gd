extends PanelContainer
## Slot visual de uma habilidade: nome, nível 0–3 e botão de upar placeholder.

signal slot_selected(skill_id: String)
signal upgrade_requested(skill_id: String)

const Mock := preload("res://scripts/ui/habilidades/habilidades_mock.gd")
const ThemeKit := preload("res://scripts/ui/habilidades/habilidades_theme.gd")

var skill_id: String = ""
var _skill: Dictionary = {}
var _selected: bool = false
var _passive: bool = false

@onready var _type_lbl: Label = $Body/TypeLabel
@onready var _glyph: Label = $Body/Glyph
@onready var _name_lbl: Label = $Body/NameLabel
@onready var _level_lbl: Label = $Body/LevelRow/LevelLabel
@onready var _pips: HBoxContainer = $Body/LevelRow/Pips
@onready var _upgrade_btn: Button = $Body/UpgradeBtn
@onready var _select_btn: Button = $SelectBtn


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_select_btn.pressed.connect(_on_select_pressed)
	_upgrade_btn.pressed.connect(_on_upgrade_pressed)
	_select_btn.flat = true
	_select_btn.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	_select_btn.add_theme_stylebox_override("normal", empty)
	_select_btn.add_theme_stylebox_override("hover", empty)
	_select_btn.add_theme_stylebox_override("pressed", empty)
	_select_btn.add_theme_stylebox_override("focus", empty)
	_select_btn.add_theme_stylebox_override("disabled", empty)
	_ignore_mouse_except_upgrade(self)
	_upgrade_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_select_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_pips()
	_apply_style()
	if not _skill.is_empty():
		_refresh()


func setup(skill: Dictionary, selected: bool = false) -> void:
	_skill = Mock.copy_skill(skill)
	skill_id = str(_skill.get("id", ""))
	_passive = str(_skill.get("tipo", "")) == "passiva"
	_selected = selected
	name = "PassiveSlot" if _passive else "SkillSlot_%s" % skill_id
	if is_node_ready():
		_refresh()


func set_selected(selected: bool) -> void:
	_selected = selected
	if is_node_ready():
		_apply_style()


func current_level() -> int:
	return int(_skill.get("nivel", 0))


func is_passive() -> bool:
	return _passive


func upgrade_disabled() -> bool:
	return _upgrade_btn.disabled if _upgrade_btn != null else current_level() >= Mock.MAX_LEVEL


func _refresh() -> void:
	var nivel := Mock.clamp_level(int(_skill.get("nivel", 0)))
	_skill["nivel"] = nivel
	_type_lbl.text = Mock.slot_label(str(_skill.get("slot", "")))
	_name_lbl.text = str(_skill.get("nome", "—"))
	_level_lbl.text = "Nv. %d / %d" % [nivel, Mock.MAX_LEVEL]
	_glyph.text = "✦" if _passive else "✧"
	_upgrade_btn.disabled = nivel >= Mock.MAX_LEVEL
	_upgrade_btn.text = "Máximo" if nivel >= Mock.MAX_LEVEL else "Upar"
	_upgrade_btn.tooltip_text = "Nível máximo" if nivel >= Mock.MAX_LEVEL else "Pedir upgrade (placeholder)"
	_refresh_pips(nivel)
	_apply_style()
	ThemeKit.style_label(_type_lbl, false)
	ThemeKit.style_label(_name_lbl, false)
	ThemeKit.style_label(_level_lbl, false)
	_type_lbl.add_theme_color_override("font_color", ThemeKit.PASSIVE_BRIGHT if _passive else ThemeKit.GOLD)
	_name_lbl.add_theme_font_size_override("font_size", 16)
	_glyph.add_theme_font_size_override("font_size", 28)
	_glyph.add_theme_color_override("font_color", ThemeKit.PASSIVE_BRIGHT if _passive else ThemeKit.GOLD_BRIGHT)


func _ensure_pips() -> void:
	if _pips.get_child_count() >= Mock.MAX_LEVEL:
		return
	for child in _pips.get_children():
		_pips.remove_child(child)
		child.queue_free()
	for i in Mock.MAX_LEVEL:
		var pip := ColorRect.new()
		pip.name = "Pip_%d" % (i + 1)
		pip.custom_minimum_size = Vector2(14, 14)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pips.add_child(pip)


func _refresh_pips(nivel: int) -> void:
	_ensure_pips()
	var i := 0
	for child in _pips.get_children():
		if child is ColorRect:
			(child as ColorRect).color = ThemeKit.PIP_ON if i < nivel else ThemeKit.PIP_OFF
		i += 1


func _apply_style() -> void:
	add_theme_stylebox_override("panel", ThemeKit.slot_box(_passive, _selected))
	custom_minimum_size = Vector2(168, 196) if not _passive else Vector2(220, 196)


func _ignore_mouse_except_upgrade(node: Node) -> void:
	if node is Control and node != self and node != _upgrade_btn and node != _select_btn:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_mouse_except_upgrade(child)


func _on_select_pressed() -> void:
	if skill_id == "":
		return
	slot_selected.emit(skill_id)


func _on_upgrade_pressed() -> void:
	if skill_id == "" or current_level() >= Mock.MAX_LEVEL:
		return
	upgrade_requested.emit(skill_id)
