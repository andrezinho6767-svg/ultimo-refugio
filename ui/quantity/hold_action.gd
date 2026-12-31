class_name HoldAction
extends RefCounted
## Componente reutilizável: clique curto = 1 ação, segurar abre quantidade.
## Não altera sistemas; só liga HoldButton a um Button existente.

const HoldScript := preload("res://ui/quantity/hold_button.gd")


static func attach(btn: Button, on_unit: Callable, on_quantity: Callable) -> Node:
	if btn == null:
		return null
	var hold: Node = btn.get_node_or_null("HoldButton")
	if hold == null:
		hold = HoldScript.new()
		btn.add_child(hold)
		hold.call("attach", btn)
	if on_unit.is_valid() and hold.has_signal("unit_requested") and not hold.is_connected("unit_requested", on_unit):
		hold.connect("unit_requested", on_unit)
	if on_quantity.is_valid() and hold.has_signal("quantity_requested") and not hold.is_connected("quantity_requested", on_quantity):
		hold.connect("quantity_requested", on_quantity)
	return hold


static func disconnect_pressed(btn: Button) -> void:
	if btn == null:
		return
	for conn in btn.pressed.get_connections():
		btn.pressed.disconnect(conn.callable)
