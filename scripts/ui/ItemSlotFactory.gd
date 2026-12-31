extends RefCounted
class_name ItemSlotFactory
## Instancia ItemSlot.tscn e garante um slot com setup_item/setup_empty.
## O cast `instantiate() as ItemSlotButton` devolve Nil quando o script do root
## não compilou ou não foi anexado. Este helper reanexa o script e falha com erro claro.

const SLOT_SCENE_PATH := "res://scenes/ui/ItemSlot.tscn"
const SLOT_SCRIPT_PATH := "res://scripts/ui/ItemSlotButton.gd"
const TIP_SCENE_PATH := "res://scenes/ui/ItemTooltip.tscn"
const TIP_SCRIPT_PATH := "res://scripts/ui/ItemTooltip.gd"


static func instantiate_slot() -> Button:
	return _instantiate_with_script(SLOT_SCENE_PATH, SLOT_SCRIPT_PATH, "setup_item") as Button


static func instantiate_tooltip() -> PanelContainer:
	return _instantiate_with_script(TIP_SCENE_PATH, TIP_SCRIPT_PATH, "show_item") as PanelContainer


static func _instantiate_with_script(scene_path: String, script_path: String, required_method: String) -> Node:
	if not ResourceLoader.exists(scene_path):
		push_error("ItemSlotFactory: cena ausente %s" % scene_path)
		return null
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("ItemSlotFactory: falha ao carregar %s" % scene_path)
		return null
	var node := packed.instantiate()
	if node == null:
		push_error("ItemSlotFactory: instantiate devolveu nulo para %s" % scene_path)
		return null
	if node.has_method(required_method):
		return node
	var script := load(script_path)
	if script == null:
		push_error("ItemSlotFactory: script ausente %s" % script_path)
		node.free()
		return null
	if script is GDScript and not (script as GDScript).can_instantiate():
		var err := (script as GDScript).reload()
		if err != OK or not (script as GDScript).can_instantiate():
			push_error("ItemSlotFactory: %s não compilou (erro %s). O slot ficaria sem script e o cast as ItemSlotButton viraria Nil." % [script_path, str(err)])
			node.free()
			return null
	node.set_script(script)
	if not node.has_method(required_method):
		push_error("ItemSlotFactory: %s instanciou %s sem %s" % [scene_path, node.get_class(), required_method])
		node.free()
		return null
	return node
