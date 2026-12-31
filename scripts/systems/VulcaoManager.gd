extends Node
class_name VulcaoManager
# Mapa Vulcão

signal onda_vulcao_concluida(onda: int)

var onda_atual: int = 1

func proxima_onda() -> Dictionary:
	onda_atual += 1
	onda_vulcao_concluida.emit(onda_atual)
	return {"success": true, "onda": onda_atual}
