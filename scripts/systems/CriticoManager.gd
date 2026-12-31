extends Node
class_name CriticoManager
# Sistema crítico

signal critico_sucesso(multiplicador: float)

var chance_base: float = 0.05
var multiplicador_base: float = 1.5

func tentar_critico(chance_extra: float = 0.0, mult_extra: float = 0.0) -> float:
	var chance := clampf(chance_base + chance_extra, 0.0, 0.75)
	if randf() < chance:
		var mult := multiplicador_base + mult_extra
		critico_sucesso.emit(mult)
		return mult
	return 1.0
