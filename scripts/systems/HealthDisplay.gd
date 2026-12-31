extends ProgressBar

func _process(_delta: float) -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p = players[0]
	if "health" in p and "max_health" in p:
		max_value = p.max_health
		value = p.health
