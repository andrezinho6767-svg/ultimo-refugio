extends Node
class_name FusaoGemaManager
# Fusão de gemas: 3 iguais → grau superior

signal gemas_fundidas(tipo: String, grau_origem: String, grau_destino: String)

const QUANTIDADE := 3

func pode_fundir(tipo: String, grau: String, quantidade: int) -> bool:
	return quantidade >= QUANTIDADE and grau != "lendario"

func fundir(tipo: String, grau: String) -> Dictionary:
	var proximo := _proximo_grau(grau)
	if proximo == "":
		return {"success": false, "msg": "Grau máximo"}
	gemas_fundidas.emit(tipo, grau, proximo)
	return {"success": true, "grau_novo": proximo}

func _proximo_grau(atual: String) -> String:
	match atual:
		"comum": return "raro"
		"raro": return "epico"
		"epico": return "lendario"
	return ""
