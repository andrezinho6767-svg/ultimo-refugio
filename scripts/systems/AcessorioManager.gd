extends Node
class_name AcessorioManager
# Sistema de acessórios extras

signal acessorio_equipado(slot: String, acessorio_id: String)

var equipados: Dictionary = {}

func equipar(slot: String, acessorio_id: String) -> Dictionary:
	equipados[slot] = acessorio_id
	acessorio_equipado.emit(slot, acessorio_id)
	return {"success": true}
