extends Node
## Ponte de integração silenciosa.
## Centraliza chamadas entre sistemas novos e o SaveManager sem modificar os managers existentes.

func sincronizar_tudo() -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return
	var sd: Dictionary = save.get("save_data") if save.has_method("get") else {}
	# Garante chaves
	if not sd.has("lot"):
		sd["lot"] = []
	if not sd.has("trajes_desbloqueados"):
		sd["trajes_desbloqueados"] = []
	if not sd.has("arvore_linhagem"):
		sd["arvore_linhagem"] = {}
	if not sd.has("poder"):
		sd["poder"] = 0
	if not sd.has("missoes_v99"):
		sd["missoes_v99"] = {}
	if save.has_method("store"):
		save.store()
