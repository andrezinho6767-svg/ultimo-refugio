extends Node
class_name ChefeManager
# Sistema de chefes

signal chefe_derrotado(chefe_id: String)

func derrotar(chefe_id: String) -> Dictionary:
	chefe_derrotado.emit(chefe_id)
	return {"success": true, "chefe": chefe_id}
