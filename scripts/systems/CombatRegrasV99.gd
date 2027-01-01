extends RefCounted
class_name CombatRegrasV99
# Regras globais de combate do mapa v99, seções 5.1 e 5.2.
# UPS e combos ficam para o próximo bloco (gancho 8).

const DATA_PATH := "res://data/combate.json"


static func dados() -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return parsed if parsed is Dictionary else {}


static func imunidade_critico(nivel: int) -> float:
	var d := dados()
	var base := float(d.get("IMUNIDADE_CRITICO_BASE", 0.3))
	var por := float(d.get("IMUNIDADE_CRITICO_POR_NIVEL", 0.01))
	var teto := float(d.get("IMUNIDADE_CRITICO_MAX", 0.8))
	return minf(teto, base + por * float(maxi(0, nivel)))


static func bonus_fraqueza(classe: String, indice_chefe: int) -> float:
	var d := dados()
	var ciclo: Array = d.get("FRAQUEZA", [])
	if ciclo.is_empty():
		return 1.0
	var fraca := str(ciclo[posmod(indice_chefe, ciclo.size())])
	if classe.strip_edges().to_lower() == fraca:
		return float(d.get("BONUS_FRAQUEZA", 1.75))
	return 1.0


static func vida_chefe_classico(indice: int) -> int:
	var d := dados()
	var bosses: Array = d.get("bosses", [])
	if indice < 0 or indice >= bosses.size() or not (bosses[indice] is Dictionary):
		return 0
	var hp := int((bosses[indice] as Dictionary).get("hp", 0))
	return (hp + 6000) * int(d.get("CHEFE_VIDA_MULT", 30))
