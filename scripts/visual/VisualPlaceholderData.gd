class_name VisualPlaceholderData
extends RefCounted

# ============================================================================
# Último Refúgio 3D — Dados de Raridade, Ícones & Placeholders Beta (v20)
# NOTA: Missões de Campanha/Recompensa e Receitas da Forja Espiritual abaixo
# são DADOS PLACEHOLDER claramente separados até o backend definitivo existir.
# ============================================================================

const RARITY_COLORS := {
	"comum": Color(0.70, 0.74, 0.80, 1.0),
	"incomum": Color(0.32, 0.84, 0.48, 1.0),
	"raro": Color(0.30, 0.66, 0.98, 1.0),
	"epico": Color(0.74, 0.42, 0.98, 1.0),
	"lendario": Color(0.98, 0.74, 0.24, 1.0),
}

const RARITY_LABELS := {
	"comum": "Comum",
	"incomum": "Incomum",
	"raro": "Raro",
	"epico": "Épico",
	"lendario": "Lendário",
}

const SLOT_LABELS := {
	"capacete": "Capacete",
	"armadura": "Armadura",
	"arma": "Arma",
	"secundaria": "Secundária",
	"colar": "Colar",
	"anel": "Anel",
	"pulseira": "Pulseira",
	"botas": "Botas",
}

# PLACEHOLDER: Missões de história e contratos extras (complementam DailyMissions)
const PLACEHOLDER_MISSIONS := [
	{
		"id": "story_citadel",
		"categoria": "História (Placeholder)",
		"titulo": "Sentinelas da Estrada Dourada",
		"desc": "Vença a primeira onda de esqueletos diante da Cidadela Élfica.",
		"progresso": 1,
		"alvo": 1,
		"recompensa_ouro": 150,
		"recompensa_cristais": 5,
		"recompensa_essencia": 1,
		"resgatada": false,
	},
	{
		"id": "bounty_forge",
		"categoria": "Contrato (Placeholder)",
		"titulo": "Têmpera do Ferreiro",
		"desc": "Aprimore qualquer equipamento para +1 na Forja do Refúgio.",
		"progresso": 0,
		"alvo": 1,
		"recompensa_ouro": 120,
		"recompensa_cristais": 3,
		"recompensa_essencia": 0,
		"resgatada": false,
	},
	{
		"id": "bounty_boss",
		"categoria": "Caçada Épica (Placeholder)",
		"titulo": "A Sombra da Fenda",
		"desc": "Enfrente e derrote o Guardião Sombrio na Onda de Chefe.",
		"progresso": 0,
		"alvo": 1,
		"recompensa_ouro": 400,
		"recompensa_cristais": 15,
		"recompensa_essencia": 3,
		"resgatada": false,
	},
]

# PLACEHOLDER: Infusões da Forja Espiritual
const SPIRIT_INFUSIONS := [
	{"id": "astral_flame", "nome": "Chama Astral", "bonus_stat": "atk", "bonus_val": 6, "custo_frag": 3, "custo_jade": 15, "desc": "+6 ATK e brilho arcano dourado-violeta."},
	{"id": "dusk_aegis", "nome": "Égide Crepuscular", "bonus_stat": "def", "bonus_val": 5, "custo_frag": 3, "custo_jade": 15, "desc": "+5 DEF e proteção espiritual da Cidadela."},
	{"id": "rift_vitality", "nome": "Vigor da Fenda", "bonus_stat": "vida", "bonus_val": 35, "custo_frag": 4, "custo_jade": 20, "desc": "+35 VIDA máxima imbuída em essência astral."},
	{"id": "phantom_step", "nome": "Passo Fantasma", "bonus_stat": "vel", "bonus_val": 4, "custo_frag": 4, "custo_jade": 20, "desc": "+4 VEL com rastro místico turquesa."},
]

static var _tex_cache: Dictionary = {}


static func get_icon(icon_name: String) -> Texture2D:
	if _tex_cache.has(icon_name):
		return _tex_cache[icon_name] as Texture2D
	var res_path := "res://icons/%s.png" % icon_name
	if ResourceLoader.exists(res_path):
		var t: Texture2D = load(res_path) as Texture2D
		if t != null:
			_tex_cache[icon_name] = t
			return t
	# Fallback direto via Image.load_from_file (funciona mesmo sem .import em headless!)
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.new()
		if img.load(abs_path) == OK:
			var itex := ImageTexture.create_from_image(img)
			_tex_cache[icon_name] = itex
			return itex
	return null


static func rarity_key(item: Dictionary) -> String:
	var r := String(item.get("qualidade", item.get("raridade", "comum"))).to_lower()
	if RARITY_COLORS.has(r):
		return r
	return "comum"


static func rarity_color(item: Dictionary) -> Color:
	return RARITY_COLORS.get(rarity_key(item), RARITY_COLORS["comum"]) as Color


static func icon_for_item(item: Dictionary) -> Texture2D:
	var explicit := String(item.get("icon", ""))
	if explicit != "":
		var ex := get_icon(explicit)
		if ex != null:
			return ex
	var nome := String(item.get("nome", "")).to_lower()
	var slot := String(item.get("slot", "")).to_lower()
	if "poção" in nome or "pocao" in nome:
		return get_icon("potion_mp" if "mana" in nome else "potion_hp")
	if "machado" in nome:
		return get_icon("axe_war")
	if "pergaminho" in nome:
		return get_icon("scroll_tp")
	if "manto" in nome or "capa" in nome:
		return get_icon("cloak_dusk")
	if "astral" in nome and ("lâmina" in nome or "lamina" in nome or "espada" in nome):
		return get_icon("sword_astral")
	if "arco" in nome:
		return get_icon("bow_legendary" if ("solar" in nome or rarity_key(item) == "lendario") else "bow_elven")
	if "cajado" in nome or "talism" in nome:
		return get_icon("staff_jade")
	if "adaga" in nome or "lâmina" in nome or "lamina" in nome:
		return get_icon("daggers_shadow")
	if slot == "secundaria" or "escudo" in nome:
		return get_icon("shield_elven")
	if slot == "pulseira" or "pulseira" in nome:
		return get_icon("bracelet_gold")
	if slot == "arma" or "espada" in nome or "lança" in nome:
		return get_icon("sword_iron")
	if slot == "capacete" or slot == "elmo" or "elmo" in nome or "capacete" in nome:
		return get_icon("helm_vigil" if "vigília" in nome or "vigilia" in nome else "helm_knight")
	if slot == "armadura" or "armadura" in nome or "placa" in nome or "cota" in nome:
		return get_icon("armor_plate" if ("placa" in nome or rarity_key(item) in ["raro", "epico", "lendario"]) else "armor_leather")
	if slot == "botas" or "bota" in nome:
		return get_icon("boots_swift")
	if slot == "anel" or "anel" in nome:
		if "ferro" in nome:
			return get_icon("ring_iron")
		return get_icon("ring_ruby" if rarity_key(item) in ["epico", "lendario"] else "ring_copper")
	if slot == "colar" or "colar" in nome:
		return get_icon("necklace_silver" if "prata" in nome else "necklace_jade")
	return get_icon("ore_stone")



static func ghost_icon_for_slot(slot_key: String) -> Texture2D:
	match slot_key:
		"capacete": return get_icon("helm_knight")
		"armadura": return get_icon("armor_plate")
		"arma": return get_icon("sword_iron")
		"secundaria": return get_icon("shield_elven")
		"colar": return get_icon("necklace_jade")
		"anel": return get_icon("ring_copper")
		"pulseira": return get_icon("bracelet_gold")
		"botas": return get_icon("boots_swift")
	return get_icon("ore_stone")


static func ensure_beta_sample_items(save_node: Node) -> void:
	if save_node == null:
		return
	var sd: Dictionary = save_node.get("save_data")
	var inv: Array = sd.get("inv", [])
	# Se só tiver itens muito básicos ou vazio, enriquece com 4 peças variadas para demonstrar raridades no Beta
	if inv.size() < 7:
		var extras := [
			{"nome": "Elmo do Guardião Élfico", "slot": "capacete", "stats": {"def": 10, "vida": 25}, "forge": 1, "qualidade": "raro", "icon": "helm_knight"},
			{"nome": "Arco da Brisa Outonal", "slot": "arma", "stats": {"atk": 18, "vel": 4}, "forge": 2, "qualidade": "epico", "icon": "bow_elven"},
			{"nome": "Anel Rubi da Fenda", "slot": "anel", "stats": {"atk": 14, "vida": 30}, "forge": 0, "qualidade": "lendario", "icon": "ring_ruby"},
			{"nome": "Poção de Mana", "efeito": "energia", "valor": 30, "forge": 0, "qualidade": "incomum", "icon": "potion_mp"},
		]
		for ex in extras:
			var exists := false
			for it in inv:
				if String(it.get("nome", "")) == String(ex["nome"]):
					exists = true
					break
			if not exists:
				inv.append(ex.duplicate(true))
		sd["inv"] = inv
		if int(sd.get("ouro", 0)) < 300:
			sd["ouro"] = 450
		var mat: Dictionary = sd.get("mat", {})
		if int(mat.get("essencia", 0)) < 2:
			mat["essencia"] = 2
		sd["mat"] = mat
