class_name ForjaCatalog
extends RefCounted
## Rótulos e placeholders do Painel Forja. Sem regra de custo e sem save.

const SECTIONS: Array[Dictionary] = [
	{"id": "aprimorar", "label": "Aprimorar (+)", "icon": "aprimorar", "hint": "Sobe o item de +1 a +12 com a Pedra do nível."},
	{"id": "gemas", "label": "Gemas", "icon": "gemas", "hint": "Abre soquete e encaixa gema no item. Diferente da aba Gemas da Oficina."},
	{"id": "bencao", "label": "Bênção", "icon": "bencao", "hint": "Sobe a bênção do item com Selo Sagrado e ouro."},
	{"id": "qualidade", "label": "Qualidade/Polimento", "icon": "qualidade", "hint": "Polimento com Jade e Fragmento Espiritual."},
	{"id": "refino", "label": "Refino", "icon": "refino", "hint": "Refino espiritual dos 4 atributos, até o teto visual."},
	{"id": "compose", "label": "Compose", "icon": "compose", "hint": "Compose espiritual de +13 a +20 com Pontos Espirituais."},
	{"id": "evolucao", "label": "Evolução", "icon": "evolucao", "hint": "Evolução de raridade dos itens Divinos. Estrelas ficam desabilitadas sem sistema."},
]

const SECOES_FERREIRO: PackedStringArray = ["aprimorar", "gemas", "bencao", "qualidade", "refino"]
const SECOES_ESPIRITUAL: PackedStringArray = ["compose", "evolucao", "refino"]

const COMPOSE_CUSTOS := {
	13: 826686000,
	14: 1157360400,
	15: 1620304560,
	16: 2268426384,
	17: 3175796938,
	18: 4446115713,
	19: 6224561998,
	20: 8714386797,
}

const EVOLUCAO_RARIDADE := [
	{"de": "Divino", "para": "Celestial", "plus": 9, "xp": 1000, "essencia": 3},
	{"de": "Celestial", "para": "Ancestral", "plus": 11, "xp": 4000, "essencia": 8},
	{"de": "Ancestral", "para": "Primordial", "plus": 12, "xp": 12000, "essencia": 20},
]

const HEADER_MATERIALS: Array[Dictionary] = [
	{"id": "ouro", "nome": "Ouro"},
	{"id": "jade", "nome": "Jade"},
	{"id": "frag", "nome": "Frag"},
	{"id": "selo", "nome": "Selo"},
	{"id": "perola", "nome": "Pérola"},
	{"id": "broca", "nome": "Broca"},
	{"id": "essencia", "nome": "Essência"},
]

const GEMS: Array[Dictionary] = [
	{"id": "dragao", "nome": "Dragão", "efeito": "Ataque físico"},
	{"id": "fenix", "nome": "Fênix", "efeito": "Ataque mágico"},
	{"id": "tartaruga", "nome": "Tartaruga", "efeito": "Redução de dano"},
	{"id": "furia", "nome": "Fúria", "efeito": "Chance de crítico"},
]

const REFINE_ATTRS: Array[Dictionary] = [
	{"id": "atk", "nome": "Lâmina Afiada", "stat": "Ataque"},
	{"id": "def", "nome": "Couraça", "stat": "Defesa"},
	{"id": "vida", "nome": "Vitalidade", "stat": "Vida"},
	{"id": "vel", "nome": "Leveza", "stat": "Velocidade"},
]

const QUALITY_NAMES: Array[String] = ["Bronze", "Prata", "Ouro", "Platina", "Diamante", "Supremo"]

const PLACEHOLDER_COUNTS := {
	"ouro": 300,
	"jade": 12,
	"frag": 40,
	"selo": 3,
	"perola": 2,
	"broca": 1,
	"essencia": 1,
	"pedra_1": 8,
	"pedra_2": 4,
	"pedra_3": 2,
	"pedra_4": 1,
	"pedra_5": 1,
	"pedra_6": 0,
	"pedra_7": 0,
	"pedra_8": 0,
	"pedra_9": 0,
	"pedra_10": 0,
	"pedra_11": 0,
	"pedra_12": 0,
	"dragao": 2,
	"fenix": 1,
	"tartaruga": 1,
	"furia": 0,
	"dragao_g0": 2,
	"dragao_g1": 0,
	"dragao_g2": 0,
	"fenix_g0": 1,
	"fenix_g1": 0,
	"fenix_g2": 0,
	"tartaruga_g0": 1,
	"tartaruga_g1": 0,
	"tartaruga_g2": 0,
	"furia_g0": 0,
	"furia_g1": 0,
	"furia_g2": 0,
}

const PLACEHOLDER_ITEM := {
	"id": "preview_luvas",
	"nome": "Luvas dos Imortais",
	"slot": "luvas",
	"raridade": "Lendário",
	"forge": 9,
	"qualidade": 1,
	"bencao": 1,
	"sockets": 1,
	"gems": ["dragao"],
	"espiritual": {"atk": 4, "def": 2, "vida": 3, "vel": 1},
	"glyph": "Lu",
}


static func section_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for row in SECTIONS:
		ids.append(str(row.get("id", "")))
	return ids


static func section_of(section_id: String) -> Dictionary:
	for row in SECTIONS:
		if str(row.get("id", "")) == section_id:
			return row
	return SECTIONS[0]


static func is_section(section_id: String) -> bool:
	for row in SECTIONS:
		if str(row.get("id", "")) == section_id:
			return true
	return false


static func quality_name(level: int) -> String:
	var n := clampi(level, 0, QUALITY_NAMES.size() - 1)
	return QUALITY_NAMES[n]


static func material_name(mat_id: String) -> String:
	for row in HEADER_MATERIALS:
		if str(row.get("id", "")) == mat_id:
			return str(row.get("nome", mat_id))
	if mat_id.begins_with("pedra"):
		var lv := 1
		if mat_id == "pedra" or mat_id == "pedra_1":
			lv = 1
		else:
			lv = int(mat_id.get_slice("_", 1))
		return "Pedra +%d" % maxi(lv, 1)
	for gem in GEMS:
		if str(gem.get("id", "")) == mat_id:
			return "Gema do %s" % str(gem.get("nome", mat_id))
	return mat_id


static func placeholder_counts() -> Dictionary:
	return PLACEHOLDER_COUNTS.duplicate(true)


static func placeholder_item() -> Dictionary:
	return PLACEHOLDER_ITEM.duplicate(true)
