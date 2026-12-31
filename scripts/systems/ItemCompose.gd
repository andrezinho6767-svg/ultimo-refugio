extends RefCounted
class_name ItemCompose
# Tabelas de Compose +13..+20, evolução de raridade e quebra (mapa v99).

const DATA_PATH := "res://data/compose_evolucao.json"

const REFINE_MAX := 12
const PLUS_MAX := 20
const COMPOSE_MAX := 8
const RARITY_MAX := 10

static var _loaded: bool = false
static var data: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	reload()


static func reload() -> void:
	data = _read_json(DATA_PATH)
	_loaded = true


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func section(name: String) -> Dictionary:
	ensure_loaded()
	var raw: Variant = data.get(name, {})
	return raw if raw is Dictionary else {}


static func plus_max() -> int:
	return int(section("compose").get("plus_max", PLUS_MAX))


static func refine_max() -> int:
	return int(section("compose").get("plus_refino_max", REFINE_MAX))


static func compose_level_of_plus(plus: int) -> int:
	return clampi(plus - refine_max(), 0, COMPOSE_MAX)


static func compose_row(next_plus: int) -> Dictionary:
	var niveis: Variant = section("compose").get("niveis", {})
	if niveis is Dictionary:
		var row: Variant = niveis.get(str(next_plus), {})
		return row if row is Dictionary else {}
	return {}


static func compose_chance(next_plus: int) -> float:
	var row := compose_row(next_plus)
	if row.is_empty():
		return 0.0
	return float(row.get("chance", section("compose").get("chance_padrao", 1.0)))


static func evolution_row(next_level: int) -> Dictionary:
	var passos: Variant = section("evolucao").get("passos", {})
	if passos is Dictionary:
		var row: Variant = passos.get(str(next_level), {})
		return row if row is Dictionary else {}
	return {}


static func next_evolution_level(current: int) -> int:
	if current < 7 or current >= RARITY_MAX:
		return 0
	var nxt := current + 1
	return nxt if not evolution_row(nxt).is_empty() else 0


static func break_returns_gems() -> bool:
	return bool(section("quebra").get("devolver_gemas", true))


static func break_extra(rarity: int, plus: int) -> Dictionary:
	var out: Dictionary = {}
	var by_rarity: Variant = section("quebra").get("extra_por_raridade", {})
	if by_rarity is Dictionary:
		var row: Variant = by_rarity.get(str(rarity), {})
		if row is Dictionary:
			for k in row:
				out[str(k)] = int(out.get(str(k), 0)) + int(row[k])
	var bands: Variant = section("quebra").get("extra_por_plus_min", [])
	var best: Dictionary = {}
	var best_min := -1
	if bands is Array:
		for band in bands:
			if band is Dictionary:
				var need := int(band.get("plus_min", 0))
				if plus >= need and need >= best_min:
					best_min = need
					best = band
	for k in best:
		if str(k) == "plus_min":
			continue
		out[str(k)] = int(out.get(str(k), 0)) + int(best[k])
	return out
