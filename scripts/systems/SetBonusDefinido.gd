extends Node
class_name SetBonusDefinido
## Bônus de Sets definidos (mapa seção 2.4 — valores não especificados no mapa original).
## Limiares 3/5/8. Bônus aplicados conforme raridade efetiva.
## Complementa SetManager. Sem autoload obrigatório.

const BONUS_POR_LIMIAR := {
	3: {"atk_pct": 0.05, "def": 5},
	5: {"atk_pct": 0.10, "vida": 50, "crit_pct": 0.05},
	8: {"atk_pct": 0.18, "vida": 120, "def": 15, "vel": 10},
}

static func calcular(itens_equipados: Array) -> Dictionary:
	var bonus := {}
	var por_raridade := {}
	for item in itens_equipados:
		if not item is Dictionary:
			continue
		var r := int(item.get("raridade_idx", 0)) + int(item.get("evo", 0))
		por_raridade[r] = int(por_raridade.get(r, 0)) + 1

	var melhor_produto := 0
	var melhor_limiar := 0
	for limiar in [3, 5, 8]:
		var count := 0
		for r in por_raridade:
			if int(r) >= limiar:
				count += por_raridade[r]
		var produto := count * limiar
		if produto > melhor_produto:
			melhor_produto = produto
			melhor_limiar = limiar

	if melhor_limiar > 0 and BONUS_POR_LIMIAR.has(melhor_limiar):
		bonus = BONUS_POR_LIMIAR[melhor_limiar].duplicate()
		bonus["limiar"] = melhor_limiar
	return bonus
