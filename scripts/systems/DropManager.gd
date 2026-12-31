extends Node
class_name DropManager
# Sistema de drops e loot

signal item_dropado(item: Dictionary)

func gerar_drop(nivel: int, raridade_min: int = 0) -> Dictionary:
	var item := {
		"nome": "Item Dropado",
		"slot": "arma",
		"forge": 0,
		"raridade": mini(raridade_min + randi() % 3, 8),
		"stats": {"atk": nivel * 2}
	}
	item_dropado.emit(item)
	return item
