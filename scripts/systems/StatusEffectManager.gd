extends Node
class_name StatusEffectManager
# Buffs, debuffs e status effects

signal efeito_aplicado(alvo: Node, efeito: String, duracao: float)

var efeitos_ativos: Dictionary = {}

func aplicar(alvo: Node, efeito: String, duracao: float, valor: float) -> void:
	var id := str(alvo.get_instance_id()) + "_" + efeito
	efeitos_ativos[id] = {"alvo": alvo, "efeito": efeito, "duracao": duracao, "valor": valor}
	efeito_aplicado.emit(alvo, efeito, duracao)

func processar(delta: float) -> void:
	var para_remover: Array = []
	for id in efeitos_ativos:
		efeitos_ativos[id]["duracao"] -= delta
		if efeitos_ativos[id]["duracao"] <= 0:
			para_remover.append(id)
	for id in para_remover:
		efeitos_ativos.erase(id)
