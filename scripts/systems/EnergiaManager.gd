extends Node
class_name EnergiaManager
# Sistema de energia

signal energia_alterada(atual: int, maxima: int)

var atual: int = 100
var maxima: int = 100

func consumir(qtd: int) -> bool:
	if atual < qtd:
		return false
	atual -= qtd
	energia_alterada.emit(atual, maxima)
	return true

func regenerar(qtd: int) -> void:
	atual = mini(atual + qtd, maxima)
	energia_alterada.emit(atual, maxima)
