extends Node
class_name LoteriaManager
# Sistema de loteria

signal premio_ganho(premio: Dictionary)

func sortear() -> Dictionary:
	var premios := [
		{"tipo": "ouro", "qtd": 100},
		{"tipo": "frag", "qtd": 1},
		{"tipo": "pedra", "qtd": 1},
		{"tipo": "nada", "qtd": 0}
	]
	var premio: Dictionary = premios[randi() % premios.size()]
	premio_ganho.emit(premio)
	return {"success": true, "premio": premio}
