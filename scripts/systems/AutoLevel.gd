extends Node

# Atualiza nível automaticamente baseado no XP

func _process(_delta: float) -> void:
	if not has_node("/root/SaveManager"):
		return
	var save = get_node("/root/SaveManager")
	var new_level = save.get_level()
	if new_level > save.save_data.get("nivel", 1):
		save.save_data.nivel = new_level
		save.store()
