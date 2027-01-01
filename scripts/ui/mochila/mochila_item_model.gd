class_name MochilaItemModel
extends RefCounted
## Normaliza dicionários de item para o painel da Mochila.
## Não lê SaveManager, InventorySys nem outros systems: só interpreta o
## formato já usado pelo inventário (`uid`, `nome`, `categoria`, `slot`...).

const FILTER_TODOS := "todos"
const FILTER_EQUIPAMENTO := "equipamento"
const FILTER_CONSUMIVEL := "consumivel"
const FILTER_MATERIAL := "material"

const FILTERS := [
	[FILTER_TODOS, "Todos"],
	[FILTER_EQUIPAMENTO, "Equipamentos"],
	[FILTER_CONSUMIVEL, "Consumíveis"],
	[FILTER_MATERIAL, "Materiais"],
]

const RARITY_COLORS := {
	"comum": Color(0.72, 0.74, 0.78),
	"incomum": Color(0.32, 0.84, 0.48),
	"raro": Color(0.30, 0.66, 0.98),
	"epico": Color(0.74, 0.42, 0.98),
	"lendario": Color(0.98, 0.74, 0.24),
	"mitico": Color(0.91, 0.29, 0.40),
}

const RARITY_LABELS := {
	"comum": "Comum",
	"incomum": "Incomum",
	"raro": "Raro",
	"epico": "Épico",
	"lendario": "Lendário",
	"mitico": "Mítico",
}

const STAT_LABELS := {
	"atk": "Ataque",
	"def": "Defesa",
	"vida": "Vida",
	"hp": "Vida",
	"vel": "Velocidade",
	"crit": "Crítico",
}

const SLOT_LABELS := {
	"arma": "Arma",
	"secundaria": "Secundária",
	"capacete": "Capacete",
	"elmo": "Elmo",
	"armadura": "Armadura",
	"botas": "Botas",
	"anel": "Anel",
	"colar": "Colar",
	"pulseira": "Pulseira",
	"cinto": "Cinto",
	"luvas": "Luvas",
	"asas": "Asas",
	"montaria": "Montaria",
	"reliquia": "Relíquia",
	"mascote": "Mascote",
	"acessorio": "Acessório",
}

const TYPE_GLYPHS := {
	"arma": "⚔",
	"secundaria": "⛨",
	"capacete": "⛑",
	"elmo": "⛑",
	"armadura": "▣",
	"botas": "▲",
	"anel": "○",
	"colar": "◇",
	"pulseira": "◎",
	"luvas": "✊",
	"cinto": "▬",
	"consumivel": "✚",
	"material": "◆",
	"gema": "❖",
	"pedra": "●",
}


static func normalize(raw: Variant, index: int = -1) -> Dictionary:
	var src: Dictionary = {}
	if raw is Dictionary:
		src = (raw as Dictionary).duplicate(true)
	elif raw is Object and raw.has_method("to_dict"):
		var converted: Variant = raw.call("to_dict")
		if converted is Dictionary:
			src = (converted as Dictionary).duplicate(true)
	var item := {}
	item["uid"] = str(src.get("uid", src.get("id", "")))
	item["nome"] = str(src.get("nome", src.get("name", "Item")))
	item["slot"] = str(src.get("slot", ""))
	item["tipo"] = str(src.get("tipo", ""))
	item["categoria"] = classify(src)
	item["raridade"] = rarity_key_of(src.get("raridade", src.get("qualidade", "comum")))
	item["forge"] = maxi(0, int(src.get("forge", src.get("plus", 0))))
	item["quantidade"] = maxi(1, int(src.get("quantidade", src.get("qtd", 1))))
	item["efeito"] = str(src.get("efeito", ""))
	item["valor"] = float(src.get("valor", 0))
	item["mat_id"] = str(src.get("mat_id", ""))
	item["gem_id"] = str(src.get("gem_id", ""))
	item["equipado"] = bool(src.get("equipado", src.get("equipped", false)))
	item["icone"] = str(src.get("icone", src.get("icon", "")))
	item["descricao"] = str(src.get("descricao", src.get("desc", "")))
	item["sockets"] = clampi(int(src.get("sockets", 0)), 0, 2)
	item["inv_index"] = int(src.get("inv_index", index))
	var gems: Array[String] = []
	var gems_raw: Variant = src.get("gems", [])
	if gems_raw is Array:
		for g in gems_raw:
			gems.append(str(g))
	item["gems"] = gems
	var stats := {}
	var stats_raw: Variant = src.get("stats", {})
	if stats_raw is Dictionary:
		for k in stats_raw:
			stats[str(k)] = stats_raw[k]
	item["stats"] = stats
	if str(item["uid"]) == "":
		item["uid"] = "%s_%d_%s" % [str(item["categoria"]), index, str(item["nome"])]
	return item


static func classify(raw: Dictionary) -> String:
	var cat := str(raw.get("categoria", raw.get("cat", ""))).to_lower()
	if cat in [FILTER_EQUIPAMENTO, FILTER_CONSUMIVEL, FILTER_MATERIAL, "gema"]:
		return cat
	var tipo_raw := str(raw.get("tipo", "")).to_lower()
	if tipo_raw in [FILTER_EQUIPAMENTO, FILTER_CONSUMIVEL, FILTER_MATERIAL, "gema"]:
		return tipo_raw
	if str(raw.get("slot", "")) != "":
		return FILTER_EQUIPAMENTO
	if str(raw.get("gem_id", "")) != "" or tipo_raw == "gema":
		return "gema"
	if str(raw.get("mat_id", "")) != "" or tipo_raw == "material":
		return FILTER_MATERIAL
	if str(raw.get("efeito", "")) != "":
		return FILTER_CONSUMIVEL
	var nome_l := str(raw.get("nome", "")).to_lower()
	if "poção" in nome_l or "pocao" in nome_l or "elixir" in nome_l:
		return FILTER_CONSUMIVEL
	if "pedra" in nome_l or "gema" in nome_l or "fragmento" in nome_l:
		return FILTER_MATERIAL
	return FILTER_CONSUMIVEL


static func rarity_key_of(raw: Variant) -> String:
	if raw is int or raw is float:
		return "comum"
	var r := str(raw).strip_edges().to_lower()
	r = r.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o")
	match r:
		"incomum", "uncommon":
			return "incomum"
		"raro", "rara", "rare":
			return "raro"
		"epico", "epica", "epic":
			return "epico"
		"lendario", "lendaria", "legendary":
			return "lendario"
		"mitico", "mitica", "mythic":
			return "mitico"
		_:
			return "comum"


static func matches_filter(item: Dictionary, filter_id: String) -> bool:
	if filter_id == FILTER_TODOS or filter_id == "":
		return true
	var cat := str(item.get("categoria", ""))
	if filter_id == FILTER_MATERIAL:
		return cat == FILTER_MATERIAL or cat == "gema"
	return cat == filter_id


static func is_equipment(item: Dictionary) -> bool:
	return str(item.get("categoria", "")) == FILTER_EQUIPAMENTO and str(item.get("slot", "")) != ""


static func display_name(item: Dictionary) -> String:
	var nome := str(item.get("nome", "Item"))
	var forge := int(item.get("forge", 0))
	var qtd := int(item.get("quantidade", 1))
	if is_equipment(item) and forge > 0:
		return "%s +%d" % [nome, forge]
	if qtd > 1:
		return "%s x%d" % [nome, qtd]
	return nome


static func rarity_color(item: Dictionary) -> Color:
	var key := rarity_key_of(item.get("raridade", "comum"))
	return RARITY_COLORS.get(key, RARITY_COLORS["comum"]) as Color


static func rarity_label(item: Dictionary) -> String:
	var key := rarity_key_of(item.get("raridade", "comum"))
	return str(RARITY_LABELS.get(key, "Comum"))


static func glyph(item: Dictionary) -> String:
	var cat := str(item.get("categoria", ""))
	if cat == "gema":
		return str(TYPE_GLYPHS["gema"])
	if cat == FILTER_MATERIAL:
		var mat_id := str(item.get("mat_id", ""))
		if mat_id.begins_with("pedra"):
			return str(TYPE_GLYPHS["pedra"])
		return str(TYPE_GLYPHS["material"])
	if cat == FILTER_CONSUMIVEL:
		return str(TYPE_GLYPHS["consumivel"])
	return str(TYPE_GLYPHS.get(str(item.get("slot", "")), "■"))


static func fill_color(item: Dictionary) -> Color:
	var cat := str(item.get("categoria", ""))
	match cat:
		FILTER_CONSUMIVEL:
			return Color(0.72, 0.22, 0.28) if str(item.get("efeito", "")) == "cura" else Color(0.22, 0.38, 0.78)
		FILTER_MATERIAL:
			return Color(0.55, 0.48, 0.32)
		"gema":
			return Color(0.62, 0.28, 0.72)
		_:
			return rarity_color(item).darkened(0.45)


static func category_label(item: Dictionary) -> String:
	match str(item.get("categoria", "")):
		FILTER_EQUIPAMENTO:
			return "Equipamento"
		FILTER_CONSUMIVEL:
			return "Consumível"
		FILTER_MATERIAL:
			return "Material"
		"gema":
			return "Gema"
		_:
			return str(item.get("categoria", "")).capitalize()


static func slot_label(item: Dictionary) -> String:
	var slot := str(item.get("slot", ""))
	if slot == "":
		return "—"
	return str(SLOT_LABELS.get(slot, slot.capitalize()))


static func format_stats(item: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	var stats: Variant = item.get("stats", {})
	if stats is Dictionary and not (stats as Dictionary).is_empty():
		for k in stats:
			var label := str(STAT_LABELS.get(str(k), str(k).capitalize()))
			lines.append("%s  +%s" % [label, str(stats[k])])
	elif str(item.get("categoria", "")) == FILTER_CONSUMIVEL and str(item.get("efeito", "")) != "":
		lines.append("%s  +%d" % [str(item.get("efeito", "")).capitalize(), int(item.get("valor", 0))])
	return lines


static func texture_for(item: Dictionary) -> Texture2D:
	## Resolve arte pelo catálogo central. Equipamento continua no IconCatalog.
	if item.is_empty():
		return null
	var shared := load("res://scripts/ui/IconeMaterialCatalogo.gd")
	if shared != null and shared.has_method("textura_item"):
		var mat_tex: Variant = shared.call("textura_item", item)
		if mat_tex is Texture2D:
			return mat_tex as Texture2D
	var catalog := load("res://ui/icons/IconCatalog.gd")
	if catalog == null:
		return null
	var data := ItemData.from_dict(item)
	if catalog.has_method("texture_for_item"):
		var tex: Variant = catalog.call("texture_for_item", data)
		if tex is Texture2D:
			return tex as Texture2D
	return null


static func mock_items() -> Array[Dictionary]:
	## Catálogo local só para preview e validação. Systems substitui via set_items().
	var raw: Array = [
		{"uid": "mock_espada", "nome": "Espada de Ferro", "slot": "arma", "categoria": "equipamento",
			"stats": {"atk": 12}, "forge": 0, "raridade": "comum", "equipado": true},
		{"uid": "mock_arco", "nome": "Arco da Brisa Outonal", "slot": "arma", "categoria": "equipamento",
			"stats": {"atk": 18, "vel": 4}, "forge": 3, "raridade": "epico"},
		{"uid": "mock_armadura", "nome": "Armadura de Couro", "slot": "armadura", "categoria": "equipamento",
			"stats": {"def": 8, "vida": 30}, "forge": 1, "raridade": "incomum", "equipado": true},
		{"uid": "mock_elmo", "nome": "Elmo do Guardião", "slot": "capacete", "categoria": "equipamento",
			"stats": {"def": 10, "vida": 25}, "forge": 2, "raridade": "raro", "sockets": 1, "gems": ["tartaruga"]},
		{"uid": "mock_luvas", "nome": "Luvas dos Imortais", "slot": "luvas", "categoria": "equipamento",
			"stats": {"atk": 860, "def": 557, "vida": 672, "vel": 90}, "forge": 20, "raridade": "lendario",
			"descricao": "Ouro · Luvas. Bênção 7% · Gema do Dragão Super."},
		{"uid": "mock_botas", "nome": "Botas Leves", "slot": "botas", "categoria": "equipamento",
			"stats": {"vel": 6, "def": 2}, "forge": 0, "raridade": "comum"},
		{"uid": "mock_anel", "nome": "Anel Rubi da Fenda", "slot": "anel", "categoria": "equipamento",
			"stats": {"atk": 14, "vida": 30}, "forge": 0, "raridade": "lendario", "sockets": 2},
		{"uid": "mock_colar", "nome": "Colar Simples", "slot": "colar", "categoria": "equipamento",
			"stats": {"vida": 20, "atk": 2}, "forge": 0, "raridade": "comum"},
		{"uid": "mock_pocao_vida", "nome": "Poção de Vida", "categoria": "consumivel", "tipo": "consumivel",
			"efeito": "cura", "valor": 50, "raridade": "comum", "quantidade": 4},
		{"uid": "mock_pocao_mana", "nome": "Poção de Mana", "categoria": "consumivel", "tipo": "consumivel",
			"efeito": "energia", "valor": 30, "raridade": "incomum", "quantidade": 2},
		{"uid": "mock_elixir", "nome": "Elixir de Força", "categoria": "consumivel", "tipo": "consumivel",
			"efeito": "atk", "valor": 8, "raridade": "raro", "quantidade": 1},
		{"uid": "mock_pedra1", "nome": "Pedra +1", "categoria": "material", "tipo": "material",
			"mat_id": "pedra", "quantidade": 12, "raridade": "comum"},
		{"uid": "mock_pedra5", "nome": "Pedra +5", "categoria": "material", "tipo": "material",
			"mat_id": "pedra_5", "quantidade": 3, "raridade": "raro"},
		{"uid": "mock_frag", "nome": "Fragmento Espiritual", "categoria": "material", "tipo": "material",
			"mat_id": "frag", "quantidade": 8, "raridade": "incomum"},
		{"uid": "mock_perola", "nome": "Pérola do Dragão", "categoria": "material", "tipo": "material",
			"mat_id": "perola", "quantidade": 2, "raridade": "raro"},
		{"uid": "mock_broca", "nome": "Broca Estelar", "categoria": "material", "tipo": "material",
			"mat_id": "broca", "quantidade": 2, "raridade": "raro"},
		{"uid": "mock_gema_dragao", "nome": "Gema do Dragão", "categoria": "gema", "tipo": "gema",
			"gem_id": "dragao", "quantidade": 2, "raridade": "raro", "stats": {"atk": 8}},
		{"uid": "mock_gema_fenix", "nome": "Gema da Fênix", "categoria": "gema", "tipo": "gema",
			"gem_id": "fenix", "quantidade": 1, "raridade": "raro", "stats": {"atk": 10}},
	]
	var out: Array[Dictionary] = []
	for i in raw.size():
		out.append(normalize(raw[i], i))
	return out
