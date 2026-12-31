extends Node
class_name LoginDiarioManager
# Login diário e recompensas consecutivas

signal recompensa_diaria(dia: int, recompensa: Dictionary)

var dias_consecutivos: int = 0
var ultimo_login: String = ""

func registrar_login() -> Dictionary:
	var hoje := Time.get_date_string_from_system()
	if hoje == ultimo_login:
		return {"success": false, "msg": "Já coletou hoje"}
	dias_consecutivos += 1
	ultimo_login = hoje
	var recompensa := {"ouro": 50 * dias_consecutivos}
	recompensa_diaria.emit(dias_consecutivos, recompensa)
	return {"success": true, "dia": dias_consecutivos, "recompensa": recompensa}
