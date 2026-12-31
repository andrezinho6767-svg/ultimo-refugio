extends Node
class_name ConquistaManager
# Sistema de conquistas

signal conquista_desbloqueada(conquista_id: String)

var desbloqueadas: Array = []

func desbloquear(conquista_id: String) -> void:
	if desbloqueadas.has(conquista_id):
		return
	desbloqueadas.append(conquista_id)
	conquista_desbloqueada.emit(conquista_id)
