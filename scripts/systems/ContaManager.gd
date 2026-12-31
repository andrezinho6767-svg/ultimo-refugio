extends Node
class_name ContaManager
# Sistema de contas e perfis

signal conta_carregada(perfil: Dictionary)

var perfil: Dictionary = {}

func carregar(perfil_id: String) -> Dictionary:
	# Placeholder — integrar com SaveManager
	perfil = {"id": perfil_id, "nome": "Jogador"}
	conta_carregada.emit(perfil)
	return {"success": true, "perfil": perfil}

func salvar() -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save and save.has_method("store"):
		save.store()
