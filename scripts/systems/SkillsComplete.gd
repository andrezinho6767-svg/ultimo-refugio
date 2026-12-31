extends Node
# SkillsComplete (autoload legado) — encaminha para o SkillSystem (fonte única das
# habilidades das 5 classes). A tabela local antiga só tinha warrior/archer e ids
# diferentes dos nomes do SkillSystem; fica apenas como referência.

var cooldowns: Dictionary = {}

const SKILLS = {
	"warrior": [
		{"id": "slash", "cd": 6.0, "type": "aoe"},
		{"id": "charge", "cd": 10.0, "type": "dash"},
		{"id": "roar", "cd": 15.0, "type": "buff"}
	],
	"archer": [
		{"id": "multishot", "cd": 7.0, "type": "aoe"},
		{"id": "trap", "cd": 12.0, "type": "control"},
		{"id": "focus", "cd": 10.0, "type": "buff"}
	]
}


func use_skill(hero_class: String, index: int, player: Node) -> void:
	var sys := get_node_or_null("/root/SkillSystem")
	if sys:
		var p := player
		if not is_instance_valid(p):
			var players := get_tree().get_nodes_in_group("player")
			if players.is_empty():
				return
			p = players[0]
		sys.use_skill(index, p)
		return
	if not SKILLS.has(hero_class):
		return
	var skill = SKILLS[hero_class][index]
	var key = hero_class + str(index)
	if cooldowns.get(key, 0) > 0:
		return
	cooldowns[key] = skill.cd
	print("Usou ", skill.id)


func _process(delta: float) -> void:
	for k in cooldowns:
		if cooldowns[k] > 0:
			cooldowns[k] -= delta
