extends Node
class_name FuriaManager
# Sistema de fúria

signal furia_ativada(nivel: int)

var nivel: int = 0
var max_nivel: int = 5

func aumentar() -> void:
	if nivel < max_nivel:
		nivel += 1
		furia_ativada.emit(nivel)

func get_bonus() -> float:
	return nivel * 0.10
