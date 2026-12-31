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
	
	var slots = ["arma", "armadura", "capacete", "botas", "anel", "colar"]
	var slot = slots.pick_random()
	var base_stat = 3 + wave
	var item := {
		"nome": "%s %s" % [rarity.capitalize(), slot.capitalize()],
		"slot": slot,
		"raridade": rarity,
		"stats": {"atk": base_stat if slot in ["arma", "anel"] else 0, "def": base_stat if slot in ["armadura", "capacete", "botas"] else 0},
		"stats_base": {},
		"forge": 0,
		"plus": 0,
		"sockets": 0,
		"gems": [],
	}
	item["stats_base"] = (item["stats"] as Dictionary).duplicate(true)
	var forge := get_node_or_null("/root/ForgeSys")
	if forge != null and forge.has_method("normalize_item"):
		return forge.normalize_item(item)
	return item
