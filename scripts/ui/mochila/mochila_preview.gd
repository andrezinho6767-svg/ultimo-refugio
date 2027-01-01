extends Control
## Cena isolada para abrir a Mochila sem passar pelo Lobby.

const Factory := preload("res://scripts/ui/mochila/mochila_factory.gd")
const ThemeKit := preload("res://scripts/ui/mochila/mochila_theme.gd")
const Model := preload("res://scripts/ui/mochila/mochila_item_model.gd")

var _panel: Control
var _reopen: Button
var _hint: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	_open_panel()


func _build_backdrop() -> void:
	var bg := ColorRect.new()
	bg.name = "PreviewBG"
	bg.color = Color(0.18, 0.28, 0.34, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Faixas contrastantes para a transparência ~30% (alpha 0.70) ficar visível no preview.
	var band_a := ColorRect.new()
	band_a.name = "PreviewBandA"
	band_a.color = Color(0.42, 0.28, 0.16, 1.0)
	band_a.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	band_a.offset_right = 220
	add_child(band_a)
	var band_b := ColorRect.new()
	band_b.name = "PreviewBandB"
	band_b.color = Color(0.16, 0.34, 0.28, 1.0)
	band_b.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	band_b.offset_left = -220
	add_child(band_b)

	var stripe := ColorRect.new()
	stripe.name = "PreviewStripe"
	stripe.color = Color(0.22, 0.18, 0.12, 1.0)
	stripe.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	stripe.offset_top = -86
	add_child(stripe)

	_hint = Label.new()
	_hint.name = "PreviewHint"
	_hint.text = "Preview isolado da Mochila — o Lobby ainda não abre este painel."
	_hint.position = Vector2(24, 18)
	ThemeKit.style_label(_hint, false, true)
	add_child(_hint)

	_reopen = Button.new()
	_reopen.name = "ReopenBtn"
	_reopen.text = "Reabrir Mochila"
	_reopen.visible = false
	_reopen.set_anchors_preset(Control.PRESET_CENTER)
	_reopen.offset_left = -110
	_reopen.offset_right = 110
	_reopen.offset_top = -20
	_reopen.offset_bottom = 20
	ThemeKit.style_button(_reopen, true)
	_reopen.pressed.connect(_open_panel)
	add_child(_reopen)


func _open_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = Factory.instantiate_panel()
	if _panel == null:
		_hint.text = "Falha ao instanciar MochilaPanel."
		return
	add_child(_panel)
	if _panel.has_method("set_items"):
		_panel.call("set_items", Model.mock_items())
	if _panel.has_signal("closed"):
		_panel.connect("closed", _on_panel_closed)
	if _panel.has_signal("item_equip_requested"):
		_panel.connect("item_equip_requested", _on_equip)
	if _panel.has_signal("item_unequip_requested"):
		_panel.connect("item_unequip_requested", _on_unequip)
	if _panel.has_signal("item_break_requested"):
		_panel.connect("item_break_requested", _on_break)
	_reopen.visible = false
	_hint.visible = false


func _on_panel_closed() -> void:
	_reopen.visible = true
	_hint.visible = true
	_hint.text = "Painel fechado. Use Reabrir Mochila para testar de novo."


func _on_equip(id: String) -> void:
	print("PREVIEW equip ", id)


func _on_unequip(id: String) -> void:
	print("PREVIEW unequip ", id)


func _on_break(id: String) -> void:
	print("PREVIEW break ", id)
