extends Node
class_name PetManager
# Sistema de pets/mascotes (6 slots)

signal pet_equipado(slot: int, pet_id: String)

var pets: Array = []
const MAX_SLOTS := 6

func equipar(slot: int, pet_id: String) -> Dictionary:
	if slot < 0 or slot >= MAX_SLOTS:
		return {"success": false, "msg": "Slot inválido"}
	while pets.size() <= slot:
		pets.append("")
	pets[slot] = pet_id
	pet_equipado.emit(slot, pet_id)
	return {"success": true}
