extends Node
class_name RecompensaManager
# Distribui recompensas para o jogador

func conceder(recompensa: Dictionary) -> void:
	var economia := get_node_or_null("/root/EconomiaManager")
	if economia == null:
		return
	for k in recompensa:
		var qtd := int(recompensa[k])
		if k in ["ouro", "cristais", "jade", "pb"]:
			economia.add_moeda(k, qtd)
		else:
			economia.add_material(k, qtd)
