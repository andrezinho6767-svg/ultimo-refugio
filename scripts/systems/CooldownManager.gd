extends Node
class_name CooldownManager
# Gerenciador de cooldowns de habilidades

var cooldowns: Dictionary = {}

func iniciar(habilidade: String, duracao: float) -> void:
	cooldowns[habilidade] = duracao

func esta_pronto(habilidade: String) -> bool:
	return not cooldowns.has(habilidade) or cooldowns[habilidade] <= 0

func processar(delta: float) -> void:
	var para_remover: Array = []
	for h in cooldowns:
		cooldowns[h] -= delta
		if cooldowns[h] <= 0:
			para_remover.append(h)
	for h in para_remover:
		cooldowns.erase(h)
