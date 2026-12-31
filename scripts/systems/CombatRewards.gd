extends Node

# Recompensas melhores ao vencer

func give_victory() -> void:
	if not has_node("/root/SaveManager"):
		return
	var save = get_node("/root/SaveManager")
	var nivel = save.save_data.get("nivel", 1)
	save.save_data.ouro += 40 + nivel * 5
	save.save_data.xp += 35 + nivel * 4
	# Chance de drop
	if randf() < 0.4:
		var item = {
			"nome": "Item de Drop",
			"slot": ["anel", "colar", "pulseira"].pick_random(),
			"stats": {"atk": 2 + nivel},
			"forge": 0,
			"qualidade": "comum"
		}
		if not save.save_data.has("inv"):
			save.save_data.inv = []
		save.save_data.inv.append(item)
	save.store()
