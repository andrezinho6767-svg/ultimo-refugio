class_name QuantityPanel
extends Control
## Painel de quantidade: atalhos 1/10/50/Metade/Máximo, slider e campo numérico.
## quantidade.js do original v99 não está no repositório; o comportamento segue a diretriz.

signal confirmed(amount: int)
signal cancelled

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")

var _title: Label
var _cost: Label
var _slider: HSlider
var _spin: SpinBox
var _max_btn_row: HBoxContainer
var _syncing: bool = false
var _max_value: int = 1
var _unit_cost: int = 0
var _cost_suffix: String = "ouro"
var _max_cb: Callable = Callable()
var _cost_cb: Callable = Callable()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_cancel()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func open_for(title: String, max_cb: Callable, cost_cb: Callable = Callable(), unit_cost: int = 0, cost_suffix: String = "ouro") -> void:
	_max_cb = max_cb
	_cost_cb = cost_cb
	_unit_cost = unit_cost
	_cost_suffix = cost_suffix
	_title.text = title
	_apply_modal_style()
	_refresh_max()
	_set_amount(1 if _max_value >= 1 else 0)
	visible = true
	move_to_front()
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.14)
	_spin.get_line_edit().grab_focus()


func current_amount() -> int:
	return int(_spin.value)


func max_amount() -> int:
	return _max_value


func apply_shortcut(kind: String) -> void:
	_refresh_max()
	match kind:
		"1":
			_set_amount(1)
		"10":
			_set_amount(10)
		"50":
			_set_amount(50)
		"half", "metade":
			_set_amount(maxi(1, int(_max_value / 2.0)) if _max_value > 0 else 0)
		"max", "maximo":
			_set_amount(_max_value)
		_:
			pass


func set_amount(value: int) -> void:
	_set_amount(value)


func confirm() -> void:
	_confirm()


func cancel() -> void:
	_cancel()


func _apply_modal_style() -> void:
	var panel := get_node_or_null("Panel") as Panel
	if panel == null:
		return
	var box := ThemeKit.panel_box(0.30)
	box.bg_color = Color(0.09, 0.09, 0.12, 0.30)
	panel.add_theme_stylebox_override("panel", box)
	modulate = Color.WHITE
	self_modulate = Color.WHITE


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.02, 0.04, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_cancel()
	)
	add_child(dim)

	var panel := Panel.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_top = -180
	panel.offset_right = 260
	panel.offset_bottom = 180
	var box := ThemeKit.panel_box(0.30)
	box.bg_color = Color(0.08, 0.08, 0.11, 0.30)
	panel.add_theme_stylebox_override("panel", box)
	add_child(panel)

	_title = Label.new()
	_title.name = "Title"
	_title.text = "Quantidade"
	_title.position = Vector2(16, 12)
	_title.size = Vector2(440, 28)
	ThemeKit.style_label(_title, true)
	panel.add_child(_title)

	_max_btn_row = HBoxContainer.new()
	_max_btn_row.name = "Shortcuts"
	_max_btn_row.position = Vector2(16, 52)
	_max_btn_row.size = Vector2(488, 40)
	_max_btn_row.add_theme_constant_override("separation", 8)
	panel.add_child(_max_btn_row)
	_add_shortcut("+1", "1")
	_add_shortcut("+10", "10")
	_add_shortcut("+50", "50")
	_add_shortcut("Metade", "half")
	_add_shortcut("Máximo", "max")

	_slider = HSlider.new()
	_slider.name = "Slider"
	_slider.position = Vector2(16, 108)
	_slider.size = Vector2(488, 24)
	_slider.min_value = 0
	_slider.max_value = 1
	_slider.step = 1
	_slider.value_changed.connect(_on_slider)
	panel.add_child(_slider)

	_spin = SpinBox.new()
	_spin.name = "Amount"
	_spin.position = Vector2(16, 144)
	_spin.size = Vector2(160, 36)
	_spin.min_value = 0
	_spin.max_value = 1
	_spin.step = 1
	_spin.value_changed.connect(_on_spin)
	panel.add_child(_spin)
	var line := _spin.get_line_edit()
	if line != null:
		line.add_theme_font_size_override("font_size", Scale.FONT_MIN)

	_cost = Label.new()
	_cost.name = "Cost"
	_cost.position = Vector2(188, 148)
	_cost.size = Vector2(276, 28)
	ThemeKit.style_label(_cost, false)
	panel.add_child(_cost)

	var confirm_btn := Button.new()
	confirm_btn.name = "ConfirmBtn"
	confirm_btn.text = "Confirmar"
	confirm_btn.position = Vector2(16, 200)
	confirm_btn.size = Vector2(230, 40)
	ThemeKit.style_button(confirm_btn, true)
	confirm_btn.pressed.connect(_confirm)
	panel.add_child(confirm_btn)

	var cancel_btn := Button.new()
	cancel_btn.name = "CancelBtn"
	cancel_btn.text = "Cancelar"
	cancel_btn.position = Vector2(266, 200)
	cancel_btn.size = Vector2(230, 40)
	ThemeKit.style_button(cancel_btn, false)
	cancel_btn.pressed.connect(_cancel)
	panel.add_child(cancel_btn)


func _add_shortcut(caption: String, kind: String) -> void:
	var b := Button.new()
	b.name = "Qty_%s" % kind
	b.text = caption
	b.custom_minimum_size = Vector2(84, 36)
	ThemeKit.style_button(b, false)
	b.pressed.connect(func() -> void: apply_shortcut(kind))
	_max_btn_row.add_child(b)


func _refresh_max() -> void:
	var mx := 0
	if _max_cb.is_valid():
		mx = int(_max_cb.call())
	_max_value = maxi(0, mx)
	_slider.max_value = maxi(1, _max_value)
	_spin.max_value = maxi(1, _max_value)
	_slider.editable = _max_value > 0
	_spin.editable = _max_value > 0


func _set_amount(value: int) -> void:
	_refresh_max()
	var v := clampi(value, 0 if _max_value <= 0 else 1, _max_value)
	_syncing = true
	_slider.value = v
	_spin.value = v
	_syncing = false
	_refresh_cost()


func _on_slider(value: float) -> void:
	if _syncing:
		return
	_set_amount(int(value))


func _on_spin(value: float) -> void:
	if _syncing:
		return
	_set_amount(int(value))


func _refresh_cost() -> void:
	var amount := int(_spin.value)
	var total := _unit_cost * amount
	if _cost_cb.is_valid():
		total = int(_cost_cb.call(amount))
	_cost.text = "Custo total: %d %s" % [total, _cost_suffix]
	var confirm_btn := get_node_or_null("Panel/ConfirmBtn") as Button
	if confirm_btn != null:
		confirm_btn.disabled = amount < 1 or amount > _max_value


func _confirm() -> void:
	var amount := int(_spin.value)
	if amount < 1 or amount > _max_value:
		return
	visible = false
	confirmed.emit(amount)


func _cancel() -> void:
	visible = false
	cancelled.emit()
