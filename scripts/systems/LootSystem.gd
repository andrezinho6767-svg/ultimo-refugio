extends Node

func roll_drops(wave: int, is_boss: bool = false, is_elite: bool = false) -> Array:
	var drops = []
	var gold_base = randi_range(4, 10) * (1 + wave / 4)
	if is_elite:
		gold_base *= 2
	if is_boss:
		gold_base *= 4
	drops.append({"tipo": "ouro", "quantidade": gold_base})
	
	var equip_chance = 0.08 + (wave * 0.004)
	if is_elite:
		equip_chance *= 2.0
	if is_boss:
		equip_chance = 1.0
	
	if randf() < equip_chance:
		var slots = ["arma", "armadura", "capacete", "anel", "botas"]
		var raridades = ["comum", "incomum", "raro", "epico"]
		var raridade = raridades[mini(wave / 8, raridades.size() - 1)]
		if is_boss and randf() < 0.3:
			raridade = "epico"
		var item = {
			"nome": "Equipamento %s" % raridade.capitalize(),
			"slot": slots.pick_random(),
			"stats": {"atk": 2 + wave, "def": 1 + wave / 2},
			"forge": 0,
			"raridade": raridade
		}
		drops.append({"tipo": "item", "item": item})
	
	# XP
	drops.append({"tipo": "xp", "quantidade": 5 + wave * 2})
	return drops


# ---------------------------------------------------------------- balanceamento
# Loot dividido em duas partes, cada uma entregue uma única vez:
#   - por morte de inimigo (Enemy.die, qualquer causa): roll_kill_drops()
#   - por conclusão de onda (WaveManager, uma vez por onda):  roll_wave_bonus()
# roll_drops() continua existindo para compatibilidade.

func roll_kill_drops(wave: int, is_boss: bool = false) -> Array:
	var drops: Array = []
	var gold := randi_range(1, 3) + int(wave / 3)
	if is_boss:
		gold = randi_range(15, 25) + wave * 2
	drops.append({"tipo": "ouro", "quantidade": gold})
	var equip_chance := 0.03 + wave * 0.002
	if is_boss:
		equip_chance = 1.0
	if randf() < equip_chance:
		drops.append({"tipo": "item", "item": _roll_equipment(wave, is_boss)})
	return drops


func roll_wave_bonus(wave: int, is_boss: bool = false) -> Array:
	var drops: Array = []
	var gold := 3 + wave
	if is_boss:
		gold *= 3
	drops.append({"tipo": "ouro", "quantidade": gold})
	var equip_chance := 0.06 + wave * 0.003
	if is_boss:
		equip_chance = 0.5
	if randf() < equip_chance:
		drops.append({"tipo": "item", "item": _roll_equipment(wave, is_boss)})
	return drops


func _roll_equipment(wave: int, is_boss: bool) -> Dictionary:
	var slots := ["arma", "armadura", "capacete", "anel", "botas"]
	var slot_names := {"arma": "Lâmina", "armadura": "Couraça", "capacete": "Elmo", "anel": "Anel", "botas": "Botas"}
	var raridades := ["comum", "incomum", "raro", "epico", "lendario"]
	var r_idx := mini(int(wave / 6), 3)
	if is_boss and wave >= 15 and randf() < 0.25:
		r_idx = 4
	elif is_boss and randf() < 0.35:
		r_idx = maxi(r_idx, 3)
	var raridade: String = raridades[r_idx]
	var slot: String = slots.pick_random()
	var mult := 1.0 + float(r_idx) * 0.28
	var stats := {
		"atk": maxi(2, int(roundf((2 + wave) * mult))),
		"def": maxi(1, int(roundf((1 + int(wave / 2)) * mult))),
	}
	if r_idx >= 2:
		stats["crit"] = (r_idx - 1) * 3
	return {
		"nome": "%s %s" % [str(slot_names.get(slot, "Equipamento")), raridade.capitalize()],
		"slot": slot,
		"stats": stats,
		"forge": 0,
		"raridade": raridade
	}
