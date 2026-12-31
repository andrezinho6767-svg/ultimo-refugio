extends Node
class_name CronicasManager
# Sistema de crônicas / história

signal cronica_desbloqueada(cronica_id: String)

var desbloqueadas: Array = []

func desbloquear(cronica_id: String) -> void:
	if desbloqueadas.has(cronica_id):
		return
	desbloqueadas.append(cronica_id)
	cronica_desbloqueada.emit(cronica_id)
