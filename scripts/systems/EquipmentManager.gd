extends Node
class_name EquipmentManager

signal changed

var equipped: Dictionary = {}


func _ready() -> void:
	_load_from_save()


func _load_from_save() -> void:
	equipped.clear()
	if has_node("/root/GameData"):
		for slot in get_node("/root/GameData").slots:
			equipped[slot] = {}
	if has_node("/root/SaveManager"):
		var saved = get_node("/root/SaveManager").save_data.get("eq", {})
		if saved is Dictionary:
			for slot in saved:
				equipped[slot] = saved[slot]


func equip(slot: String, item: Dictionary) -> void:
	equipped[slot] = item
	save()
	changed.emit()


func unequip(slot: String) -> Dictionary:
	var item = equipped.get(slot, {})
	equipped[slot] = {}
	save()
	changed.emit()
	return item if item is Dictionary else {}


func save() -> void:
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").save_data.eq = equipped
		get_node("/root/SaveManager").store()


func get_total_stats() -> Dictionary:
	var total := {"atk": 0, "def": 0, "vida": 0, "vel": 0, "crit": 0}
	var forge := get_node_or_null("/root/ForgeSys")
	for slot in equipped:
		var item = equipped[slot]
		if item is Dictionary and item.has("stats") and item.stats is Dictionary:
			var stats: Dictionary = item.stats
			if forge != null and forge.has_method("effective_stats"):
				stats = forge.effective_stats(item)
			for k in stats:
				total[k] = int(total.get(k, 0)) + int(stats[k])
	return total
