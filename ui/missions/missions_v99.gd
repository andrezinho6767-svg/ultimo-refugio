extends RefCounted
## Tabelas da seção 7 do mapa v99. Sem aba Semanais no mapa: essa aba usa DailyMissions.

const MISSING := "—"

## §7.1 Missões diárias (MIS)
const DAILY_MIS := [
	{"id": "kills", "texto": "Derrotar 100 inimigos", "meta": 100, "premio": {"ouro": 150}},
	{"id": "fase", "texto": "Chegar à fase 3", "meta": 3, "premio": {"ouro": 100}},
	{"id": "terr", "texto": "Conquistar 3 territórios", "meta": 3, "premio": {"ouro": 120}},
	{"id": "ads", "texto": "Assistir 1 anúncio simulado", "meta": 1, "premio": {"ouro": 60}},
	{"id": "boss", "texto": "Vencer 1 chefe", "meta": 1, "premio": {"cristais": 10}},
	{"id": "arena", "texto": "Vencer a arena", "meta": 1, "premio": {"cristais": 10}},
]

## §7.1 Extras permanentes
const DAILY_EXTRAS := [
	{"id": "kills500", "texto": "500 kills", "meta": 500, "premio": {"ouro": 500}},
	{"id": "boss3", "texto": "3 chefes", "meta": 3, "premio": {"cristais": 30}},
	{"id": "terr10", "texto": "10 territórios", "meta": 10, "premio": {"ouro": 400}},
	{"id": "fase8", "texto": "fase 8", "meta": 8, "premio": {"cristais": 15}},
	{"id": "vende", "texto": "vender 3 itens/gemas", "meta": 3, "premio": {"ouro": 200}},
]

## §7.2 Missões por nível (Escudos / ESC)
const ESC_OURO := 150
const ESC_CRISTAIS := 5
const ESC_ROWS := [
	{"id": "kills", "nome": "Caçador", "base": 100},
	{"id": "boss", "nome": "Matador de Chefes", "base": 2},
	{"id": "arena", "nome": "Campeão da Arena", "base": 1},
	{"id": "terr", "nome": "Conquistador", "base": 5},
	{"id": "forja", "nome": "Mestre da Forja", "base": 3},
	{"id": "vende", "nome": "Mercador", "base": 3},
]

## §7.3 Crônicas
const CHRONICLES := [
	{"n": 1, "titulo": "O Chamado das Cidades Gêmeas", "nivel": 1, "tipo": "kills", "meta": 50, "premio": {"pedra": 4, "perola": 1}},
	{"n": 2, "titulo": "A Primeira Forja", "nivel": 1, "tipo": "forja", "meta": 1, "premio": {"pedra": 5, "gema_dragao_0": 1}},
	{"n": 3, "titulo": "O Ogro das Montanhas", "nivel": 2, "tipo": "boss", "meta": 1, "premio": {"perola": 1, "selo": 2}},
	{"n": 4, "titulo": "O Torneio do Pátio", "nivel": 3, "tipo": "arena", "meta": 1, "premio": {"gema_furia_0": 1, "pedra": 8}},
	{"n": 5, "titulo": "A Praga dos Campos", "nivel": 4, "tipo": "kills", "meta": 600, "premio": {"broca": 2, "gema_fenix_0": 1}},
	{"n": 6, "titulo": "Os Selos Rompidos", "nivel": 6, "tipo": "boss", "meta": 4, "premio": {"gema_tartaruga_1": 1, "selo": 3}},
	{"n": 7, "titulo": "O Caminho do Mestre", "nivel": 8, "tipo": "forja", "meta": 15, "premio": {"perola": 4, "gema_dragao_1": 1}},
	{"n": 8, "titulo": "O Portal do Submundo", "nivel": 10, "tipo": "boss", "meta": 10, "premio": {"gema_dragao_2": 1, "selo": 5, "cristais": 50}},
	{"n": 9, "titulo": "Lenda do Último Refúgio", "nivel": 14, "tipo": "kills", "meta": 5000, "premio": {"gema_tartaruga_2": 2, "pedra": 40, "cristais": 100}},
]

## §7.4 Marcos (PB)
const MARCOS := [
	{"nome": "Vitórias", "metas": [1, 5, 10, 25, 50, 100, 200, 350, 500, 750, 1000]},
	{"nome": "Níveis da árvore", "metas": [1, 5, 10, 20, 35, 50, 70, 90]},
	{"nome": "Qualidade de itens", "metas": [1, 3, 5, 10, 15, 25]},
	{"nome": "Nível do herói", "metas": [5, 10, 15, 20, 30, 40, 50]},
]


static func esc_meta(base: int, level_n: int) -> int:
	var n := maxi(1, level_n)
	return int(base * n * (n + 1) / 2)


static func esc_reward(level_n: int) -> Dictionary:
	var n := maxi(1, level_n)
	return {"ouro": ESC_OURO * n, "cristais": ESC_CRISTAIS * n}


static func marco_reward(index_i: int) -> int:
	return 10 * (index_i + 1)


static func reward_entries(premio: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key in premio.keys():
		out.append({"id": str(key), "qtd": premio[key], "label": str(key)})
	if out.is_empty():
		out.append({"id": "", "qtd": MISSING, "label": MISSING})
	return out
