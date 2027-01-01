extends Control
## Painel de Habilidades (estrutura base). Sem lógica de systems.
##
## Instância:
##   var panel := preload("res://scenes/ui/habilidades/HabilidadesPanel.tscn").instantiate()
##   host.add_child(panel)
##   panel.set_class_skills(class_id, skills)
##
## Sinais para systems:
##   class_selected(class_id)
##   skill_selected(class_id, skill_id)
##   skill_upgrade_requested(class_id, skill_id)
##   close_requested()
##
## Métodos:
##   set_current_class(class_id)
##   set_class_skills(class_id, skills)
##   set_skill_level(class_id, skill_id, level)
##   set_skill_points(points)
##   open_panel() / close_panel()

signal class_selected(class_id: String)
signal skill_selected(class_id: String, skill_id: String)
signal skill_upgrade_requested(class_id: String, skill_id: String)
signal close_requested

const Mock := preload("res://scripts/ui/habilidades/habilidades_mock.gd")
const ThemeKit := preload("res://scripts/ui/habilidades/habilidades_theme.gd")
const SlotScene := preload("res://scenes/ui/habilidades/HabilidadesSkillSlot.tscn")

var _catalog: Dictionary = {}
var _class_id: String = "warrior"
var _selected_skill_id: String = ""
var _skill_points: int = 0
var _overlay_host: Node = null

@onready var _dim: ColorRect = $Dim
@onready var _shell: PanelContainer = $Shell
@onready var _title: Label = $Shell/Root/Header/Title
@onready var _points_lbl: Label = $Shell/Root/Header/PointsLabel
@onready var _close_btn: Button = $Shell/Root/Header/CloseBtn
@onready var _class_selector: HBoxContainer = $Shell/Root/ClassSelector
@onready var _active_slots: HBoxContainer = $Shell/Root/Body/Left/ActiveSlots
@onready var _passive_host: HBoxContainer = $Shell/Root/Body/Left/PassiveHost
@onready var _detail_name: Label = $Shell/Root/Body/Detail/DetailCol/DetailName
@onready var _detail_meta: Label = $Shell/Root/Body/Detail/DetailCol/DetailMeta
@onready var _detail_level: Label = $Shell/Root/Body/Detail/DetailCol/DetailLevel
@onready var _detail_desc: Label = $Shell/Root/Body/Detail/DetailCol/DetailDesc
@onready var _detail_upgrade: Button = $Shell/Root/Body/Detail/DetailCol/DetailUpgradeBtn
@onready var _status: Label = $Shell/Root/StatusLabel


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	ThemeKit.apply(self)
	_shell.add_theme_stylebox_override("panel", ThemeKit.panel_box())
	var detail := get_node_or_null("Shell/Root/Body/Detail") as PanelContainer
	if detail != null:
		detail.add_theme_stylebox_override("panel", ThemeKit.detail_box())
	_dim.color = ThemeKit.SCENE_DIM
	ThemeKit.style_label(_title, true)
	ThemeKit.style_label(_points_lbl, false)
	var active_caption := get_node_or_null("Shell/Root/Body/Left/ActiveCaption") as Label
	var passive_caption := get_node_or_null("Shell/Root/Body/Left/PassiveCaption") as Label
	ThemeKit.style_label(active_caption, false)
	ThemeKit.style_label(passive_caption, false)
	if passive_caption != null:
		passive_caption.add_theme_color_override("font_color", ThemeKit.PASSIVE_BRIGHT)
	ThemeKit.style_label(_detail_name, true)
	ThemeKit.style_label(_detail_meta, false)
	ThemeKit.style_label(_detail_level, false)
	ThemeKit.style_label(_detail_desc, false)
	ThemeKit.style_label(_status, false)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_close_btn.pressed.connect(_on_close_pressed)
	_detail_upgrade.pressed.connect(_on_detail_upgrade)
	if _class_selector.has_signal("class_chosen"):
		_class_selector.class_chosen.connect(_on_class_chosen)
	_catalog = Mock.default_catalog()
	_class_selector.set_classes(Mock.class_ids(), _class_id)
	_refresh_points()
	_refresh_slots()
	_status.text = "Placeholder: Upar só emite skill_upgrade_requested. ESC ou Fechar fecha o painel."


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func open_panel() -> void:
	visible = true
	_refresh_slots()


func close_panel() -> void:
	visible = false
	close_requested.emit()
	if _overlay_host != null and is_instance_valid(_overlay_host):
		queue_free()


func set_current_class(class_id: String) -> void:
	var key := class_id.to_lower()
	if not _catalog.has(key) and not Mock.class_ids().has(key):
		return
	_class_id = key
	_selected_skill_id = ""
	if _class_selector.has_method("select_class"):
		_class_selector.select_class(key, false)
	_refresh_slots()


func set_class_skills(class_id: String, skills: Array) -> void:
	var key := class_id.to_lower()
	var rows: Array[Dictionary] = []
	for item in skills:
		if item is Dictionary:
			rows.append(Mock.copy_skill(item as Dictionary))
	_catalog[key] = rows
	if key == _class_id:
		_refresh_slots()


func set_skill_level(class_id: String, skill_id: String, level: int) -> void:
	var key := class_id.to_lower()
	if not _catalog.has(key):
		return
	var rows: Array = _catalog[key]
	for i in rows.size():
		var row: Dictionary = rows[i]
		if str(row.get("id", "")) == skill_id:
			row["nivel"] = Mock.clamp_level(level)
			rows[i] = row
			break
	_catalog[key] = rows
	if key == _class_id:
		_refresh_slots()


func set_skill_points(points: int) -> void:
	_skill_points = maxi(0, points)
	_refresh_points()


func current_class_id() -> String:
	return _class_id


func selected_skill_id() -> String:
	return _selected_skill_id


func displayed_skills() -> Array[Dictionary]:
	return _skills_of(_class_id)


func active_slot_count() -> int:
	return _active_slots.get_child_count() if _active_slots != null else 0


func has_passive_slot() -> bool:
	return _passive_host != null and _passive_host.get_child_count() > 0


func panel_alpha() -> float:
	return ThemeKit.PANEL_ALPHA


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_on_close_pressed()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _on_class_chosen(class_id: String) -> void:
	_class_id = class_id
	_selected_skill_id = ""
	_refresh_slots()
	class_selected.emit(_class_id)


func _on_skill_selected(skill_id: String) -> void:
	_selected_skill_id = skill_id
	_refresh_selection()
	_refresh_detail()
	skill_selected.emit(_class_id, skill_id)


func _on_upgrade_requested(skill_id: String) -> void:
	skill_upgrade_requested.emit(_class_id, skill_id)
	_status.text = "Upgrade pedido: %s / %s (placeholder, systems ainda não ligado)." % [_class_id, skill_id]


func _on_detail_upgrade() -> void:
	if _selected_skill_id == "":
		return
	_on_upgrade_requested(_selected_skill_id)


func _on_close_pressed() -> void:
	close_panel()


func _refresh_slots() -> void:
	_clear_children(_active_slots)
	_clear_children(_passive_host)
	var skills := _skills_of(_class_id)
	if skills.is_empty():
		_status.text = "Nenhuma habilidade nesta classe."
		_refresh_detail()
		return
	if _selected_skill_id != "" and Mock.find_skill(skills, _selected_skill_id).is_empty():
		_selected_skill_id = ""
	var split := Mock.split_slots(skills)
	var active: Array = split.get("active", [])
	var passive: Array = split.get("passive", [])
	if _selected_skill_id == "":
		if active.size() > 0:
			_selected_skill_id = str((active[0] as Dictionary).get("id", ""))
		elif passive.size() > 0:
			_selected_skill_id = str((passive[0] as Dictionary).get("id", ""))
	for i in mini(active.size(), Mock.ACTIVE_SLOT_COUNT):
		_active_slots.add_child(_make_slot(active[i] as Dictionary, false))
	if passive.size() > 0:
		_passive_host.add_child(_make_slot(passive[0] as Dictionary, true))
	_refresh_detail()


func _make_slot(skill: Dictionary, _passive: bool) -> PanelContainer:
	var slot := SlotScene.instantiate() as PanelContainer
	var skill_id := str(skill.get("id", ""))
	slot.setup(skill, skill_id == _selected_skill_id)
	slot.slot_selected.connect(_on_skill_selected)
	slot.upgrade_requested.connect(_on_upgrade_requested)
	return slot


func _refresh_selection() -> void:
	for host in [_active_slots, _passive_host]:
		for child in host.get_children():
			if child.has_method("set_selected"):
				child.set_selected(str(child.get("skill_id")) == _selected_skill_id)


func _refresh_detail() -> void:
	var skill := Mock.find_skill(_skills_of(_class_id), _selected_skill_id)
	if skill.is_empty():
		_detail_name.text = "—"
		_detail_meta.text = Mock.class_label(_class_id)
		_detail_level.text = "Nível —"
		_detail_desc.text = "Selecione uma habilidade."
		_detail_upgrade.disabled = true
		_detail_upgrade.text = "Upar"
		return
	var nivel := int(skill.get("nivel", 0))
	var tipo := "Passiva" if str(skill.get("tipo", "")) == "passiva" else "Ativa"
	_detail_name.text = str(skill.get("nome", "—"))
	_detail_meta.text = "%s · %s · %s" % [
		Mock.class_label(_class_id),
		tipo,
		Mock.slot_label(str(skill.get("slot", ""))),
	]
	_detail_level.text = "Nível %d / %d" % [nivel, Mock.MAX_LEVEL]
	_detail_desc.text = str(skill.get("descricao", ""))
	_detail_upgrade.disabled = nivel >= Mock.MAX_LEVEL
	_detail_upgrade.text = "Nível máximo" if nivel >= Mock.MAX_LEVEL else "Upar habilidade"


func _refresh_points() -> void:
	_points_lbl.text = "Pontos: %d" % _skill_points


func _skills_of(class_id: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not _catalog.has(class_id):
		return Mock.skills_for(class_id)
	for item in _catalog[class_id]:
		if item is Dictionary:
			rows.append(Mock.copy_skill(item as Dictionary))
	return rows


func _clear_children(host: Node) -> void:
	if host == null:
		return
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()
