extends RefCounted
## Catálogo visual do Ranking.
## Fonte: mapa v99 §7.4 Marcos (PB), §8.1 Fórmula de Poder, §5.3 patentes da Torre,
## e o changelog v99 "Ranking de Poder".
## data/ranking.json e ranking_tiers.json entram só como leitura e divergência.

const Icons := preload("res://ui/icons/IconCatalog.gd")
const MAP_RANKING := "mapa v99 changelog v99: Ranking de Poder (herói, classe, nível, BP, Torre, set equipado)"
const MAP_FORMULA := "mapa v99 §8.1 Fórmula de Poder (poderHeroi)"
const MAP_MARCOS := "mapa v99 §7.4 Marcos (PB)"
const MAP_TORRE := "mapa v99 §5.3 Torre do Abismo — patentes a cada 10 andares"

const RANKING_PATH := "res://data/ranking.json"
const TIERS_PATH := "res://data/ranking_tiers.json"
const MODES_PATH := "res://data/modes.json"

const POWER_WEIGHTS := {
	"PB_PESO_MAIS": 65,
	"PB_PESO_QUALIDADE": 10,
	"PB_PESO_GRAU_GEMA": 7,
	"PB_PESO_NIVEL": 6,
	"PB_PESO_ARVORE": 4,
	"PB_PESO_BONUS": 8,
}
const POWER_CAP := 50000000
const PB_VITORIA := 2
const PB_ARENA := 5
const PB_CHEFE_MIN := 100
const PB_CHEFE_MAX := 2000

const TORRE_PATENTES: PackedStringArray = [
	"Recruta", "Guarda", "Cavaleiro", "Capitão", "General", "Campeão",
	"Mestre", "Grão-Mestre", "Lenda", "Imortal", "Soberano do Refúgio",
]

const MARCOS: Array[Dictionary] = [
	{"nome": "Vitórias", "metas": [1, 5, 10, 25, 50, 100, 200, 350, 500, 750, 1000]},
	{"nome": "Níveis da árvore", "metas": [1, 5, 10, 20, 35, 50, 70, 90]},
	{"nome": "Qualidade de itens", "metas": [1, 3, 5, 10, 15, 25]},
	{"nome": "Nível do herói", "metas": [5, 10, 15, 20, 30, 40, 50]},
]

const CLASS_PT := {
	"warrior": "Guerreiro",
	"trojan": "Troiano",
	"archer": "Arqueiro",
	"taoist": "Taoísta",
	"ninja": "Ninja",
}


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func save_data(host: Node) -> Dictionary:
	if host == null:
		return {}
	var sm := host.get_node_or_null("/root/SaveManager")
	if sm == null:
		return {}
	var sd: Variant = sm.get("save_data")
	return sd if sd is Dictionary else {}


static func class_name_pt(sd: Dictionary) -> String:
	var key := str(sd.get("classe", "warrior")).to_lower()
	return str(CLASS_PT.get(key, key.capitalize()))


static func equipped_set_label(sd: Dictionary) -> String:
	var eq: Variant = sd.get("eq", {})
	if not (eq is Dictionary) or (eq as Dictionary).is_empty():
		return "nenhum set equipado"
	var names: PackedStringArray = []
	for slot in (eq as Dictionary).keys():
		var item: Variant = eq[slot]
		if item is Dictionary:
			names.append(str(item.get("nome", slot)))
		else:
			names.append(str(slot))
	return ", ".join(names)


static func marco_reward(index: int) -> int:
	return 10 * (index + 1)


static func patente_for_floor(andar: int) -> String:
	if andar <= 0:
		return TORRE_PATENTES[0]
	var idx := clampi(int(andar / 10), 0, TORRE_PATENTES.size() - 1)
	return TORRE_PATENTES[idx]


static func pb_texture() -> Texture2D:
	return Icons.texture_for_material("pb")


static func gold_texture() -> Texture2D:
	return Icons.texture_for_material("ouro")


static func prototype_ranking() -> Dictionary:
	var raw: Variant = load_json(RANKING_PATH)
	return raw if raw is Dictionary else {}


static func prototype_tiers() -> Dictionary:
	var raw: Variant = load_json(TIERS_PATH)
	return raw if raw is Dictionary else {}


static func remote_rows() -> Array:
	var cfg := prototype_ranking()
	var pbdef: Variant = cfg.get("poder_batalha", {})
	if pbdef is Dictionary:
		var rows: Variant = (pbdef as Dictionary).get("ranking", [])
		return rows if rows is Array else []
	return []


static func divergence_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	var cfg := prototype_ranking()
	var pbdef: Dictionary = cfg.get("poder_batalha", {}) if cfg.get("poder_batalha", {}) is Dictionary else {}
	lines.append("Mapa §8.1: poder = round(1 + 49_999_999 * soma ponderada / soma dos pesos), teto 50.000.000.")
	lines.append("data/ranking.json fórmula: %s" % str(pbdef.get("formula", "(ausente)")))
	lines.append("data/ranking.json ranking: %d linhas." % remote_rows().size())
	var pts: Dictionary = cfg.get("pontos_batalha", {}) if cfg.get("pontos_batalha", {}) is Dictionary else {}
	lines.append("data/ranking.json ganho_por_vitoria: %s (mapa §8.1 PB_VITORIA = 2)." % str(pts.get("ganho_por_vitoria", "?")))
	lines.append("data/ranking_tiers.json define faixas bronze…diamante; o mapa v99 não lista essas faixas.")
	return lines
