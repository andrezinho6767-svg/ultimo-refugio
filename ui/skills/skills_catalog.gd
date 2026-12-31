extends RefCounted
## Estado de habilidades: mapa v99 §1.2 + leitura de save/Progression.
## Não grava save. Upgrade real exige API inexistente.

const V99 := preload("res://ui/skills/skills_v99.gd")
const MISSING := "—"

## Níveis de preview da sessão (não persistidos).
static var preview_levels: Dictionary = {}


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func class_ids() -> PackedStringArray:
	return V99.class_ids()


static func class_label(class_id: String) -> String:
	return V99.class_label(class_id)


static func current_class(host: Node) -> String:
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save != null:
		var key := str(save.save_data.get("classe", "warrior")).to_lower()
		if class_ids().has(key):
			return key
	return "warrior"


static func account_level(host: Node) -> int:
	var prog := host.get_node_or_null("/root/Progression") if host != null else null
	if prog != null and "level" in prog:
		return maxi(1, int(prog.level))
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save != null:
		return maxi(1, int(save.save_data.get("nivel", 1)))
	return 1


static func _level_key(class_id: String, index: int) -> String:
	return "%s:%d" % [class_id, index]


static func skill_level(class_id: String, index: int) -> int:
	var key := _level_key(class_id, index)
	if preview_levels.has(key):
		return clampi(int(preview_levels[key]), V99.MIN_LEVEL, V99.MAX_LEVEL)
	return V99.MIN_LEVEL


static func sum_all_skill_levels() -> int:
	var total := 0
	for class_id in class_ids():
		for i in V99.SLOT_COUNT:
			total += skill_level(class_id, i)
	return total


static func skill_points(host: Node) -> int:
	return account_level(host) + V99.POINTS_BASE - sum_all_skill_levels()


static func skill_points_text(host: Node) -> String:
	return str(skill_points(host))


static func upgrade_api_available(host: Node) -> bool:
	var sys := host.get_node_or_null("/root/SkillSystem") if host != null else null
	if sys == null:
		return false
	return sys.has_method("upgrade") or sys.has_method("upgrade_skill") or sys.has_method("invest_skill")


static func can_upgrade(host: Node, class_id: String, index: int) -> bool:
	if skill_level(class_id, index) >= V99.MAX_LEVEL:
		return false
	return skill_points(host) >= V99.POINT_COST


static func preview_upgrade(host: Node, class_id: String, index: int) -> Dictionary:
	## Sem API: sobe só o preview da sessão. Save intacto.
	if not can_upgrade(host, class_id, index):
		return {"ok": false, "msg": "Sem pontos ou nível máximo."}
	var key := _level_key(class_id, index)
	preview_levels[key] = skill_level(class_id, index) + 1
	return {
		"ok": true,
		"msg": "TODO: sem API SkillSystem.upgrade. Preview local, save intacto.",
		"nivel": skill_level(class_id, index),
	}


static func catalog_skills(class_id: String) -> Array[Dictionary]:
	var names := V99.skill_names(class_id)
	var out: Array[Dictionary] = []
	for i in V99.SLOT_COUNT:
		var nivel := skill_level(class_id, i)
		out.append({
			"index": i,
			"nome": names[i],
			"tipo": V99.type_name(i),
			"energia": V99.energy_of(i),
			"cooldown": V99.cooldown_of(i),
			"nivel": nivel,
			"efeito_atual": V99.effect_at(class_id, i, nivel),
			"efeito_proximo": V99.effect_at(class_id, i, nivel + 1) if nivel < V99.MAX_LEVEL else MISSING,
			"custo": str(V99.POINT_COST),
		})
	return out


static func tooltip_for(class_id: String, index: int) -> String:
	return V99.tooltip_for(class_id, index, skill_level(class_id, index))


static func upgrade_label(level: int) -> String:
	return V99.upgrade_label(level)


static func json_skill_names(class_id: String) -> PackedStringArray:
	var table: Variant = load_json("res://data/skills.json")
	var out: PackedStringArray = []
	if table is Dictionary and (table as Dictionary).get(class_id) is Dictionary:
		for n in (table as Dictionary)[class_id].get("habilidades", []):
			out.append(str(n))
	return out


static func json_has_class(class_id: String) -> bool:
	var table: Variant = load_json("res://data/classes.json")
	return table is Dictionary and (table as Dictionary).has(class_id)


static func reset_preview() -> void:
	preview_levels.clear()
