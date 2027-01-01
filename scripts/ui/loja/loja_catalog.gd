extends RefCounted
## Placeholders visuais da Loja/Mercado.
## Lê data/*.json só para nomes e preços de vitrine. Não chama systems nem altera save.

const SHOP_PATH := "res://data/shop.json"
const ECONOMY_PATH := "res://data/economia.json"

const TABS: Array[Dictionary] = [
	{"id": "mercado", "label": "Mercado"},
	{"id": "oficina", "label": "Oficina"},
	{"id": "loteria", "label": "Loteria"},
	{"id": "moedas", "label": "Moedas"},
]

const CURRENCY_ORDER: PackedStringArray = ["ouro", "cristais", "jade", "pontos_espirituais"]

const CURRENCY_NAMES := {
	"ouro": "Ouro",
	"cristais": "Cristais",
	"jade": "Jade",
	"pontos_espirituais": "Pontos Espirituais",
	"frag": "Fragmento Espiritual",
	"essencia": "Essência Celestial",
	"pb": "Pontos de Batalha",
}

const PLACEHOLDER_CURRENCIES := {
	"ouro": 300,
	"cristais": 20,
	"jade": 50,
	"pontos_espirituais": 0,
}

const FALLBACK_MARKET: Array[Dictionary] = [
	{"id": "pocao_vida", "nome": "Poção de Vida", "preco": 35, "moeda": "ouro", "glyph": "♥", "categoria": "consumivel"},
	{"id": "pocao_mana", "nome": "Poção de Mana", "preco": 30, "moeda": "ouro", "glyph": "✦", "categoria": "consumivel"},
	{"id": "pedra", "nome": "Pedra +1", "preco": 500, "moeda": "ouro", "glyph": "◆", "categoria": "material"},
	{"id": "frag", "nome": "Fragmento Espiritual", "preco": 180, "moeda": "ouro", "glyph": "✧", "categoria": "material"},
	{"id": "broca", "nome": "Broca Estelar", "preco": 400, "moeda": "ouro", "glyph": "⚒", "categoria": "material"},
	{"id": "perola", "nome": "Pérola do Dragão", "preco": 900, "moeda": "ouro", "glyph": "●", "categoria": "material"},
	{"id": "selo", "nome": "Selo Sagrado", "preco": 500, "moeda": "ouro", "glyph": "▣", "categoria": "material"},
	{"id": "essencia", "nome": "Essência Celestial", "preco": 40, "moeda": "jade", "glyph": "☀", "categoria": "material"},
	{"id": "anel_ferro", "nome": "Anel de Ferro", "preco": 160, "moeda": "ouro", "glyph": "○", "categoria": "equipamento"},
	{"id": "colar_prata", "nome": "Colar de Prata", "preco": 200, "moeda": "ouro", "glyph": "◎", "categoria": "equipamento"},
	{"id": "botas_couro", "nome": "Botas de Couro", "preco": 150, "moeda": "ouro", "glyph": "▲", "categoria": "equipamento"},
	{"id": "lamina_crepusculo", "nome": "Lâmina do Crepúsculo", "preco": 280, "moeda": "ouro", "glyph": "⚔", "categoria": "equipamento"},
]

const FALLBACK_SELL: Array[Dictionary] = [
	{"id": "pocao_vida", "nome": "Poção de Vida", "preco": 12, "moeda": "ouro", "glyph": "♥", "categoria": "consumivel"},
	{"id": "pedra", "nome": "Pedra +1", "preco": 80, "moeda": "ouro", "glyph": "◆", "categoria": "material"},
	{"id": "anel_ferro", "nome": "Anel de Ferro", "preco": 40, "moeda": "ouro", "glyph": "○", "categoria": "equipamento"},
]

const LOTTERY_BOXES: Array[Dictionary] = [
	{"id": "comum", "nome": "Comum", "preco": 50, "moeda": "cristais", "glyph": "◇", "faixa": "baixo"},
	{"id": "rara", "nome": "Rara", "preco": 120, "moeda": "cristais", "glyph": "◆", "faixa": "médio"},
	{"id": "epica", "nome": "Épica", "preco": 250, "moeda": "cristais", "glyph": "❖", "faixa": "alto"},
	{"id": "lendaria", "nome": "Lendária", "preco": 500, "moeda": "cristais", "glyph": "★", "faixa": "topo"},
]

const CURRENCY_PACKS: Array[Dictionary] = [
	{"id": "pacote_cristais", "nome": "Pacote de 50 Cristais", "preco": 10, "moeda": "jade", "glyph": "◈", "entrega": "50 cristais"},
	{"id": "pacote_ouro", "nome": "Pacote de 1.000 Ouro", "preco": 8, "moeda": "jade", "glyph": "◉", "entrega": "1.000 ouro"},
	{"id": "pacote_jade", "nome": "Pacote de 20 Jade", "preco": 0, "moeda": "jade", "glyph": "⬢", "entrega": "placeholder premium"},
]

const CONVERSIONS: Array[Dictionary] = [
	{"id": "jade_para_ouro", "nome": "Jade → Ouro", "detalhe": "1 jade = 100 ouro"},
	{"id": "jade_para_cristais", "nome": "Jade → Cristais", "detalhe": "1 jade = 5 cristais"},
	{"id": "cristais_para_ouro", "nome": "Cristais → Ouro", "detalhe": "1 cristal = 10 ouro"},
]


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func currency_name(currency_id: String) -> String:
	return str(CURRENCY_NAMES.get(currency_id, currency_id.capitalize()))


static func format_amount(value: int) -> String:
	var n := absi(value)
	var sign := "-" if value < 0 else ""
	if n >= 1000000:
		return "%s%.1f mi" % [sign, float(n) / 1000000.0]
	if n >= 10000:
		return "%s%.1f mil" % [sign, float(n) / 1000.0]
	return "%s%d" % [sign, n]


static func glyph_for(item_id: String, categoria: String = "") -> String:
	match item_id:
		"pocao_vida", "pocao_mana", "pocao_maior", "elixir":
			return "♥"
		"pedra", "pedra_2", "pedra_3", "pedra_4", "pedra_5", "pedra_encaixada", "pedra_maior":
			return "◆"
		"broca":
			return "⚒"
		"perola":
			return "●"
		"selo":
			return "▣"
		"frag", "frag_menor", "frag_medio", "frag_maior":
			return "✧"
		"essencia":
			return "☀"
		"anel_ferro":
			return "○"
		"colar_prata":
			return "◎"
		"botas_couro":
			return "▲"
		"lamina_crepusculo", "couraca_aco":
			return "⚔"
		"pacote_cristais":
			return "◈"
	match categoria:
		"consumivel":
			return "♥"
		"equipamento":
			return "⚔"
		"material":
			return "◆"
		_:
			return "◇"


static func normalize_item(raw: Dictionary) -> Dictionary:
	var item_id := str(raw.get("id", ""))
	var nome := str(raw.get("nome", item_id))
	var moeda := str(raw.get("moeda", "ouro"))
	var preco := int(raw.get("preco", 0))
	var precos: Variant = raw.get("precos", {})
	if precos is Dictionary and not (precos as Dictionary).is_empty():
		var price_map: Dictionary = precos
		if price_map.has("ouro"):
			moeda = "ouro"
			preco = int(price_map.get("ouro", 0))
		else:
			var keys: Array = price_map.keys()
			if not keys.is_empty():
				moeda = str(keys[0])
				preco = int(price_map.get(keys[0], 0))
	var categoria := str(raw.get("categoria", raw.get("cat", "")))
	if categoria.is_empty():
		var entrega: Variant = raw.get("entrega", {})
		if entrega is Dictionary:
			categoria = str((entrega as Dictionary).get("tipo", ""))
	var glyph := str(raw.get("glyph", ""))
	if glyph.is_empty():
		glyph = glyph_for(item_id, categoria)
	return {
		"id": item_id,
		"nome": nome,
		"preco": preco,
		"moeda": moeda,
		"glyph": glyph,
		"categoria": categoria,
		"icone": raw.get("icone", _icone_de(item_id, categoria)),
		"raridade": _raridade_de(raw),
		"stats": _stats_de(raw),
	}


static func _raridade_de(raw: Dictionary) -> String:
	if str(raw.get("raridade", "")) != "":
		return str(raw.get("raridade", ""))
	var entrega: Variant = raw.get("entrega", {})
	if entrega is Dictionary:
		var item: Variant = (entrega as Dictionary).get("item", {})
		if item is Dictionary:
			return str((item as Dictionary).get("raridade", ""))
	return ""


static func _stats_de(raw: Dictionary) -> Dictionary:
	if raw.get("stats", {}) is Dictionary and not (raw.get("stats", {}) as Dictionary).is_empty():
		return (raw.get("stats", {}) as Dictionary).duplicate(true)
	var entrega: Variant = raw.get("entrega", {})
	if entrega is Dictionary:
		var item: Variant = (entrega as Dictionary).get("item", {})
		if item is Dictionary and (item as Dictionary).get("stats", {}) is Dictionary:
			return ((item as Dictionary).get("stats", {}) as Dictionary).duplicate(true)
	return {}


static func _icone_de(item_id: String, _categoria: String) -> Texture2D:
	var catalogo := load("res://scripts/ui/IconeMaterialCatalogo.gd")
	if catalogo == null or not catalogo.has_method("textura"):
		return null
	return catalogo.call("textura", item_id) as Texture2D


static func placeholder_market_items() -> Array[Dictionary]:
	var from_economy := _items_from_economy()
	if not from_economy.is_empty():
		return from_economy
	var from_shop := _items_from_shop_json()
	if not from_shop.is_empty():
		return from_shop
	var out: Array[Dictionary] = []
	for item in FALLBACK_MARKET:
		out.append(normalize_item(item))
	return out


static func placeholder_sell_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in FALLBACK_SELL:
		out.append(normalize_item(item))
	return out


static func _items_from_economy() -> Array[Dictionary]:
	var data: Variant = load_json(ECONOMY_PATH)
	if not (data is Dictionary):
		return []
	var loja: Variant = (data as Dictionary).get("loja", {})
	if not (loja is Dictionary):
		return []
	var itens: Variant = (loja as Dictionary).get("itens", [])
	if not (itens is Array):
		return []
	var out: Array[Dictionary] = []
	for raw in itens:
		if raw is Dictionary:
			var item := normalize_item(raw)
			if str(item.get("id", "")) != "":
				out.append(item)
	return out


static func _items_from_shop_json() -> Array[Dictionary]:
	var data: Variant = load_json(SHOP_PATH)
	if not (data is Dictionary):
		return []
	var itens: Variant = (data as Dictionary).get("itens", [])
	if not (itens is Array):
		return []
	var out: Array[Dictionary] = []
	for raw in itens:
		if raw is Dictionary:
			var item := normalize_item(raw)
			if str(item.get("id", "")) != "":
				out.append(item)
	return out
