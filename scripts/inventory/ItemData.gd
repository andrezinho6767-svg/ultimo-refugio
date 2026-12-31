class_name ItemData
extends Resource
## Modelo serializável de item da Mochila. O SaveManager continua gravando Dictionary;
## este recurso só normaliza, classifica e descreve o item para a UI.

const CATEGORIA_EQUIPAMENTO := "equipamento"
const CATEGORIA_CONSUMIVEL := "consumivel"
const CATEGORIA_MATERIAL := "material"
const CATEGORIA_GEMA := "gema"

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
	"consumivel": "✚",
	"material": "◆",
	"gema": "❖",
	"pedra": "●",
}

@export var uid: String = ""
@export var nome: String = "Item"
@export var categoria: String = CATEGORIA_CONSUMIVEL
@export var slot: String = ""
@export var tipo: String = ""
@export var raridade: String = "comum"
@export var forge: int = 0
@export var qualidade: int = 0
@export var sockets: int = 0
@export var gems: Array[String] = []
@export var stats: Dictionary = {}
@export var efeito: String = ""
@export var valor: float = 0.0
@export var quantidade: int = 1
@export var mat_id: String = ""
@export var gem_id: String = ""
@export var preco: int = 0
@export var virtual_entry: bool = false
@export var inv_index: int = -1


static func rarity_key_of(raw: Variant) -> String:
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


static func color_for_rarity(rar: String) -> Color:
	return RARITY_COLORS.get(rarity_key_of(rar), RARITY_COLORS["comum"]) as Color


static func label_for_rarity(rar: String) -> String:
	return str(RARITY_LABELS.get(rarity_key_of(rar), "Comum"))


static func classify(raw: Dictionary) -> String:
	var cat := str(raw.get("categoria", raw.get("cat", ""))).to_lower()
	if cat in [CATEGORIA_EQUIPAMENTO, CATEGORIA_CONSUMIVEL, CATEGORIA_MATERIAL, CATEGORIA_GEMA]:
		return cat
	var tipo_raw := str(raw.get("tipo", "")).to_lower()
	if tipo_raw in [CATEGORIA_EQUIPAMENTO, CATEGORIA_CONSUMIVEL, CATEGORIA_MATERIAL, CATEGORIA_GEMA]:
		return tipo_raw
	if str(raw.get("slot", "")) != "":
		return CATEGORIA_EQUIPAMENTO
	if str(raw.get("gem_id", "")) != "" or tipo_raw == "gema":
		return CATEGORIA_GEMA
	if str(raw.get("mat_id", raw.get("id", ""))) != "" and tipo_raw == "material":
		return CATEGORIA_MATERIAL
	if str(raw.get("efeito", "")) != "":
		return CATEGORIA_CONSUMIVEL
	var nome_l := str(raw.get("nome", "")).to_lower()
	if "poção" in nome_l or "pocao" in nome_l or "elixir" in nome_l:
		return CATEGORIA_CONSUMIVEL
	if "pedra" in nome_l or "gema" in nome_l or "fragmento" in nome_l:
		return CATEGORIA_MATERIAL
	return CATEGORIA_CONSUMIVEL


static func from_dict(raw: Dictionary, index: int = -1) -> ItemData:
	# `new()` não depende do class_name global. `ItemData.new()` falha com
	# "Identifier not found: ItemData" quando o cache de classes ainda não existe,
	# e isso derruba ItemSlotButton, BagUI e ForgePanel.
	var item := new()
	item.inv_index = index
	item.uid = str(raw.get("uid", ""))
	item.nome = str(raw.get("nome", "Item"))
	item.slot = str(raw.get("slot", ""))
	item.tipo = str(raw.get("tipo", ""))
	item.categoria = classify(raw)
	var rar_src: Variant = raw.get("raridade", raw.get("qualidade", "comum"))
	if rar_src is int or rar_src is float:
		item.qualidade = int(rar_src)
		item.raridade = "comum"
	else:
		item.raridade = rarity_key_of(rar_src)
		item.qualidade = int(raw.get("qualidade_nivel", 0))
	item.forge = maxi(0, int(raw.get("forge", 0)))
	item.sockets = clampi(int(raw.get("sockets", 0)), 0, 2)
	item.gems.clear()
	var gems_raw: Variant = raw.get("gems", [])
	if gems_raw is Array:
		for g in gems_raw:
			item.gems.append(str(g))
	item.stats = {}
	var stats_raw: Variant = raw.get("stats", {})
	if stats_raw is Dictionary:
		for k in stats_raw:
			item.stats[str(k)] = stats_raw[k]
	item.efeito = str(raw.get("efeito", ""))
	item.valor = float(raw.get("valor", 0))
	item.quantidade = maxi(1, int(raw.get("quantidade", raw.get("qtd", 1))))
	item.mat_id = str(raw.get("mat_id", raw.get("id", "")))
	item.gem_id = str(raw.get("gem_id", ""))
	item.preco = int(raw.get("preco", 0))
	item.virtual_entry = bool(raw.get("virtual_entry", false))
	if item.uid == "":
		item.uid = "%s_%d_%s" % [item.categoria, index, item.nome]
	return item


func to_dict() -> Dictionary:
	var d := {
		"uid": uid,
		"nome": nome,
		"categoria": categoria,
		"tipo": tipo if tipo != "" else categoria,
		"raridade": raridade,
		"forge": forge,
		"sockets": sockets,
		"gems": gems.duplicate(),
		"stats": stats.duplicate(true),
		"quantidade": quantidade,
	}
	if slot != "":
		d["slot"] = slot
	if efeito != "":
		d["efeito"] = efeito
	if valor != 0.0:
		d["valor"] = valor
	if mat_id != "":
		d["mat_id"] = mat_id
		d["id"] = mat_id
	if gem_id != "":
		d["gem_id"] = gem_id
	if preco > 0:
		d["preco"] = preco
	if qualidade > 0:
		d["qualidade_nivel"] = qualidade
	return d


func is_equipment() -> bool:
	return categoria == CATEGORIA_EQUIPAMENTO and slot != ""


func display_name() -> String:
	if is_equipment() and forge > 0:
		return "%s +%d" % [nome, forge]
	if quantidade > 1:
		return "%s x%d" % [nome, quantidade]
	return nome


func rarity_color() -> Color:
	return color_for_rarity(raridade)


func rarity_label() -> String:
	return label_for_rarity(raridade)


func glyph() -> String:
	if categoria == CATEGORIA_GEMA:
		return str(TYPE_GLYPHS["gema"])
	if categoria == CATEGORIA_MATERIAL:
		if mat_id.begins_with("pedra"):
			return str(TYPE_GLYPHS["pedra"])
		return str(TYPE_GLYPHS["material"])
	if categoria == CATEGORIA_CONSUMIVEL:
		return str(TYPE_GLYPHS["consumivel"])
	return str(TYPE_GLYPHS.get(slot, "■"))


func icon_fill_color() -> Color:
	match categoria:
		CATEGORIA_CONSUMIVEL:
			return Color(0.72, 0.22, 0.28) if efeito == "cura" else Color(0.22, 0.38, 0.78)
		CATEGORIA_MATERIAL:
			return Color(0.55, 0.48, 0.32)
		CATEGORIA_GEMA:
			return Color(0.62, 0.28, 0.72)
		_:
			return rarity_color().darkened(0.45)


func format_stats() -> String:
	if stats.is_empty():
		if categoria == CATEGORIA_CONSUMIVEL and efeito != "":
			return "%s +%s" % [efeito.capitalize(), str(int(valor))]
		return "Sem atributos"
	var parts: PackedStringArray = []
	for k in stats:
		var label := str(STAT_LABELS.get(str(k), str(k).capitalize()))
		parts.append("%s +%s" % [label, str(stats[k])])
	return "  ·  ".join(parts)


func format_sockets() -> String:
	if not is_equipment():
		return "—"
	if sockets <= 0:
		return "Nenhum soquete"
	var filled := gems.size()
	return "%d/%d ocupados" % [filled, sockets]


func format_gems(gem_catalog: Dictionary) -> String:
	if gems.is_empty():
		return "Nenhuma gema engastada"
	var parts: PackedStringArray = []
	for gid in gems:
		var info: Variant = gem_catalog.get(gid, {})
		if info is Dictionary:
			parts.append(str((info as Dictionary).get("nome", gid)))
		else:
			parts.append(gid)
	return ", ".join(parts)
