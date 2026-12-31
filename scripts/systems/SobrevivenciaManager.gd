extends Node
class_name SobrevivenciaManager
# Modo Sobrevivência

signal onda_concluida(onda: int)

var onda_atual: int = 1

func proxima_onda() -> Dictionary:
	onda_atual += 1
	onda_concluida.emit(onda_atual)
	return {"success": true, "onda": onda_atual}
