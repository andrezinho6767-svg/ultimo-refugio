class_name HoldButton
extends Node
## Anexa o modo segurar a um Button existente.
## Clique simples = 1 unidade. Segurar ~0.5s abre o painel de quantidade.

signal unit_requested
signal quantity_requested

const HOLD_SEC := 0.50

var target: Button
var hold_enabled: bool = true
var _holding: bool = false
var _held: float = 0.0
var _opened: bool = false
var _bar: ProgressBar


func attach(btn: Button) -> void:
	target = btn
	name = "HoldButton"
	_ensure_bar()
	set_process(true)
	if not btn.button_down.is_connected(_on_down):
		btn.button_down.connect(_on_down)
	if not btn.button_up.is_connected(_on_up):
		btn.button_up.connect(_on_up)


func _ensure_bar() -> void:
	if target == null:
		return
	_bar = target.get_node_or_null("HoldProgress") as ProgressBar
	if _bar != null:
		return
	_bar = ProgressBar.new()
	_bar.name = "HoldProgress"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_left = 4
	_bar.offset_right = -4
	_bar.offset_top = -6
	_bar.offset_bottom = -1
	_bar.max_value = 1.0
	_bar.value = 0.0
	_bar.show_percentage = false
	_bar.visible = false
	target.add_child(_bar)


func _on_down() -> void:
	if target == null or target.disabled or not hold_enabled:
		return
	_holding = true
	_held = 0.0
	_opened = false
	if _bar != null:
		_bar.visible = true
		_bar.value = 0.0


func _on_up() -> void:
	if _opened:
		_holding = false
		if _bar != null:
			_bar.visible = false
		return
	var was_holding := _holding
	_holding = false
	if _bar != null:
		_bar.visible = false
		_bar.value = 0.0
	if was_holding and _held < HOLD_SEC:
		unit_requested.emit()


func _process(delta: float) -> void:
	if not _holding or _opened:
		return
	_held += delta
	if _bar != null:
		_bar.value = clampf(_held / HOLD_SEC, 0.0, 1.0)
	if _held >= HOLD_SEC:
		_opened = true
		_holding = false
		if _bar != null:
			_bar.visible = false
			_bar.value = 0.0
		quantity_requested.emit()
