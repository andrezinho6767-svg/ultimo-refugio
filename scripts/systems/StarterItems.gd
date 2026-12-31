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
			{"nome": "Espada de Ferro", "slot": "arma", "stats": {"atk": 12}, "forge": 0, "qualidade": "comum"},
			{"nome": "Armadura de Couro", "slot": "armadura", "stats": {"def": 8, "vida": 30}, "forge": 0, "qualidade": "comum"},
			{"nome": "Botas Leves", "slot": "botas", "stats": {"vel": 6, "def": 2}, "forge": 0, "qualidade": "comum"},
			{"nome": "Anel de Cobre", "slot": "anel", "stats": {"atk": 5}, "forge": 0, "qualidade": "comum"},
			{"nome": "Colar Simples", "slot": "colar", "stats": {"vida": 20, "atk": 2}, "forge": 0, "qualidade": "comum"},
			{"nome": "Poção de Vida", "efeito": "cura", "valor": 50, "forge": 0}
		]
		save.store()
