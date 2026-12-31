extends Node
class_name ColetaManager
# Sistema de coleta (ervas, mineração, pesca)

signal recurso_coletado(tipo: String, quantidade: int)

func coletar(tipo: String) -> Dictionary:
	var qtd := 1
	recurso_coletado.emit(tipo, qtd)
	return {"success": true, "tipo": tipo, "quantidade": qtd}
