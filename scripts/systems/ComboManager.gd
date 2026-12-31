extends Node
class_name ComboManager
# Sistema de combos de ataque

signal combo_aumentou(contador: int)
signal combo_resetado

var contador: int = 0
var tempo_limite: float = 2.0
var tempo_restante: float = 0.0

func registrar_ataque() -> void:
	contador += 1
	tempo_restante = tempo_limite
	combo_aumentou.emit(contador)

func processar(delta: float) -> void:
	if contador <= 0:
		return
	tempo_restante -= delta
	if tempo_restante <= 0:
		contador = 0
		combo_resetado.emit()

func get_multiplicador() -> float:
	return 1.0 + contador * 0.05
