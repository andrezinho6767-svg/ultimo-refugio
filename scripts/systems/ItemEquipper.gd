extends Node
class_name ItemEquipper
# Equipa, desequipa (trocando o item anterior para a bolsa) e vende itens da bolsa.

const RARITY_MULT := {
	"comum": 1.0,
	"incomum": 1.5,
	"raro": 2.2,
	"epico": 3.2,
	"lendario": 5.0,
}


func equip_from_inventory(inv_index: int, slot: String) -> bool:
	if not has_node("/root/SaveManager") or not has_node("/root/EquipSys"):
		return false
	var save = get_node("/root/SaveManager")
	var inv = save.save_data.get("inv", [])
	if inv_index < 0 or inv_index >= inv.size():
		return false
	var item = inv[inv_index]
	if not (item is Dictionary):
		return false
	if item.get("slot", "") != slot and item.get("slot", "") != "":
		return false
	inv.remove_at(inv_index)
	var eq = get_node("/root/EquipSys")
	# Se já havia item no slot, devolve à bolsa (antes era perdido)
	var prev = eq.equipped.get(slot, {})
	if prev is Dictionary and not prev.is_empty():
		inv.append(prev)
	eq.equip(slot, item)
	save.store()
	return true


func unequip_to_inventory(slot: String) -> bool:
	if not has_node("/root/SaveManager") or not has_node("/root/EquipSys"):
		return false
	var item = get_node("/root/EquipSys").unequip(slot)
	if item.is_empty():
		return false
	var save = get_node("/root/SaveManager")
	if not (save.save_data.get("inv", null) is Array):
		save.save_data.inv = []
	save.save_data.inv.append(item)
	save.store()
	return true


func sell_value(item: Dictionary) -> int:
	if str(item.get("slot", "")) == "":
		return 15  # consumível
	var base := 25 + int(item.get("forge", 0)) * 20
	var stats = item.get("stats", {})
	if stats is Dictionary:
		for k in stats:
			base += int(stats[k]) * 3
	var ItemStatsScript := preload("res://scripts/systems/ItemStats.gd")
	var evo := float(ItemStatsScript.mult_evo(item))
	var rar := str(item.get("raridade", item.get("qualidade", "comum"))).to_lower()
	var legado := float(RARITY_MULT.get(rar, 1.0))
	return maxi(10, int(roundf(base * maxf(evo, legado))))


func sell_from_inventory(inv_index: int) -> int:
	if not has_node("/root/SaveManager"):
		return 0
	var save = get_node("/root/SaveManager")
	var inv = save.save_data.get("inv", [])
	if inv_index < 0 or inv_index >= inv.size() or not (inv[inv_index] is Dictionary):
		return 0
	var val := sell_value(inv[inv_index])
	inv.remove_at(inv_index)
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) + val
	save.store()
	return val
