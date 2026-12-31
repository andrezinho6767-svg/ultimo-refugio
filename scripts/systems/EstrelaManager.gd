extends Node
class_name EstrelaManager
# Sistema de estrelas (slots especiais, +20% por estrela)

signal estrela_adicionada(item: Dictionary, estrelas: int)

const MAX_ESTRELAS := 5
const BONUS_POR_ESTRELA := 0.20

func adicionar_estrela(item: Dictionary) -> Dictionary:
	var estrelas := int(item.get("estrelas", 0))
	if estrelas >= MAX_ESTRELAS:
		return {"success": false, "msg": "Máximo de estrelas"}
	item["estrelas"] = estrelas + 1
	estrela_adicionada.emit(item, int(item["estrelas"]))
	return {"success": true, "estrelas": int(item["estrelas"])}

func bonus_estrelas(item: Dictionary) -> float:
	return int(item.get("estrelas", 0)) * BONUS_POR_ESTRELA
