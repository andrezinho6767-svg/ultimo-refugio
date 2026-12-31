extends Node
class_name CampanhaManager
# Sistema de Campanha

signal fase_concluida(fase: int)

var fase_atual: int = 1

func avancar() -> Dictionary:
	fase_atual += 1
	fase_concluida.emit(fase_atual)
	return {"success": true, "fase": fase_atual}
