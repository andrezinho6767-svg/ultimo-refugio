extends RefCounted
class_name ItemStats
# Fórmula de stats do item, mapa v99 seção 2.3.
# s[k] = round((base[k] + round(base[k]*0.08*plus) + flat[k]*plus) * mult_evo)
# flat = {atk:2, def:2, vida:6, vel:1}
# mult_evo = [1, 1.35, 1.8, 2.5][evo]

const FLAT := {"atk": 2, "def": 2, "vida": 6, "vel": 1}
const MULT_EVO := [1.0, 1.35, 1.8, 2.5]
const PERCENT_PER_PLUS := 0.08


static func calcular(item: Dictionary) -> Dictionary:
	var base: Dictionary = {}
	if item.get("stats_base", null) is Dictionary:
		base = item["stats_base"]
	elif item.get("stats", null) is Dictionary:
		base = item["stats"]
	var plus := int(item.get("forge", item.get("plus", 0)))
	var evo := clampi(int(item.get("evo", 0)), 0, 3)
	var mult := float(MULT_EVO[evo])
	var out := {}
	for k in base:
		var chave := str(k)
		if chave == "hp":
			chave = "vida"
		if not FLAT.has(chave) and not base.has(k):
			continue
		var b := float(base[k])
		var flat := float(FLAT.get(chave, 0))
		var s: float = round((b + round(b * PERCENT_PER_PLUS * float(plus)) + flat * float(plus)) * mult)
		out[chave] = int(s)
	return out
