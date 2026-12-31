extends Control

func _ready() -> void:
	visible = false
func _process(_delta: float) -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p = players[0]
	var txt = "ATK: %d\nVEL: %.1f\nVIDA: %d/%d" % [
		int(p.atk) if "atk" in p else 0,
		p.speed if "speed" in p else 0,
		int(p.health) if "health" in p else 0,
		int(p.max_health) if "max_health" in p else 0
	]
	if has_node("Label"):
		$Label.text = txt
