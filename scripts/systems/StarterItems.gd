extends Node

func _ready() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if not has_node("/root/SaveManager"):
		return
	var save = get_node("/root/SaveManager")
	if save.save_data.get("inv", []).is_empty():
		save.save_data.inv = [
			{"nome": "Espada de Ferro", "slot": "arma", "stats": {"atk": 12}, "stats_base": {"atk": 12}, "forge": 0, "plus": 0, "qualidade": "comum", "raridade": "comum", "raridade_nivel": 0, "sockets": 0, "gems": []},
			{"nome": "Armadura de Couro", "slot": "armadura", "stats": {"def": 8, "vida": 30}, "stats_base": {"def": 8, "vida": 30}, "forge": 0, "plus": 0, "qualidade": "comum", "raridade": "comum", "raridade_nivel": 0, "sockets": 0, "gems": []},
			{"nome": "Botas Leves", "slot": "botas", "stats": {"vel": 6, "def": 2}, "stats_base": {"vel": 6, "def": 2}, "forge": 0, "plus": 0, "qualidade": "comum", "raridade": "comum", "raridade_nivel": 0, "sockets": 0, "gems": []},
			{"nome": "Anel de Cobre", "slot": "anel", "stats": {"atk": 5}, "stats_base": {"atk": 5}, "forge": 0, "plus": 0, "qualidade": "comum", "raridade": "comum", "raridade_nivel": 0, "sockets": 0, "gems": []},
			{"nome": "Colar Simples", "slot": "colar", "stats": {"vida": 20, "atk": 2}, "stats_base": {"vida": 20, "atk": 2}, "forge": 0, "plus": 0, "qualidade": "comum", "raridade": "comum", "raridade_nivel": 0, "sockets": 0, "gems": []},
			{"nome": "Poção de Vida", "efeito": "cura", "valor": 50, "forge": 0}
		]
		var forge := get_node_or_null("/root/ForgeSys")
		if forge != null and forge.has_method("normalize_item"):
			for i in save.save_data.inv.size():
				if save.save_data.inv[i] is Dictionary and str(save.save_data.inv[i].get("slot", "")) != "":
					forge.normalize_item(save.save_data.inv[i])
		save.store()
