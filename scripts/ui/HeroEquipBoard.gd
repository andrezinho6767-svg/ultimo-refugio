extends PanelContainer
## Quadro de slots ao redor do retrato. Seleção visual; systems ligam os itens depois.

signal slot_selected(slot_id: String)
signal pose_selected(pose_id: String)

const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")
const SLOT_SCENE := preload("res://scenes/ui/hero/HeroEquipSlot.tscn")

var _slots: Dictionary = {}
var _portrait: TextureRect
var _class_lbl: Label
var _selected_slot: String = ""
var _pose: String = "auto"
var _class_id: String = "warrior"
var _pose_btns: Dictionary = {}
var _equipment: Dictionary = {}


func _ready() -> void:
	name = "HeroEquipBoard"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", Catalog.inner_box(0.36))
	if _portrait == null:
		_build()
	apply_equipment(Catalog.placeholder_equipment())
	preview_class(_class_id)
	select_pose(_pose)


func apply_equipment(slots: Dictionary) -> void:
	_equipment = slots.duplicate(true)
	if _slots.is_empty():
		_build()
	for slot_id in _slots.keys():
		var slot: Button = _slots[slot_id]
		var data: Dictionary = slots.get(slot_id, {"vazio": true})
		if slot.has_method("apply_item"):
			slot.call("apply_item", data)


func preview_class(class_id: String) -> void:
	_class_id = class_id
	if _portrait == null:
		_build()
	_portrait.texture = Catalog.portrait_texture(class_id)
	var info := Catalog.class_by_id(class_id)
	_class_lbl.text = str(info.get("nome", class_id))
	for slot_id in _slots.keys():
		var slot: Button = _slots[slot_id]
		if slot.has_method("set_class_preview"):
			slot.call("set_class_preview", class_id)


func select_slot(slot_id: String) -> void:
	_selected_slot = slot_id
	for id in _slots.keys():
		var slot: Button = _slots[id]
		if slot.has_method("set_selected"):
			slot.call("set_selected", str(id) == slot_id)
	if slot_id != "":
		slot_selected.emit(slot_id)


func selected_slot() -> String:
	return _selected_slot


func select_pose(pose_id: String) -> void:
	_pose = pose_id
	for id in _pose_btns.keys():
		Catalog.style_button(_pose_btns[id] as Button, str(id) == pose_id)
	pose_selected.emit(pose_id)


func current_pose() -> String:
	return _pose


func slot_ids() -> Array:
	return _slots.keys()


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var title := Label.new()
	title.name = "EquipTitle"
	title.text = "EQUIPAMENTOS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Catalog.style_label(title, 14, Color(1.0, 0.90, 0.55, 1.0))
	root.add_child(title)

	var stage := HBoxContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_constant_override("separation", 8)
	root.add_child(stage)

	stage.add_child(_slot_column("LeftSlots", Catalog.LEFT_SLOTS))

	var portrait_host := VBoxContainer.new()
	portrait_host.name = "PortraitHost"
	portrait_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_host.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(portrait_host)

	_portrait = TextureRect.new()
	_portrait.name = "HeroPortrait"
	_portrait.custom_minimum_size = Vector2(96, 96)
	_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.visible = false
	portrait_host.add_child(_portrait)

	_class_lbl = Label.new()
	_class_lbl.name = "PortraitClass"
	_class_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Catalog.style_label(_class_lbl, 14, Color(1.0, 0.90, 0.55, 1.0))
	portrait_host.add_child(_class_lbl)

	stage.add_child(_slot_column("RightSlots", Catalog.RIGHT_SLOTS))

	var bottom := HBoxContainer.new()
	bottom.name = "BottomSlots"
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 6)
	root.add_child(bottom)
	for slot_id in Catalog.BOTTOM_SLOTS:
		bottom.add_child(_make_slot(slot_id))

	var poses := HBoxContainer.new()
	poses.name = "PoseRow"
	poses.alignment = BoxContainer.ALIGNMENT_CENTER
	poses.add_theme_constant_override("separation", 6)
	root.add_child(poses)
	for pose in Catalog.POSES:
		var btn := Button.new()
		var pose_id := str(pose.get("id", ""))
		btn.name = "Pose_" + pose_id
		btn.text = str(pose.get("label", pose_id))
		btn.custom_minimum_size = Vector2(78, 28)
		Catalog.style_button(btn, pose_id == _pose)
		btn.pressed.connect(select_pose.bind(pose_id))
		_pose_btns[pose_id] = btn
		poses.add_child(btn)


func _slot_column(node_name: String, ids: Array) -> Control:
	var col := VBoxContainer.new()
	col.name = node_name
	col.add_theme_constant_override("separation", 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	for slot_id in ids:
		col.add_child(_make_slot(str(slot_id)))
	return col


func _make_slot(slot_id: String) -> Control:
	var slot: Button = SLOT_SCENE.instantiate() as Button
	slot.call("setup", slot_id, _class_id)
	slot.connect("slot_chosen", select_slot)
	_slots[slot_id] = slot
	return slot
