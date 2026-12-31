extends Node
class_name TrajeManager
# Sistema de trajes e combos

signal traje_equipado(traje_id: String)
signal combo_ativado(combo_id: String)

var trajes: Dictionary = {}
var equipados: Array = []

func equipar(traje_id: String) -> Dictionary:
	if equipados.has(traje_id):
		return {"success": false, "msg": "Já equipado"}
	equipados.append(traje_id)
	traje_equipado.emit(traje_id)
	_verificar_combos()
	return {"success": true, "msg": "Traje equipado"}

func _verificar_combos() -> void:
	# Placeholder de combos
	if equipados.size() >= 3:
		combo_ativado.emit("combo_basico")
