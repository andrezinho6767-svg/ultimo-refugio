extends Node
class_name TorreManager
# Sistema da Torre

signal andar_concluido(andar: int)

var andar_atual: int = 1

func avancar() -> Dictionary:
	andar_atual += 1
	andar_concluido.emit(andar_atual)
	return {"success": true, "andar": andar_atual}
