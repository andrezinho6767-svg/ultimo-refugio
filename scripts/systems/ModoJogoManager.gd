extends Node
class_name ModoJogoManager
# Gerenciador de modos de jogo

signal modo_iniciado(modo: String)

const MODOS := [
	"campanha", "torre", "arena", "sobrevivencia",
	"chefes", "ascensao", "vulcao"
]

func iniciar(modo: String) -> Dictionary:
	if not MODOS.has(modo):
		return {"success": false, "msg": "Modo inválido"}
	modo_iniciado.emit(modo)
	return {"success": true, "modo": modo}
