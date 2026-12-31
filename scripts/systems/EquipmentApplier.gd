extends Node

func _ready() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	apply_to_player()

func apply_to_player() -> void:
	if not is_inside_tree():
		return
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player = players[0]
	if not has_node("/root/EquipSys"):
		return
	var stats = get_node("/root/EquipSys").get_total_stats()
	if "atk" in player:
		player.atk += stats.get("atk", 0)
	if "max_health" in player:
		player.max_health += stats.get("vida", 0)
		player.health = player.max_health
	if "speed" in player:
		player.speed += stats.get("vel", 0) * 0.1
	# DEF do equipamento: redução de dano de 1% por ponto, somada à passiva (teto 60%)
	if "defense" in player:
		player.defense = clampf(player.defense + float(stats.get("def", 0)) * 0.01, 0.0, 0.6)
	# CRIT do equipamento: +1% por ponto, somado à classe/passiva (teto 75%)
	if "crit_chance" in player:
		player.crit_chance = clampf(player.crit_chance + float(stats.get("crit", 0)) * 0.01, 0.0, 0.75)
	var combat_script := load("res://scripts/systems/CombatSys.gd")
	if combat_script != null and player.has_method("get_tree"):
		var combat = combat_script.atual(player)
		if combat == null:
			combat = combat_script.garantir(player)
		if combat != null and combat.has_method("vincular_jogador"):
			combat.vincular_jogador(player)
