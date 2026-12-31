extends Node
# Shop (autoload) — loja com categorias, ofertas rotativas e preços balanceados.

signal stock_changed

const BASE_STOCK := [
	{"nome": "Poção de Vida", "preco": 35, "tipo": "consumivel", "efeito": "cura", "valor": 60, "cat": "consumivel"},
	{"nome": "Poção de Mana", "preco": 30, "tipo": "consumivel", "efeito": "energia", "valor": 35, "cat": "consumivel"},
	{"nome": "Pedra +1 (Forja)", "preco": 80, "tipo": "material", "id": "pedra", "cat": "material"},
	{"nome": "Fragmento Espiritual", "preco": 180, "tipo": "material", "id": "frag", "cat": "material"},
	{"nome": "Anel de Ferro", "slot": "anel", "stats": {"atk": 8, "crit": 3}, "preco": 160, "forge": 0, "raridade": "comum", "cat": "equipamento"},
	{"nome": "Colar de Prata", "slot": "colar", "stats": {"vida": 35, "atk": 4}, "preco": 200, "forge": 0, "raridade": "incomum", "cat": "equipamento"},
	{"nome": "Botas de Couro", "slot": "botas", "stats": {"vel": 8, "def": 4}, "preco": 150, "forge": 0, "raridade": "comum", "cat": "equipamento"},
]

const ROTATING_POOL := [
	{"nome": "Lâmina do Crepúsculo", "slot": "arma", "stats": {"atk": 16, "crit": 6}, "preco": 280, "forge": 0, "raridade": "raro", "cat": "equipamento"},
	{"nome": "Couraça de Aço", "slot": "armadura", "stats": {"def": 12, "vida": 55}, "preco": 260, "forge": 0, "raridade": "raro", "cat": "equipamento"},
	{"nome": "Elmo da Vigília", "slot": "capacete", "stats": {"def": 8, "vida": 30, "crit": 4}, "preco": 210, "forge": 0, "raridade": "incomum", "cat": "equipamento"},
	{"nome": "Pulseira Rúnica", "slot": "pulseira", "stats": {"atk": 6, "crit": 8}, "preco": 230, "forge": 0, "raridade": "raro", "cat": "equipamento"},
	{"nome": "Pérola do Dragão", "preco": 420, "tipo": "material", "id": "perola", "cat": "material"},
]

var stock: Array = []
var rotation_seed: int = 0


func _ready() -> void:
	rotate_offers(false)


func rotate_offers(manual: bool = true) -> void:
	stock.clear()
	for it in BASE_STOCK:
		stock.append(it.duplicate(true))
	rotation_seed += 1
	var pool := ROTATING_POOL.duplicate(true)
	var idx1 := (rotation_seed * 2) % pool.size()
	var idx2 := (rotation_seed * 2 + 1) % pool.size()
	var offer1: Dictionary = pool[idx1]
	offer1["oferta"] = true
	var offer2: Dictionary = pool[idx2]
	offer2["oferta"] = true
	stock.append(offer1)
	stock.append(offer2)
	if manual:
		stock_changed.emit()


func get_by_category(cat: String) -> Array:
	if cat == "" or cat == "todos":
		return stock
	var out: Array = []
	for i in stock.size():
		if str(stock[i].get("cat", "")) == cat:
			out.append({"index": i, "item": stock[i]})
	return out


func buy(index: int) -> bool:
	if index < 0 or index >= stock.size():
		return false
	if not has_node("/root/SaveManager"):
		return false
	var item: Dictionary = stock[index].duplicate(true)
	var save = get_node("/root/SaveManager")
	var preco := int(item.get("preco", 0))
	if int(save.save_data.get("ouro", 0)) < preco:
		return false
	save.save_data.ouro -= preco
	if item.get("tipo") == "material":
		if not (save.save_data.get("mat", null) is Dictionary):
			save.save_data["mat"] = {}
		save.save_data.mat[item.id] = int(save.save_data.mat.get(item.id, 0)) + 1
	else:
		if not (save.save_data.get("inv", null) is Array):
			save.save_data.inv = []
		item.erase("preco")
		item.erase("cat")
		item.erase("oferta")
		save.save_data.inv.append(item)
	if save.has_method("add_stat"):
		save.add_stat("compras_total", 1)
	save.store()
	var ach := get_node_or_null("/root/Achievements")
	if ach and ach.has_method("check_all"):
		ach.check_all()
	return true
