extends Node
class_name PasseBatalhaManager
# Passe de Batalha

signal nivel_passe_subiu(nivel: int)

var nivel_atual: int = 0
var xp_atual: int = 0

func adicionar_xp(qtd: int) -> void:
	xp_atual += qtd
	var necessario := (nivel_atual + 1) * 100
	if xp_atual >= necessario:
		xp_atual -= necessario
		nivel_atual += 1
		nivel_passe_subiu.emit(nivel_atual)
