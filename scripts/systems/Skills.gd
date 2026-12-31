extends Node
# Skills (autoload legado) — agora encaminha para o SkillSystem, que é a fonte única
# de recarga/mana das habilidades das 5 classes. Mantido para não quebrar chamadas antigas.

var cooldowns := {"skill1": 0.0, "skill2": 0.0, "skill3": 0.0}
var max_cd := {"skill1": 8.0, "skill2": 12.0, "skill3": 15.0}

const SLOT_INDEX := {"skill1": 0, "skill2": 1, "skill3": 2, "skill_2": 0, "skill_3": 1, "skill_4": 2}


func _index_of(skill_id: String) -> int:
	return int(SLOT_INDEX.get(skill_id, -1))


func use_skill(skill_id: String) -> bool:
	var index := _index_of(skill_id)
	var sys := get_node_or_null("/root/SkillSystem")
	if sys and index >= 0:
		var players := get_tree().get_nodes_in_group("player")
		if players.is_empty():
			return false
		return sys.use_skill(index, players[0])
	if cooldowns.get(skill_id, 0) > 0:
		return false
	cooldowns[skill_id] = max_cd.get(skill_id, 10.0)
	print("Habilidade usada: ", skill_id)
	return true


func get_cooldown_ratio(skill_id: String) -> float:
	var index := _index_of(skill_id)
	var sys := get_node_or_null("/root/SkillSystem")
	if sys and index >= 0:
		return sys.get_cooldown_ratio(sys.get_current_class(), index)
	var maxc = max_cd.get(skill_id, 10.0)
	return cooldowns.get(skill_id, 0) / maxc


func _process(delta: float) -> void:
	for k in cooldowns:
		if cooldowns[k] > 0:
			cooldowns[k] = max(0, cooldowns[k] - delta)
