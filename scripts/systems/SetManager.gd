extends Node
class_name SetManager

# Sets v99 (mapa seção 2.4)
const LIMIARES := [3, 5, 8]

func calcular_bonus(equipados: Array) -> Dictionary:
	var contagem := {}
	for item in equipados:
		if not item is Dictionary:
			continue
		var rar := int(item.get("raridade_num", 0)) + int(item.get("evo", 0))
		for r in range(rar + 1):
			contagem[r] = int(contagem.get(r, 0)) + 1
	var melhor := {"qtd": 0, "rar": 0, "produto": 0}
	for rar in contagem:
		var q := int(contagem[rar])
		for lim in LIMIARES:
			if q >= lim:
				var prod := lim * rar
				if prod > melhor.produto:
					melhor = {"qtd": lim, "rar": rar, "produto": prod}
	return melhor
