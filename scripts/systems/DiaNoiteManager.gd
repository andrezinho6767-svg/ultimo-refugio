extends Node
class_name DiaNoiteManager
# Ciclo de dia e noite

var hora: float = 12.0
var velocidade: float = 1.0

func processar(delta: float) -> void:
	hora += delta * velocidade
	if hora >= 24.0:
		hora -= 24.0

func is_noite() -> bool:
	return hora < 6.0 or hora >= 18.0
