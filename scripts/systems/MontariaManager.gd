extends Node
class_name MontariaManager
# Sistema de montarias

signal montaria_equipada(montaria_id: String)

var equipada: String = ""

func equipar(montaria_id: String) -> Dictionary:
	equipada = montaria_id
	montaria_equipada.emit(montaria_id)
	return {"success": true}
