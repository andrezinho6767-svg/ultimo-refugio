extends Node
class_name MissaoManager
# Sistema de missões e recompensas

signal missao_concluida(missao_id: String, recompensa: Dictionary)

var ativas: Array = []
var concluidas: Array = []

func iniciar(missao_id: String) -> Dictionary:
	if ativas.has(missao_id) or concluidas.has(missao_id):
		return {"success": false, "msg": "Missão já ativa ou concluída"}
	ativas.append(missao_id)
	return {"success": true, "msg": "Missão iniciada"}

func concluir(missao_id: String, recompensa: Dictionary) -> Dictionary:
	if not ativas.has(missao_id):
		return {"success": false, "msg": "Missão não ativa"}
	ativas.erase(missao_id)
	concluidas.append(missao_id)
	missao_concluida.emit(missao_id, recompensa)
	return {"success": true, "msg": "Missão concluída", "recompensa": recompensa}
