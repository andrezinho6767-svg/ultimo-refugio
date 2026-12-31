extends Node
class_name ConsumivelManager
# Sistema de consumíveis (poções, etc.)

signal consumivel_usado(tipo: String)

func usar(tipo: String) -> Dictionary:
	consumivel_usado.emit(tipo)
	return {"success": true, "tipo": tipo}
