extends Node

func claim() -> String:
	if not has_node("/root/SaveManager"):
		return "Erro no save"
	var save = get_node("/root/SaveManager")
	var today = Time.get_date_string_from_system()
	if save.save_data.get("last_daily", "") == today:
		return "Já coletou hoje"
	save.save_data.last_daily = today
	save.save_data.ouro += 200
	save.save_data.cristais = save.save_data.get("cristais", 0) + 10
	save.store()
	return "Coletado! +200 ouro +10 cristais"
