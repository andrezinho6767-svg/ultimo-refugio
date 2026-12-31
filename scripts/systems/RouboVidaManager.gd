extends Node
class_name RouboVidaManager
# Roubo de vida

signal vida_roubada(quantidade: float)

func calcular(dano: float, percentual: float) -> float:
	var roubo := dano * clampf(percentual, 0.0, 0.30)
	vida_roubada.emit(roubo)
	return roubo
