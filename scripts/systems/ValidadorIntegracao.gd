extends Node
## Validador silencioso de integração.
## Verifica se os sistemas novos estão presentes e as chaves de save existem.

func validar() -> Dictionary:
	var resultado := {"ok": true, "faltando": []}
	var sistemas := ["LoteriaManager", "TrajesManager", "MetamorfoseManager", "ArvoreLinhagem", "PoderBatalha", "SistemasIntegracao"]
	for s in sistemas:
		if get_node_or_null("/root/" + s) == null:
			resultado["faltando"].append(s)
			resultado["ok"] = false
	var save := get_node_or_null("/root/SaveManager")
	if save != null and save.has_method("get"):
		var sd: Dictionary = save.get("save_data")
		var chaves := ["lot", "trajes_desbloqueados", "arvore_linhagem", "poder", "missoes_v99"]
		for c in chaves:
			if not sd.has(c):
				resultado["faltando"].append("save." + c)
				resultado["ok"] = false
	return resultado
