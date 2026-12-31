extends Node
class_name ComposeManager
# Compose +13 a +20 com pontos espirituais

signal compose_sucesso(item: Dictionary, novo_nivel: int)
signal compose_falha(item: Dictionary)

const MAX_COMPOSE := 20
const MIN_COMPOSE := 13

func pode_compor(item: Dictionary) -> bool:
	var forge := int(item.get("forge", 0))
	return forge >= 12 and forge < MAX_COMPOSE

func custo_compose(item: Dictionary) -> Dictionary:
	var nivel := int(item.get("forge", 0))
	return {
		"pontos_espirituais": (nivel - 11) * 50,
		"essencia": 1,
		"jade": 1
	}

func compor(item: Dictionary) -> Dictionary:
	if not pode_compor(item):
		return {"success": false, "msg": "Item não pode ser composto"}
	# TODO: verificar e consumir recursos via EconomiaManager
	item["forge"] = int(item.get("forge", 0)) + 1
	compose_sucesso.emit(item, int(item["forge"]))
	return {"success": true, "msg": "Compose +%d" % int(item["forge"]), "item": item}
