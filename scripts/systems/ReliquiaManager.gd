extends Node
class_name ReliquiaManager
# Sistema de relíquias

signal reliquia_equipada(reliquia_id: String)

var equipada: String = ""

func equipar(reliquia_id: String) -> Dictionary:
	equipada = reliquia_id
	reliquia_equipada.emit(reliquia_id)
	return {"success": true}
