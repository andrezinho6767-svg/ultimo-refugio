extends SceneTree
## Garante que ItemSlot.tscn instancia um slot utilizável e que Bag/Forge populam a grade.
## Reproduz o Nil de `instantiate() as ItemSlotButton`.

const ItemSlotFactory := preload("res://scripts/ui/ItemSlotFactory.gd")
const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")

var passed := 0
var failed := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await process_frame

	var item_script := load("res://scripts/inventory/ItemData.gd") as GDScript
	check(item_script != null and item_script.can_instantiate(), "ItemData.gd compila e pode instanciar")
	var slot_script := load("res://scripts/ui/ItemSlotButton.gd") as GDScript
	check(slot_script != null and slot_script.can_instantiate(), "ItemSlotButton.gd compila e pode instanciar")
	var tip_script := load("res://scripts/ui/ItemTooltip.gd") as GDScript
	check(tip_script != null and tip_script.can_instantiate(), "ItemTooltip.gd compila e pode instanciar")

	var packed := load("res://scenes/ui/ItemSlot.tscn") as PackedScene
	check(packed != null, "ItemSlot.tscn carrega")
	var raw := packed.instantiate() if packed != null else null
	check(raw != null, "ItemSlot.tscn instancia")
	if raw != null:
		check(raw is Button, "Root de ItemSlot.tscn é Button")
		var scr: Variant = raw.get_script()
		check(scr != null and str(scr.resource_path) == "res://scripts/ui/ItemSlotButton.gd",
			"Root de ItemSlot.tscn usa ItemSlotButton.gd")
		check(raw.has_method("setup_item") and raw.has_method("setup_empty"),
			"Root expõe setup_item/setup_empty")
		var casted = raw as ItemSlotButton
		check(casted != null, "cast instantiate() as ItemSlotButton não é Nil")
		check(raw.has_method("setup_item"), "mesmo sem class_name, o root continua sendo o slot")
		raw.free()

	var factory_slot := ItemSlotFactory.instantiate_slot()
	check(factory_slot != null and factory_slot.has_method("setup_item"),
		"ItemSlotFactory devolve slot com setup_item")
	if factory_slot != null:
		var sample = ItemDataScript.from_dict({
			"nome": "Espada de Ferro", "slot": "arma", "stats": {"atk": 12}, "raridade": "comum"
		}, 0)
		factory_slot.setup_item(sample, 0, "inv", false)
		check(factory_slot.item_data != null and str(factory_slot.item_data.nome) == "Espada de Ferro",
			"Slot aceita ItemData normalizado")
		factory_slot.free()

	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	check(save != null, "SaveManager presente")
	check(inv != null, "InventorySys presente")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()

	var bag_ps := load("res://scenes/ui/Bag.tscn") as PackedScene
	check(bag_ps != null, "Bag.tscn carrega")
	if bag_ps != null:
		var bag := bag_ps.instantiate()
		root.add_child(bag)
		await process_frame
		await process_frame
		await process_frame
		var bag_slots := _count_ready_slots(bag)
		check(bag_slots >= 24, "BagUI populou slots utilizáveis (%d)" % bag_slots)
		bag.queue_free()
		await process_frame

	var forge_ps := load("res://scenes/forge/Forge.tscn") as PackedScene
	check(forge_ps != null, "Forge.tscn carrega")
	if forge_ps != null:
		var forge := forge_ps.instantiate()
		root.add_child(forge)
		await process_frame
		await process_frame
		await process_frame
		var forge_slots := _count_ready_slots(forge)
		check(forge_slots > 0, "ForgePanel populou slots utilizáveis (%d)" % forge_slots)
		forge.queue_free()
		await process_frame

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _count_ready_slots(node: Node) -> int:
	var n := 0
	if node.has_method("setup_item") and node.has_method("setup_empty"):
		n += 1
	for child in node.get_children():
		n += _count_ready_slots(child)
	return n
