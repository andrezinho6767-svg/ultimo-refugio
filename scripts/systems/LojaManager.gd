extends Node
class_name LojaManager
# Sistema de loja

signal item_comprado(item_id: String, preco: Dictionary)

func comprar(item_id: String, preco: Dictionary) -> Dictionary:
	# TODO: verificar recursos via EconomiaManager
	item_comprado.emit(item_id, preco)
	return {"success": true, "msg": "Comprado"}
