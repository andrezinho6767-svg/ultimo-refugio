extends Control
## Cena isolada para abrir a Loja/Mercado sem passar pelo Lobby.

const Factory := preload("res://scripts/ui/loja/loja_factory.gd")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.name = "PreviewBackdrop"
	bg.color = Color(0.10, 0.12, 0.16, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var pattern := ColorRect.new()
	pattern.name = "PreviewPattern"
	pattern.color = Color(0.16, 0.18, 0.14, 0.55)
	pattern.set_anchors_preset(Control.PRESET_FULL_RECT)
	pattern.offset_left = 80
	pattern.offset_top = 60
	pattern.offset_right = -80
	pattern.offset_bottom = -60
	add_child(pattern)

	var panel := Factory.open_overlay(self)
	if panel != null and panel.has_signal("closed"):
		panel.connect("closed", _on_closed)
	if panel != null and panel.has_signal("open_workshop_requested"):
		panel.connect("open_workshop_requested", _on_workshop)


func _on_closed() -> void:
	var hint := get_node_or_null("ClosedHint") as Label
	if hint == null:
		hint = Label.new()
		hint.name = "ClosedHint"
		hint.text = "Painel fechado. Reabra a cena LojaPreview para testar de novo."
		hint.set_anchors_preset(Control.PRESET_CENTER)
		hint.offset_left = -280
		hint.offset_right = 280
		add_child(hint)


func _on_workshop() -> void:
	print("LOJA_PREVIEW open_workshop_requested")
