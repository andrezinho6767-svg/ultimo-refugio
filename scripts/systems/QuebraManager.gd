extends Node
class_name QuebraManager
# Quebra de item em pontos espirituais ou fragmentos

signal item_quebrado(item: Dictionary, recompensa: Dictionary)

func quebrar(item: Dictionary) -> Dictionary:
	var forge := int(item.get("forge", 0))
	var raridade := str(item.get("raridade", "comum"))
	var pontos := forge * 10
	var fragmentos := 0
	match raridade:
		"epico", "lendario":
			fragmentos = 1
		"divino", "celestial":
			fragmentos = 2
		"ancestral", "primordial":
			fragmentos = 3
	var recompensa := {"pontos_espirituais": pontos, "fragmentos": fragmentos}
	item_quebrado.emit(item, recompensa)
	return {"success": true, "recompensa": recompensa}
