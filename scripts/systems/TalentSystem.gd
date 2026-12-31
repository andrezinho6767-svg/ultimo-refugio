extends Node
# Talents (autoload) — árvore de talentos por classe (4 talentos por classe, até nível 3 cada).
# 1 ponto de talento por nível do jogador. Salvo em save_data["talentos"].

signal talents_changed

const MAX_RANK := 3

const TREES := {
	"warrior": [
		{"id": "vigor", "nome": "Vigor do Bastião", "desc": "+8% vida máxima por ponto", "stat": "vida_pct", "per_rank": 0.08},
		{"id": "couraca", "nome": "Couraça Firme", "desc": "+4% defesa por ponto", "stat": "def_flat", "per_rank": 0.04},
		{"id": "golpe_pesado", "nome": "Golpe Pesado", "desc": "+6% ataque por ponto", "stat": "atk_pct", "per_rank": 0.06},
		{"id": "firmeza", "nome": "Firmeza", "desc": "-8% recarga das habilidades por ponto", "stat": "cd_red", "per_rank": 0.08},
	],
	"trojan": [
		{"id": "furia_sangue", "nome": "Fúria de Combate", "desc": "+8% ataque por ponto", "stat": "atk_pct", "per_rank": 0.08},
		{"id": "gume_letal", "nome": "Gume Letal", "desc": "+4% crítico por ponto", "stat": "crit_flat", "per_rank": 0.04},
		{"id": "impeto", "nome": "Ímpeto", "desc": "+6% velocidade por ponto", "stat": "vel_pct", "per_rank": 0.06},
		{"id": "resiliencia", "nome": "Resiliência", "desc": "+6% vida máxima por ponto", "stat": "vida_pct", "per_rank": 0.06},
	],
	"archer": [
		{"id": "olho_aguia", "nome": "Olho de Águia", "desc": "+5% crítico por ponto", "stat": "crit_flat", "per_rank": 0.05},
		{"id": "passo_leve", "nome": "Passo Leve", "desc": "+7% velocidade por ponto", "stat": "vel_pct", "per_rank": 0.07},
		{"id": "flecha_precisa", "nome": "Flecha Precisa", "desc": "+7% ataque por ponto", "stat": "atk_pct", "per_rank": 0.07},
		{"id": "esquiva_agil", "nome": "Esquiva Ágil", "desc": "-0.3s recarga da esquiva por ponto", "stat": "dodge_cd", "per_rank": 0.3},
	],
	"ninja": [
		{"id": "sombra_letal", "nome": "Sombra Letal", "desc": "+6% crítico por ponto", "stat": "crit_flat", "per_rank": 0.06},
		{"id": "lamina_rapida", "nome": "Lâmina Rápida", "desc": "+7% ataque por ponto", "stat": "atk_pct", "per_rank": 0.07},
		{"id": "vento_sombrio", "nome": "Vento Sombrio", "desc": "+8% velocidade por ponto", "stat": "vel_pct", "per_rank": 0.08},
		{"id": "fuga_sombria", "nome": "Fuga Sombria", "desc": "-0.35s recarga da esquiva por ponto", "stat": "dodge_cd", "per_rank": 0.35},
	],
	"taoist": [
		{"id": "fonte_mana", "nome": "Fonte Espiritual", "desc": "+18 mana máxima por ponto", "stat": "mana_max", "per_rank": 18.0},
		{"id": "fluxo_arcano", "nome": "Fluxo Arcano", "desc": "-9% recarga das habilidades por ponto", "stat": "cd_red", "per_rank": 0.09},
		{"id": "bencao", "nome": "Bênção Protetora", "desc": "+7% vida máxima por ponto", "stat": "vida_pct", "per_rank": 0.07},
		{"id": "poder_celeste", "nome": "Poder Celeste", "desc": "+7% ataque por ponto", "stat": "atk_pct", "per_rank": 0.07},
	],
}


func current_class() -> String:
	var s := get_node_or_null("/root/SaveManager")
	if s:
		var c := str(s.save_data.get("classe", "warrior")).to_lower()
		if TREES.has(c):
			return c
	return "warrior"


func get_tree_for(hero_class: String = "") -> Array:
	var c := hero_class if hero_class != "" else current_class()
	return TREES.get(c, TREES["warrior"])


func get_rank(talent_id: String, hero_class: String = "") -> int:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return 0
	var c := hero_class if hero_class != "" else current_class()
	var all = s.save_data.get("talentos", {})
	if all is Dictionary and all.has(c) and all[c] is Dictionary:
		return clampi(int(all[c].get(talent_id, 0)), 0, MAX_RANK)
	return 0


func total_points() -> int:
	var p := get_node_or_null("/root/Progression")
	if p and "level" in p:
		return maxi(1, int(p.level))
	var s := get_node_or_null("/root/SaveManager")
	return maxi(1, int(s.save_data.get("nivel", 1))) if s else 1


func spent_points(hero_class: String = "") -> int:
	var c := hero_class if hero_class != "" else current_class()
	var sum := 0
	for t in get_tree_for(c):
		sum += get_rank(t.id, c)
	return sum


func available_points(hero_class: String = "") -> int:
	return maxi(0, total_points() - spent_points(hero_class))


func invest(talent_id: String, hero_class: String = "") -> bool:
	var c := hero_class if hero_class != "" else current_class()
	if available_points(c) <= 0:
		return false
	var cur := get_rank(talent_id, c)
	if cur >= MAX_RANK:
		return false
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return false
	if not (s.save_data.get("talentos", null) is Dictionary):
		s.save_data["talentos"] = {}
	if not (s.save_data["talentos"].get(c, null) is Dictionary):
		s.save_data["talentos"][c] = {}
	s.save_data["talentos"][c][talent_id] = cur + 1
	s.store()
	talents_changed.emit()
	return true


func reset_class(hero_class: String = "") -> void:
	var c := hero_class if hero_class != "" else current_class()
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	if s.save_data.get("talentos", null) is Dictionary:
		s.save_data["talentos"][c] = {}
		s.store()
	talents_changed.emit()


func get_bonuses(hero_class: String = "") -> Dictionary:
	var c := hero_class if hero_class != "" else current_class()
	var out := {"vida_pct": 0.0, "atk_pct": 0.0, "def_flat": 0.0, "crit_flat": 0.0, "vel_pct": 0.0, "mana_max": 0.0, "cd_red": 0.0, "dodge_cd": 0.0}
	for t in get_tree_for(c):
		var r := get_rank(t.id, c)
		if r > 0:
			var st := str(t.stat)
			out[st] = float(out.get(st, 0.0)) + float(t.per_rank) * r
	return out


func apply_to_player(player: Node) -> void:
	if not is_instance_valid(player):
		return
	var c := str(player.classe).to_lower() if "classe" in player else current_class()
	var b := get_bonuses(c)
	if "max_health" in player and b.vida_pct > 0.0:
		player.max_health = roundf(player.max_health * (1.0 + b.vida_pct))
		player.health = player.max_health
	if "atk" in player and b.atk_pct > 0.0:
		player.atk *= (1.0 + b.atk_pct)
	if "defense" in player and b.def_flat > 0.0:
		player.defense = clampf(player.defense + b.def_flat, 0.0, 0.7)
	if "crit_chance" in player and b.crit_flat > 0.0:
		player.crit_chance = clampf(player.crit_chance + b.crit_flat, 0.0, 0.85)
	if "speed" in player and b.vel_pct > 0.0:
		player.speed *= (1.0 + b.vel_pct)
	if "dodge_cd_bonus" in player:
		player.dodge_cd_bonus = b.dodge_cd
	var sys := get_node_or_null("/root/SkillSystem")
	if sys and b.mana_max > 0.0:
		sys.max_mana += b.mana_max
		sys.mana = sys.max_mana
	var combat_script := load("res://scripts/systems/CombatSys.gd")
	if combat_script != null:
		var combat = combat_script.atual(player)
		if combat != null and combat.has_method("recalcular_stats"):
			combat.recalcular_stats()
			if combat.mana != null:
				combat.mana.max_mana = float(combat.stats_jogador.get("mana_max", combat.mana.max_mana))
				combat.mana.mana = combat.mana.max_mana
				if sys:
					sys.max_mana = combat.mana.max_mana
					sys.mana = combat.mana.mana
