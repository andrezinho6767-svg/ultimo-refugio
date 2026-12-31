extends Node
class_name AscensaoManager
# Modo Ascensão

signal nivel_ascensao(nivel: int)

var nivel: int = 0

func ascender() -> Dictionary:
	nivel += 1
	nivel_ascensao.emit(nivel)
	return {"success": true, "nivel": nivel}
