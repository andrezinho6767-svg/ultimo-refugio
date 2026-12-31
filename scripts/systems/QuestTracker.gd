extends Node
class_name QuestTracker
# Rastreador de quests ativas

var ativas: Array = []

func adicionar(quest_id: String) -> void:
	if not ativas.has(quest_id):
		ativas.append(quest_id)

func remover(quest_id: String) -> void:
	ativas.erase(quest_id)
