extends Node

## Kit do mapa 1.1: arma da classe, capacete, armadura, botas e o EXTRAKIT, todos +0.
func kit_da_classe(classe: String) -> Array:
	var c := classe.strip_edges().to_lower()
	if c in ["monk", "monge"]:
		c = "monk"
	var extra := {
		"warrior": "cinto",
		"trojan": "secundaria",
		"archer": "anel",
		"taoist": "colar",
		"ninja": "botas",
		"monk": "pulseira",
	}
	var arma := {
		"warrior": "Lança",
		"trojan": "Lâminas",
		"archer": "Arco",
		"taoist": "Talismã",
		"ninja": "Katana",
		"monk": "Bastão",
	}
	var slot_extra := str(extra.get(c, "cinto"))
	return [
		{"nome": str(arma.get(c, "Arma")), "slot": "arma", "classe": c, "r": 0, "forge": 0, "plus": 0, "stats": {"atk": 3}},
		{"nome": "Capacete", "slot": "capacete", "classe": "x", "r": 0, "forge": 0, "plus": 0, "stats": {"def": 3, "vida": 6}},
		{"nome": "Armadura", "slot": "armadura", "classe": "x", "r": 0, "forge": 0, "plus": 0, "stats": {"def": 5, "vida": 15}},
		{"nome": "Botas", "slot": "botas", "classe": "x", "r": 0, "forge": 0, "plus": 0, "stats": {"vel": 6, "def": 1}},
		{"nome": slot_extra.capitalize(), "slot": slot_extra, "classe": "x", "r": 0, "forge": 0, "plus": 0, "stats": {}},
	]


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
