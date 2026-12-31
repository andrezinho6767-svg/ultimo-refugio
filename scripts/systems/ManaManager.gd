extends Node
class_name ManaManager
# Sistema de mana

signal mana_alterada(atual: float, maxima: float)

var atual: float = 100.0
var maxima: float = 100.0

func consumir(qtd: float) -> bool:
	if atual < qtd:
		return false
	atual -= qtd
	mana_alterada.emit(atual, maxima)
	return true

func regenerar(qtd: float) -> void:
	atual = minf(atual + qtd, maxima)
	mana_alterada.emit(atual, maxima)
