extends Node
# SaveComplete (autoload) — salvamento agregado opcional.
# Antes lia m.kills_today/waves_today/gold_today, campos que DailyMissions não tem
# (erro em tempo de execução se save_all() fosse chamado). Agora grava o estado
# real das missões quando disponível.

func save_all() -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager")
	if has_node("/root/Progression"):
		var p = get_node("/root/Progression")
		s.save_data.level = p.level
		s.save_data.xp = p.xp
	if has_node("/root/DailyMissions"):
		var m = get_node("/root/DailyMissions")
		var resumo := {}
		if "missions" in m:
			for missao in m.missions:
				if missao is Dictionary:
					resumo[str(missao.get("tipo", "?"))] = int(missao.get("progresso", 0))
		s.save_data.missions = resumo
	s.store()

func load_all() -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager")
	if s.save_data.has("level") and has_node("/root/Progression"):
		get_node("/root/Progression").level = s.save_data.level
		get_node("/root/Progression").xp = s.save_data.get("xp", 0)
