extends Node
class_name PenetracaoManager
# Penetração de armadura

func calcular(dano: float, penetracao: float, defesa: float) -> float:
	var defesa_efetiva := defesa * (1.0 - clampf(penetracao, 0.0, 0.75))
	return maxf(dano - defesa_efetiva, dano * 0.1)
