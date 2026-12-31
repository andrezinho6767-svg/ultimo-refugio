extends RefCounted
## Catálogo visual da Loteria.
## Fonte de prêmios/chances/custos: mapa v99, seção "# 6. LOTERIA"
## (branch de integração; este arquivo não altera data/*.json).
## data/lottery.json e lottery_extra.json ficam só para listar divergência.

const Icons := preload("res://ui/icons/IconCatalog.gd")
const MAP_SOURCE := "docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md §6 LOTERIA"
const LOTTERY_PATH := "res://data/lottery.json"
const EXTRA_PATH := "res://data/lottery_extra.json"
const MATERIALS_PATH := "res://data/materials.json"

const CHANCE_TOPO_PCT := 10
const PREMIO_MAXIMO_PCT := 1
const JACKPOT_CRISTAIS_MULT := 20
const JACKPOT_OURO_MULT := 500
const SEM_ITEM_PEDRAS: Array[int] = [3, 2, 2, 2]
const SEM_ITEM_MATERIAIS: Array[int] = [1, 2, 4, 8]
const SEM_ITEM_MAT_IDS: PackedStringArray = ["broca", "selo", "selo", "perola"]

const BOXES: Array[Dictionary] = [
	{"id": "comum", "nome": "Comum", "preco": 50, "moeda": "cristais", "faixa": "a…b (baixo)", "rarity": "comum"},
	{"id": "rara", "nome": "Rara", "preco": 120, "moeda": "cristais", "faixa": "", "rarity": "raro"},
	{"id": "epica", "nome": "Épica", "preco": 250, "moeda": "cristais", "faixa": "", "rarity": "epico"},
	{"id": "lendaria", "nome": "Lendária", "preco": 500, "moeda": "cristais", "faixa": "topo", "rarity": "lendario"},
]

const PLUS_TABLES := {
	"comum": [{"plus": 1, "pct": 51.0}, {"plus": 2, "pct": 30.6}, {"plus": 3, "pct": 18.4}],
	"rara": [{"plus": 3, "pct": 57.1}, {"plus": 4, "pct": 28.6}, {"plus": 5, "pct": 14.3}],
	"epica": [{"plus": 5, "pct": 61.6}, {"plus": 6, "pct": 24.6}, {"plus": 7, "pct": 9.9}, {"plus": 8, "pct": 3.9}],
	"lendaria": [{"plus": 8, "pct": 65.3}, {"plus": 9, "pct": 22.9}, {"plus": 10, "pct": 8.0}, {"plus": 11, "pct": 2.8}, {"plus": 12, "pct": 1.0}],
}

const RARITY_COLORS := {
	"comum": Color(0.72, 0.74, 0.78),
	"raro": Color(0.30, 0.66, 0.98),
	"epico": Color(0.74, 0.42, 0.98),
	"lendario": Color(0.98, 0.74, 0.24),
}

const FALLBACK_NAMES := {
	"pedra": "Pedra",
	"broca": "Broca Estelar",
	"selo": "Selo Sagrado",
	"perola": "Pérola do Dragão",
	"frag": "Fragmento Espiritual",
	"essencia": "Essência Celestial",
	"jade": "Jade",
	"ouro": "Ouro",
	"cristais": "Cristais",
}


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func boxes() -> Array[Dictionary]:
	return BOXES


static func box_by_id(box_id: String) -> Dictionary:
	for box in BOXES:
		if str(box.get("id", "")) == box_id:
			return box
	return BOXES[0]


static func box_index(box_id: String) -> int:
	for i in BOXES.size():
		if str(BOXES[i].get("id", "")) == box_id:
			return i
	return 0


static func cost_of(box_id: String) -> int:
	return int(box_by_id(box_id).get("preco", 50))


static func coin_of(box_id: String) -> String:
	return str(box_by_id(box_id).get("moeda", "cristais"))


static func faixa_of(box_id: String) -> String:
	var faixa := str(box_by_id(box_id).get("faixa", ""))
	if faixa.strip_edges() == "":
		return range_label(box_id)
	return faixa


static func range_label(box_id: String) -> String:
	match box_id:
		"comum":
			return "Comum → Raro"
		"rara":
			return "Raro → Épico"
		"epica":
			return "Épico → Lendário"
		"lendaria":
			return "Lendário → Divino"
		_:
			return "Faixa da caixa"


static func plus_rows(box_id: String) -> Array:
	var rows: Variant = PLUS_TABLES.get(box_id, [])
	return rows if rows is Array else []


static func plus_weight_sum(box_id: String) -> float:
	var total := 0.0
	for row in plus_rows(box_id):
		if row is Dictionary:
			total += float(row.get("pct", 0.0))
	return total


static func fallback_stones(box_id: String) -> int:
	return SEM_ITEM_PEDRAS[box_index(box_id)]


static func fallback_material_qty(box_id: String) -> int:
	return SEM_ITEM_MATERIAIS[box_index(box_id)]


static func fallback_material_id(box_id: String) -> String:
	return SEM_ITEM_MAT_IDS[box_index(box_id)]


static func jackpot_cristais(box_id: String) -> int:
	return cost_of(box_id) * JACKPOT_CRISTAIS_MULT


static func jackpot_ouro(box_id: String) -> int:
	return cost_of(box_id) * JACKPOT_OURO_MULT


static func wheel_slices(box_id: String) -> Array:
	var slices: Array = []
	for row in plus_rows(box_id):
		if row is Dictionary:
			slices.append({
				"item": "item_mais",
				"plus": int(row.get("plus", 0)),
				"qtd": 1,
				"chance": float(row.get("pct", 0.0)),
				"label": "+%d" % int(row.get("plus", 0)),
				"raridade": str(box_by_id(box_id).get("rarity", "comum")),
			})
	return slices


static func item_label(item: String) -> String:
	var mats: Variant = load_json(MATERIALS_PATH)
	if mats is Dictionary:
		var outros: Variant = (mats as Dictionary).get("outros", {})
		if outros is Dictionary and (outros as Dictionary).has(item):
			var row: Variant = outros[item]
			if row is Dictionary and str(row.get("nome", "")) != "":
				return str(row.get("nome"))
		var pedras: Variant = (mats as Dictionary).get("pedras", {})
		if item.begins_with("pedra") and pedras is Dictionary:
			return "Pedra"
	return str(FALLBACK_NAMES.get(item, item.capitalize()))


static func rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, Color(0.86, 0.72, 0.36, 0.92))


static func texture_for_prize(prize: Dictionary) -> Texture2D:
	var item := str(prize.get("item", ""))
	if item == "jackpot":
		var cry := Icons.texture_for_material("cristais")
		if cry != null:
			return cry
	if item == "item_mais" or item.begins_with("pedra"):
		var lv := int(prize.get("plus", 1))
		var stone := Icons.texture_for_stone_level(maxi(1, lv))
		if stone != null:
			return stone
	if item == "caixa" or item == "":
		var box_tex := Icons.texture_for_material("caixa")
		if box_tex != null:
			return box_tex
	var slot := str(prize.get("slot", item))
	if slot != "" and slot != item:
		var slot_tex := Icons.texture_for_material(slot)
		if slot_tex != null:
			return slot_tex
	var mat := Icons.texture_for_material(item)
	if mat != null:
		return mat
	if int(prize.get("plus", 0)) > 0:
		var stone := Icons.texture_for_stone_level(int(prize.get("plus", 1)))
		if stone != null:
			return stone
	return Icons.texture_for_material("caixa")


static func prototype_lottery() -> Dictionary:
	var lot: Variant = load_json(LOTTERY_PATH)
	return lot if lot is Dictionary else {}


static func prototype_extra() -> Array:
	var extra: Variant = load_json(EXTRA_PATH)
	return extra if extra is Array else []


static func divergence_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	var lot := prototype_lottery()
	lines.append("Mapa v99 §6: 4 caixas, preço em cristais (50/120/250/500).")
	lines.append("data/lottery.json: custo %s %s, %d prêmios de material." % [
		str(lot.get("custo", "?")), str(lot.get("moeda", "?")),
		(lot.get("premios", []) as Array).size() if lot.get("premios", []) is Array else 0,
	])
	lines.append("data/lottery_extra.json: %d prêmios extras (jade/essencia/item_raro)." % prototype_extra().size())
	lines.append("Giro real: LoteriaManager.girar() · estoque em save.lot.")
	return lines
