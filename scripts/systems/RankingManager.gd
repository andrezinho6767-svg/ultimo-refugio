extends Node
class_name RankingManager
# Sistema de ranking e pontos de batalha

signal ranking_atualizado(posicao: int, pontos: int)

func get_pontos() -> int:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return 0
	return int(save.save_data.get("pb", 0))

func adicionar_pontos(qtd: int) -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return
	save.save_data["pb"] = get_pontos() + qtd
	save.store()
	ranking_atualizado.emit(0, get_pontos())
