extends Node
# SkillCooldowns (legado, não é autoload) — consulta/aciona o SkillSystem quando existe.

var cooldowns = {"skill_2": 0.0, "skill_3": 0.0, "skill_4": 0.0}
var max_cd = {"skill_2": 3.0, "skill_3": 5.0, "skill_4": 8.0}

const SLOT_INDEX := {"skill_2": 0, "skill_3": 1, "skill_4": 2}

func _process(delta: float) -> void:
	for k in cooldowns:
		if cooldowns[k] > 0:
			cooldowns[k] -= delta

func can_use(skill: String) -> bool:
	var sys := get_node_or_null("/root/SkillSystem")
	if sys and SLOT_INDEX.has(skill):
		return sys.can_use_skill(sys.get_current_class(), SLOT_INDEX[skill])
	return cooldowns.get(skill, 0) <= 0

func use(skill: String) -> void:
	var sys := get_node_or_null("/root/SkillSystem")
	if sys and SLOT_INDEX.has(skill):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			sys.use_skill(SLOT_INDEX[skill], players[0])
		return
	if max_cd.has(skill):
		cooldowns[skill] = max_cd[skill]
