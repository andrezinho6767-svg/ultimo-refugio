extends Node
class_name XPManager
# Sistema de XP e level up

signal level_up(novo_nivel: int)
signal xp_ganho(quantidade: int)

var nivel: int = 1
var xp: int = 0

func adicionar_xp(qtd: int) -> void:
	xp += qtd
	xp_ganho.emit(qtd)
	var necessario := nivel * 100
	while xp >= necessario:
		xp -= necessario
		nivel += 1
		necessario = nivel * 100
		level_up.emit(nivel)
