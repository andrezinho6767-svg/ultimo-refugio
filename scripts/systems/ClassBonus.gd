extends Node

# Aplica passiva da classe

func apply(player: Node) -> void:
	if not has_node("/root/GameData") or not has_node("/root/SaveManager"):
		return
	var classe = get_node("/root/SaveManager").save_data.get("classe", "warrior")
	if has_node("/root/EquipSys") and get_node("/root/EquipSys").has_method("get_classe"):
		classe = get_node("/root/EquipSys").get_classe()
	var data = get_node("/root/GameData").classes.get(classe, {})
	var passiva = data.get("passiva", [])
	if passiva.size() >= 2 and "atk" in player:
		match passiva[0]:
			"ataque %":
				player.atk *= 1.0 + passiva[1][0] / 100.0
			"vida":
				player.max_health += passiva[1][0]
				player.health = player.max_health
