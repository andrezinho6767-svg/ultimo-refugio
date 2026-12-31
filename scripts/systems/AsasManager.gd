extends Node
class_name AsasManager
# Sistema de asas

signal asas_equipadas(asas_id: String)

var equipada: String = ""

func equipar(asas_id: String) -> Dictionary:
	equipada = asas_id
	asas_equipadas.emit(asas_id)
	return {"success": true}
