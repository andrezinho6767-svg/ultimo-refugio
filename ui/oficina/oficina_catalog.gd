extends RefCounted
## Tabelas visuais do mapa v99 para a Oficina. Não lê nem grava data/.

const PEDRA_CUSTO: Array[int] = [2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
const PEDRA_FUSAO: Array[int] = [10, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
const PD_BONUS: Array[float] = [0.0, 0.05, 0.10, 0.18, 0.28, 0.40]
const PD_CHANCE: Array[float] = [0.9, 0.7, 0.5, 0.3, 0.15]
const BENCAO: Array[int] = [0, 1, 3, 5, 7]
const COMPOSE := {
	12: 826686000, 13: 1157360400, 14: 1620304560, 15: 2268426384,
	16: 3175796938, 17: 4446115713, 18: 6224561998, 19: 8714386797,
}
const EVO := [
	{"de": "Divino", "para": "Celestial", "plus": 9, "xp": 1000, "ess": 3, "mult": 1.35},
	{"de": "Celestial", "para": "Ancestral", "plus": 11, "xp": 4000, "ess": 8, "mult": 1.8},
	{"de": "Ancestral", "para": "Primordial", "plus": 12, "xp": 12000, "ess": 20, "mult": 2.5},
]
const REFINO := [
	{"id": "atk", "nome": "Lâmina Afiada", "attr": "ataque", "ganho": 3},
	{"id": "def", "nome": "Couraça", "attr": "defesa", "ganho": 3},
	{"id": "vida", "nome": "Vitalidade", "attr": "vida", "ganho": 15},
	{"id": "vel", "nome": "Leveza", "attr": "velocidade", "ganho": 2},
]
const GEMAS := [
	{"id": "dragao", "nome": "Gema do Dragão", "efeito": "atk físico %", "n": 5, "r": 10, "s": 15},
	{"id": "fenix", "nome": "Gema da Fênix", "efeito": "atk mágico %", "n": 5, "r": 10, "s": 15},
	{"id": "tartaruga", "nome": "Gema da Tartaruga", "efeito": "redução de dano %", "n": 2, "r": 4, "s": 6},
	{"id": "furia", "nome": "Gema da Fúria", "efeito": "chance de crítico %", "n": 5, "r": 10, "s": 15},
]
const ACOES: Array[Dictionary] = [
	{"id": "aprimorar", "nome": "Aprimorar", "api": "forge", "icon": "aprimorar"},
	{"id": "fusao", "nome": "Fusão de pedras", "api": "fuse_stones", "icon": "pedra_2"},
	{"id": "pd", "nome": "Pedra Encaixada", "api": "polish_pd", "icon": "pedra_encaixada"},
	{"id": "socket", "nome": "Sockets", "api": "open_socket", "icon": "perola"},
	{"id": "gemas", "nome": "Gemas", "api": "fuse_gems", "icon": "gema-dragao-0"},
	{"id": "bencao", "nome": "Bênção", "api": "bless_item", "icon": "bencao"},
	{"id": "qualidade", "nome": "Qualidade", "api": "upgrade_quality", "icon": "qualidade"},
	{"id": "grau", "nome": "Grau do item", "api": "", "icon": "frag"},
	{"id": "refino", "nome": "Refino", "api": "forge_spiritual", "icon": "frag"},
	{"id": "estrelas", "nome": "Estrelas", "api": "", "icon": "estrelas"},
	{"id": "evolucao", "nome": "Evolução", "api": "evolve_rarity", "icon": "essencia"},
	{"id": "compose", "nome": "Compose", "api": "compose_spiritual", "icon": "compose"},
	{"id": "trocas", "nome": "Trocas", "api": "", "icon": "frag"},
	{"id": "quebra", "nome": "Quebra", "api": "", "icon": "materiais"},
]


static func forge_cost_line(plus: int) -> String:
	var p := clampi(plus, 0, 11)
	return "+%d → +%d · %d Pedra +%d · %d ouro · sem falha" % [p, p + 1, PEDRA_CUSTO[p], p + 1, (p + 1) * 60]


static func fusion_line(level: int) -> String:
	var lv := clampi(level, 1, 11)
	return "%d pedras +%d → 1 pedra +%d" % [PEDRA_FUSAO[lv - 1], lv, lv + 1]
