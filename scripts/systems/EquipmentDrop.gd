extends Node

func roll_equipment(wave: int) -> Dictionary:
	var rarity = "comum"
	var roll = randf()
	if roll > 0.95:
		rarity = "lendario"
	elif roll > 0.85:
		rarity = "epico"
	elif roll > 0.7:
		rarity = "raro"
	elif roll > 0.5:
		rarity = "incomum"
	
	var slots = ["arma", "armadura", "elmo", "botas", "anel", "colar"]
	var slot = slots.pick_random()
	var base_stat = 3 + wave
	if rarity == "lendario":
		base_stat *= 3
	elif rarity == "epico":
		base_stat *= 2
	elif rarity == "raro":
		base_stat = int(base_stat * 1.5)
	
	return {
		"nome": "%s %s" % [rarity.capitalize(), slot.capitalize()],
		"slot": slot,
		"raridade": rarity,
		"stats": {"atk": base_stat if slot in ["arma", "anel"] else 0, "def": base_stat if slot in ["armadura", "elmo", "botas"] else 0},
		"forge": 0
	}
