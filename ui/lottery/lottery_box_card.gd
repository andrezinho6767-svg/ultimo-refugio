extends Button
## Cartão visual de uma das 4 caixas da Loteria.
## Clique seleciona. Segurar abre o painel de quantidade.

signal box_selected(box_id: String)
signal box_hold(box_id: String)

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Catalog := preload("res://ui/lottery/lottery_catalog.gd")
const HoldScript := preload("res://ui/quantity/hold_button.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")

var box_id: String = "comum"
var _icon: TextureRect
var _name_lbl: Label
var _price_lbl: Label
var _range_lbl: Label
var _hold: Node
var _selected: bool = false


func setup(id: String) -> void:
	box_id = id
	name = "Box_%s" % id
	toggle_mode = false
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(148, 142)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_build()
	refresh(false)
	_hold = HoldScript.new()
	add_child(_hold)
	_hold.call("attach", self)
	_hold.connect("unit_requested", _on_unit)
	_hold.connect("quantity_requested", _on_hold)


func refresh(selected: bool) -> void:
	_selected = selected
	var box := Catalog.box_by_id(box_id)
	var rarity := str(box.get("rarity", "comum"))
	var border := Catalog.rarity_color(rarity)
	add_theme_stylebox_override("normal", ThemeKit.slot_box(border, selected))
	add_theme_stylebox_override("hover", ThemeKit.slot_box(ThemeKit.GOLD_BRIGHT, true))
	add_theme_stylebox_override("pressed", ThemeKit.slot_box(ThemeKit.GOLD_BRIGHT, true))
	add_theme_stylebox_override("focus", ThemeKit.slot_box(border, selected))
	add_theme_stylebox_override("disabled", ThemeKit.slot_box(border, false))
	if _name_lbl != null:
		_name_lbl.text = str(box.get("nome", box_id))
		_name_lbl.add_theme_color_override("font_color", Catalog.rarity_color(rarity))
	if _price_lbl != null:
		_price_lbl.text = "%d cristais" % Catalog.cost_of(box_id)
	if _range_lbl != null:
		_range_lbl.text = Catalog.range_label(box_id)
	if _icon != null:
		_icon.modulate = Color(1, 1, 1, 1) if selected else Color(0.92, 0.92, 0.94, 0.92)
	pivot_offset = size * 0.5
	scale = Vector2(1.04, 1.04) if selected else Vector2.ONE


func pulse() -> void:
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.10, 1.10), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(1.04, 1.04) if _selected else Vector2.ONE, 0.16)


func _build() -> void:
	var col := VBoxContainer.new()
	col.name = "CardBody"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 6
	col.offset_top = 6
	col.offset_right = -6
	col.offset_bottom = -8
	col.add_theme_constant_override("separation", 2)
	add_child(col)

	_icon = TextureRect.new()
	_icon.name = "BoxIcon"
	_icon.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.texture = Icons.texture_for_material("caixa")
	col.add_child(_icon)

	_name_lbl = Label.new()
	_name_lbl.name = "BoxName"
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_name_lbl, true)
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_name_lbl)

	_price_lbl = Label.new()
	_price_lbl.name = "BoxPrice"
	_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_price_lbl, false)
	_price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_price_lbl)

	_range_lbl = Label.new()
	_range_lbl.name = "BoxRange"
	_range_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_range_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_range_lbl.clip_text = true
	ThemeKit.style_label(_range_lbl, false)
	_range_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_range_lbl)


func _on_unit() -> void:
	box_selected.emit(box_id)
	pulse()


func _on_hold() -> void:
	box_hold.emit(box_id)
