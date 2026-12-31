extends Node

var finished: bool = false

func _process(_delta: float) -> void:
	if finished:
		return
	var alive = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			alive += 1
	# Com WaveManager, o combate é por ondas infinitas: não encerrar no intervalo entre ondas
	# (quando não há inimigos vivos). Sem WaveManager, mantém o comportamento antigo.
	if not get_tree().get_nodes_in_group("wave_manager").is_empty():
		return
	if alive == 0 and get_tree().get_nodes_in_group("player").size() > 0:
		finished = true
		if has_node("/root/Rewards"):
			get_node("/root/Rewards").give_victory()
		else:
			if has_node("/root/SaveManager"):
				var s = get_node("/root/SaveManager")
				s.save_data.ouro += 50
				s.save_data.xp += 40
				s.store()
		await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return
		get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")
