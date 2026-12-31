extends Node
class_name ReducaoDanoManager
# Redução de dano

func calcular(dano: float, reducao: float) -> float:
	return dano * (1.0 - clampf(reducao, 0.0, 0.80))
