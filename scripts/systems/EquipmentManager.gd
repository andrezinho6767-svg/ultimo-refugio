extends Node
class_name EquipmentManager
# EquipSys (autoload) — equipamento e personagem do Último Refúgio v99.
# 5 classes, 15 slots, raridades 0..8 e fórmula de stats integrada à forja.

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")

signal changed
signal class_changed(classe: String)

var equipped: Dictionary = {}
var classe: String = "warrior"


func _ready() -> void:
	_ItemStats.ensure_loaded()
	_load_from_save()


func _load_from_save() -> void:
	_ensure_slots()
	_migrate_character()
	if has_node("/root/SaveManager"):
		var saved = get_node("/root/SaveManager").save_data.get("eq", {})
		if saved is Dictionary:
			_apply_saved_equipment(saved)
	_normalize_equipped()


func _ensure_slots() -> void:
	var previous := equipped.duplicate(true)
	equipped.clear()
	for slot in _ItemStats.slot_ids():
		equipped[slot] = {}
	for slot in previous:
		var canon := _ItemStats.canonical_slot(str(slot))
		if equipped.has(canon) and previous[slot] is Dictionary:
			equipped[canon] = previous[slot]


func _migrate_character() -> void:
	var raw := "warrior"
	if has_node("/root/SaveManager"):
		raw = str(get_node("/root/SaveManager").save_data.get("classe", "warrior"))
	var mig: Dictionary = _ItemStats.migrate_class(raw)
	classe = str(mig.get("classe", "warrior"))
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").save_data["classe"] = classe


func _apply_saved_equipment(saved: Dictionary) -> void:
	for slot in saved:
		var canon := _ItemStats.canonical_slot(str(slot))
		if not equipped.has(canon):
			continue
		var item: Variant = saved[slot]
		if item is Dictionary and not (item as Dictionary).is_empty():
			equipped[canon] = (item as Dictionary).duplicate(true)


func _normalize_equipped() -> void:
	for slot in equipped:
		var item: Variant = equipped[slot]
		if item is Dictionary and str(item.get("slot", "")).strip_edges() != "":
			equipped[slot] = _normalize_item(item)


func _normalize_item(item: Dictionary) -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("normalize_item"):
		return forge.normalize_item(item)
	return _ItemStats.normalize_item(item)


func list_classes() -> Array[String]:
	return _ItemStats.class_ids()


func list_slots() -> Array[String]:
	return _ItemStats.slot_ids()


func get_classe() -> String:
	return classe


func set_classe(nova_classe: String) -> bool:
	var mig: Dictionary = _ItemStats.migrate_class(nova_classe)
	var canon := str(mig.get("classe", "warrior"))
	if not _ItemStats.class_ids().has(canon):
		return false
	classe = canon
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").save_data["classe"] = classe
		get_node("/root/SaveManager").store()
	class_changed.emit(classe)
	changed.emit()
	return true


func get_class_data() -> Dictionary:
	if has_node("/root/GameData"):
		var data: Variant = get_node("/root/GameData").classes.get(classe, {})
		if data is Dictionary:
			return data
	return {}


func can_equip(slot: String, item: Dictionary) -> Dictionary:
	if not (item is Dictionary) or item.is_empty():
		return {"ok": false, "reason": "item", "msg": "Item inválido"}
	var item_slot := _ItemStats.canonical_slot(str(item.get("slot", slot)))
	var dest := _ItemStats.canonical_slot(slot)
	if dest == "":
		dest = item_slot
	if not _ItemStats.is_valid_slot(dest):
		return {"ok": false, "reason": "slot", "msg": "Slot inválido"}
	if item_slot != "" and item_slot != dest:
		return {"ok": false, "reason": "slot", "msg": "Item não pertence a este slot"}
	if not _ItemStats.can_class_equip(item, classe):
		return {"ok": false, "reason": "classe", "msg": "Classe incompatível"}
	return {"ok": true, "slot": dest}


func equip(slot: Variant, item: Variant = null) -> bool:
	# API atual: equip(slot: String, item: Dictionary)
	# Compatível com chamadas antigas: equip(inv_index: int) lê o item da bolsa.
	if item == null and (slot is int or slot is float):
		return _equip_from_inventory(int(slot))
	if not (item is Dictionary):
		return false
	var dest := str(slot)
	var check := can_equip(dest, item)
	if not bool(check.get("ok", false)):
		return false
	var canon := str(check.get("slot", dest))
	var prepared: Dictionary = (item as Dictionary).duplicate(true)
	prepared["slot"] = canon
	equipped[canon] = _normalize_item(prepared)
	save()
	changed.emit()
	return true


func _equip_from_inventory(inv_index: int) -> bool:
	if not has_node("/root/SaveManager"):
		return false
	var save_node = get_node("/root/SaveManager")
	var inv: Array = save_node.save_data.get("inv", [])
	if inv_index < 0 or inv_index >= inv.size() or not (inv[inv_index] is Dictionary):
		return false
	var item: Dictionary = inv[inv_index]
	var slot := str(item.get("slot", ""))
	if slot == "":
		return false
	var check := can_equip(slot, item)
	if not bool(check.get("ok", false)):
		return false
	inv.remove_at(inv_index)
	var prev: Dictionary = equipped.get(str(check.get("slot", slot)), {})
	if prev is Dictionary and not prev.is_empty():
		inv.append(prev)
	save_node.save_data["inv"] = inv
	return equip(str(check.get("slot", slot)), item)


func unequip(slot: String) -> Dictionary:
	var canon := _ItemStats.canonical_slot(slot)
	if not equipped.has(canon):
		return {}
	var item = equipped.get(canon, {})
	equipped[canon] = {}
	save()
	changed.emit()
	return item if item is Dictionary else {}


func get_equipped(slot: String) -> Dictionary:
	var canon := _ItemStats.canonical_slot(slot)
	var item: Variant = equipped.get(canon, {})
	return item if item is Dictionary else {}


func save() -> void:
	if has_node("/root/SaveManager"):
		var save_node = get_node("/root/SaveManager")
		save_node.save_data.eq = equipped.duplicate(true)
		save_node.save_data["classe"] = classe
		save_node.store()


func compute_item_stats(item: Dictionary) -> Dictionary:
	# Mantém a fórmula base v99. Bônus avançados (pd, bênção, polimento, grau, espiritual, gemas)
	# entram em effective_item_stats / get_total_stats.
	var prepared := item.duplicate(true)
	_ItemStats.normalize_item(prepared)
	return _ItemStats.compute_item_stats(prepared, true)


func effective_item_stats(item: Dictionary) -> Dictionary:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("effective_stats"):
		return forge.effective_stats(item)
	return compute_item_stats(item)


func item_mult_evo(item: Dictionary) -> float:
	return _ItemStats.mult_evo(item)


func rarity_level(item: Dictionary) -> int:
	return _ItemStats.rarity_level(item)


func get_total_stats() -> Dictionary:
	var total := {"atk": 0, "def": 0, "vida": 0, "vel": 0, "crit": 0}
	var forge := get_node_or_null("/root/ForgeSys")
	for slot in equipped:
		var item = equipped[slot]
		if not (item is Dictionary) or item.is_empty():
			continue
		if str(item.get("slot", "")).strip_edges() == "" and not item.has("stats"):
			continue
		var stats: Dictionary = {}
		if item.has("stats") and item.stats is Dictionary:
			stats = item.stats
		if forge != null and forge.has_method("effective_stats"):
			stats = forge.effective_stats(item)
		elif item.has("stats_base") or item.has("stats"):
			stats = compute_item_stats(item)
		stats = _ItemStats.normalize_stats(stats)
		for k in stats:
			total[k] = int(total.get(k, 0)) + int(stats[k])
	return total


func get_character_stats() -> Dictionary:
	var data := get_class_data()
	var eq := get_total_stats()
	var vida_mult := float(data.get("vida", 1.0))
	var dano_mult := float(data.get("dano", 1.0))
	var vel_mult := float(data.get("vel", 1.0))
	var crit_base := float(data.get("crit", 0.0))
	return {
		"classe": classe,
		"atk": int(roundf(18.0 * dano_mult)) + int(eq.get("atk", 0)),
		"vida": int(roundf(120.0 * vida_mult)) + int(eq.get("vida", 0)),
		"vel": int(eq.get("vel", 0)),
		"speed": 5.2 * vel_mult + float(eq.get("vel", 0)) * 0.1,
		"def": int(eq.get("def", 0)),
		"crit": crit_base + float(eq.get("crit", 0)) * 0.01,
		"equipamento": eq,
		"combate": _combate_exposto(eq),
		"multiplicadores": {
			"dano": dano_mult,
			"vida": vida_mult,
			"vel": vel_mult,
			"crit": crit_base,
		},
	}


func _combate_exposto(eq: Dictionary) -> Dictionary:
	var stats_script := load("res://scripts/systems/CombatStats.gd")
	if stats_script == null:
		return {}
	return stats_script.coletar(classe, eq)


func reload_from_save() -> void:
	_load_from_save()
	changed.emit()
