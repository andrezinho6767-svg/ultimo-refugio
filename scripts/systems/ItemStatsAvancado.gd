extends RefCounted
class_name ItemStatsAvancado
# Calcula stats finais do item considerando todos os sistemas

static func calcular(item: Dictionary) -> Dictionary:
	var base: Dictionary = item.get("stats_base", item.get("stats", {}))
	var forge := int(item.get("forge", 0))
	var mult_evo := float(item.get("mult_evo", 1.0))
	var pd := int(item.get("pd", 0))
	var bencao := int(item.get("bencao", 0))
	var polimento := int(item.get("polimento", 0))
	var estrelas := int(item.get("estrelas", 0))
	var resultado: Dictionary = {}
	for k in base:
		var b := float(base[k])
		var valor := (b + b * 0.08 * forge) * mult_evo
		valor *= 1.0 + pd * 0.03
		valor *= 1.0 + bencao * 0.05
		valor *= 1.0 + polimento * 0.04
		valor *= 1.0 + estrelas * 0.20
		resultado[k] = int(round(valor))
	return resultado
