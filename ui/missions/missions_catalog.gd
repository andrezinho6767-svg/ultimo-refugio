extends RefCounted
## Catálogo de missões a partir de DailyMissions, QuestManager e data/*.json.
## Mapa v99 ausente. Valores sem fonte ficam "—".

const MISSING := "—"


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func daily_missions(host: Node) -> Array:
	var dm := host.get_node_or_null("/root/DailyMissions") if host != null else null
	if dm != null and dm.get("missions") is Array:
		return dm.get("missions")
	return []


static func weekly_challenges(host: Node) -> Array:
	var dm := host.get_node_or_null("/root/DailyMissions") if host != null else null
	if dm != null and dm.get("weekly_challenges") is Array:
		return dm.get("weekly_challenges")
	return []


static func catalog_daily() -> Array:
	var quests: Variant = load_json("res://data/quests.json")
	if quests is Dictionary:
		var rows: Variant = (quests as Dictionary).get("diarias", [])
		return rows if rows is Array else []
	return []


static func catalog_story() -> Array:
	var quests: Variant = load_json("res://data/quests.json")
	if quests is Dictionary:
		var rows: Variant = (quests as Dictionary).get("permanentes", [])
		return rows if rows is Array else []
	return []


static func catalog_variants() -> Dictionary:
	var variants: Variant = load_json("res://data/quest_variants.json")
	return variants if variants is Dictionary else {}


static func tracker() -> Dictionary:
	var raw: Variant = load_json("res://data/quest_tracker.json")
	return raw if raw is Dictionary else {}


static func save_stats(host: Node) -> Dictionary:
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save != null and save.save_data.get("estatisticas", null) is Dictionary:
		return save.save_data["estatisticas"]
	return {}


static func quest_manager_state(host: Node) -> Dictionary:
	var qm := host.get_node_or_null("/root/Quests") if host != null else null
	if qm == null:
		return {"active": [], "completed": []}
	return {
		"active": qm.get("active") if qm.get("active") is Array else [],
		"completed": qm.get("completed") if qm.get("completed") is Array else [],
	}


static func _claimable_in(rows: Array) -> int:
	var n := 0
	for row in rows:
		if row is Dictionary and bool(row.get("concluida", false)) and not bool(row.get("coletada", false)):
			n += 1
	return n


static func claimable_daily(host: Node) -> int:
	return _claimable_in(daily_missions(host))


static func claimable_weekly(host: Node) -> int:
	return _claimable_in(weekly_challenges(host))


static func claimable_story(_host: Node) -> int:
	## Sem API de resgate para data/quests.json permanentes.
	return 0


static func claimable_count(host: Node) -> int:
	return claimable_daily(host) + claimable_weekly(host) + claimable_story(host)


static func reward_entries_daily(m: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"id": "ouro", "qtd": int(m.get("recompensa", 0)), "label": "ouro"})
	return out


static func reward_entries_weekly(w: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"id": "ouro", "qtd": int(w.get("ouro", 0)), "label": "ouro"})
	out.append({"id": "cristais", "qtd": int(w.get("cristais", 0)), "label": "cristais"})
	return out


static func reward_entries_catalog(q: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rec: Variant = q.get("recompensa", {})
	if rec is Dictionary:
		for key in (rec as Dictionary).keys():
			out.append({"id": str(key), "qtd": (rec as Dictionary)[key], "label": str(key)})
	elif rec != null and str(rec) != "":
		out.append({"id": "ouro", "qtd": rec, "label": str(rec)})
	if out.is_empty():
		out.append({"id": "", "qtd": MISSING, "label": MISSING})
	return out


static func format_reward_list(entries: Array) -> String:
	var parts: PackedStringArray = []
	for e in entries:
		if e is Dictionary:
			parts.append("+%s %s" % [str(e.get("qtd", MISSING)), str(e.get("label", MISSING))])
	return "  ".join(parts) if not parts.is_empty() else MISSING
