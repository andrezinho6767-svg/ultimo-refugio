extends Node
class_name SetBonusManager
# Bônus de set / elo de equipamentos

signal set_ativado(set_id: String, pecas: int)
signal set_desativado(set_id: String)

var sets: Dictionary = {}

func _ready() -> void:
	_carregar_sets()

func _carregar_sets() -> void:
	# Placeholder — carregar de data/sets.json quando existir
	sets = {
		"guerreiro": {"pecas_necessarias": 4, "bonus": {"atk": 0.10, "def": 0.05}},
		"mago": {"pecas_necessarias": 4, "bonus": {"atk": 0.08, "mana": 0.15}}
	}

func verificar_sets(equipados: Dictionary) -> Dictionary:
	var ativos: Dictionary = {}
	# Contagem simples por set_id nos itens equipados
	var contagem: Dictionary = {}
	for slot in equipados:
		var item: Dictionary = equipados[slot]
		var set_id := str(item.get("set", ""))
		if set_id != "":
			contagem[set_id] = int(contagem.get(set_id, 0)) + 1
	for set_id in contagem:
		var info: Dictionary = sets.get(set_id, {})
		var precisa := int(info.get("pecas_necessarias", 4))
		if int(contagem[set_id]) >= precisa:
			ativos[set_id] = info.get("bonus", {})
			set_ativado.emit(set_id, int(contagem[set_id]))
	return ativos
