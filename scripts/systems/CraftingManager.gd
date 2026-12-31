extends Node
class_name CraftingManager
# Sistema de crafting

signal item_craftado(receita_id: String)

func craftar(receita_id: String, custos: Dictionary) -> Dictionary:
	# TODO: verificar recursos via EconomiaManager
	item_craftado.emit(receita_id)
	return {"success": true, "receita": receita_id}
