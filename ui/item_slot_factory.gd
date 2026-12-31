class_name ItemSlotFactory
extends RefCounted
## Instancia ItemSlot.tscn sem cast forçado. Se o script do root falhar,
## avisa e devolve null em vez de derrubar a Mochila ou a Forja.

const SLOT_SCENE := preload("res://scenes/ui/ItemSlot.tscn")
const SLOT_MIN := Vector2(80, 80)


static func create() -> Button:
	var node := SLOT_SCENE.instantiate()
	if node == null:
		push_warning("ItemSlotFactory: ItemSlot.tscn não instanciou")
		return null
	if not node.has_method("setup_item") or not node.has_method("setup_empty"):
		push_warning("ItemSlotFactory: o root de ItemSlot.tscn não tem o script ItemSlotButton")
		node.queue_free()
		return null
	var slot := node as Button
	if slot == null:
		push_warning("ItemSlotFactory: root de ItemSlot.tscn não é Button")
		node.queue_free()
		return null
	slot.custom_minimum_size = SLOT_MIN
	return slot
