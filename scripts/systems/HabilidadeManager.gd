extends Node
class_name HabilidadeManager
# Árvore de habilidades e metamorfose

signal habilidade_desbloqueada(hab_id: String)
signal metamorfose_ativada(classe: String)

var desbloqueadas: Array = []

func desbloquear(hab_id: String) -> Dictionary:
	if desbloqueadas.has(hab_id):
		return {"success": false, "msg": "Já desbloqueada"}
	desbloqueadas.append(hab_id)
	habilidade_desbloqueada.emit(hab_id)
	return {"success": true, "msg": "Habilidade desbloqueada"}

func ativar_metamorfose(classe: String) -> Dictionary:
	metamorfose_ativada.emit(classe)
	return {"success": true, "msg": "Metamorfose ativada"}
