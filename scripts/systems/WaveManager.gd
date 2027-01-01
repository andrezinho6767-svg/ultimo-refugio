extends Node
# WaveManager — ondas progressivas com intervalo entre ondas, variedade de inimigos,
# chefes a cada 5 ondas e recompensa de conclusão de onda (uma vez por onda).

signal wave_started(wave: int)
signal wave_cleared(wave: int)
## Recompensa da onda concluída, para o popup entre ondas.
## reward: {"onda", "ouro", "xp", "itens": [nomes], "pocao": ""|"vida"|"mana", "chefe": bool}
signal wave_reward(reward: Dictionary)
signal affix_changed(affix: Dictionary)

const ENDLESS_AFFIXES := [
	{"id": "frenesi", "nome": "Frenesi", "desc": "Inimigos +20% vel. · +25% ouro", "hp": 1.0, "speed": 1.20, "dmg": 1.0, "gold": 1.25, "xp": 1.0, "extra_enemies": 0, "elite_bonus": 0.0},
	{"id": "couraca", "nome": "Couraça Arcana", "desc": "Inimigos +25% vida · +30% XP", "hp": 1.25, "speed": 1.0, "dmg": 1.0, "gold": 1.0, "xp": 1.30, "extra_enemies": 0, "elite_bonus": 0.0},
	{"id": "letal", "nome": "Golpe Letal", "desc": "Inimigos +20% dano · +20% ouro", "hp": 1.0, "speed": 1.0, "dmg": 1.20, "gold": 1.20, "xp": 1.10, "extra_enemies": 0, "elite_bonus": 0.0},
	{"id": "enxame", "nome": "Enxame", "desc": "+1 inimigo/onda · +25% XP", "hp": 0.95, "speed": 1.05, "dmg": 1.0, "gold": 1.10, "xp": 1.25, "extra_enemies": 1, "elite_bonus": 0.0},
	{"id": "riqueza", "nome": "Chuva de Ouro", "desc": "+50% ouro · inimigos +10% vida", "hp": 1.10, "speed": 1.0, "dmg": 1.0, "gold": 1.50, "xp": 1.10, "extra_enemies": 0, "elite_bonus": 0.0},
	{"id": "elite_implacavel", "nome": "Elite Implacável", "desc": "+20% chance de Elites · +40% ouro", "hp": 1.05, "speed": 1.0, "dmg": 1.05, "gold": 1.40, "xp": 1.20, "extra_enemies": 0, "elite_bonus": 0.20},
	{"id": "sangue_ardente", "nome": "Sangue Ardente", "desc": "Inimigos +25% dano · +35% XP", "hp": 0.92, "speed": 1.10, "dmg": 1.25, "gold": 1.15, "xp": 1.35, "extra_enemies": 0, "elite_bonus": 0.05},
	{"id": "bastiao_sombrio", "nome": "Bastião Sombrio", "desc": "Inimigos +30% vida · poção garantida", "hp": 1.30, "speed": 0.95, "dmg": 1.05, "gold": 1.25, "xp": 1.20, "extra_enemies": 0, "elite_bonus": 0.10, "guaranteed_potion": true},
]

const BETWEEN_WAVES := 2.0     # pausa entre limpar a onda e a próxima (s)
const MAX_ENEMIES := 12        # teto de inimigos comuns por onda
const BOSS_ADDS_FROM := 10     # a partir da onda 10, chefes vêm com acompanhantes
const BOSS_ADDS_MAX := 4

var wave: int = 1
var spawning: bool = true      # true antes da 1ª onda e durante o intervalo
var wave_active: bool = false
var _advancing: bool = false
var reward_gold: int = 0
var reward_items: Array = []
var _waves_json: Dictionary = {}
var active_affix: Dictionary = {}
var affix_history: Array[String] = []
var endless_cycle: int = 1


func _ready() -> void:
	add_to_group("wave_manager")
	_load_waves_json()
	if has_node("/root/GameFlow"):
		get_node("/root/GameFlow").begin_combat()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	start_wave()


func _load_waves_json() -> void:
	if not FileAccess.file_exists("res://data/waves.json"):
		return
	var f := FileAccess.open("res://data/waves.json", FileAccess.READ)
	if f == null:
		return
	var json := JSON.new()
	if json.parse(f.get_as_text()) == OK and json.data is Dictionary:
		_waves_json = json.data
	f.close()


func _wave_json_entry(w: int) -> Dictionary:
	var key := str(w)
	if _waves_json.has(key) and _waves_json[key] is Dictionary:
		return _waves_json[key]
	return {}


func is_boss_wave(w: int = -1) -> bool:
	var n := wave if w < 0 else w
	var je := _wave_json_entry(n)
	if je.has("boss"):
		return bool(je["boss"])
	if has_node("/root/Difficulty") and "boss_every" in get_node("/root/Difficulty"):
		var every := int(get_node("/root/Difficulty").boss_every)
		return every > 0 and n % every == 0
	return n % 5 == 0


## Quantidade de inimigos comuns da onda (sem contar o chefe).
func roll_endless_affix(w: int) -> Dictionary:
	var flow: Node = get_node_or_null("/root/GameFlow") if is_inside_tree() else null
	if flow == null and Engine.get_main_loop() is SceneTree:
		flow = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameFlow")
	if flow == null or not flow.endless_mode or w < 3:
		active_affix = {}
		return active_affix
	if w % 3 == 0 or active_affix.is_empty():
		var step_idx := maxi(0, int((w / 3) - 1))
		endless_cycle = int(step_idx / ENDLESS_AFFIXES.size()) + 1
		var idx := step_idx % ENDLESS_AFFIXES.size()
		active_affix = ENDLESS_AFFIXES[idx].duplicate(true)
		if endless_cycle > 1:
			var bonus_rew := 1.0 + 0.10 * float(endless_cycle - 1)
			var bonus_stat := 1.0 + 0.05 * float(endless_cycle - 1)
			active_affix["gold"] = float(active_affix.get("gold", 1.0)) * bonus_rew
			active_affix["xp"] = float(active_affix.get("xp", 1.0)) * bonus_rew
			active_affix["hp"] = float(active_affix.get("hp", 1.0)) * bonus_stat
			active_affix["dmg"] = float(active_affix.get("dmg", 1.0)) * bonus_stat
			active_affix["ciclo"] = endless_cycle
		var aid := str(active_affix["id"])
		if not affix_history.has(aid):
			affix_history.append(aid)
		affix_changed.emit(active_affix)
	return active_affix


func enemy_count(w: int) -> int:
	if is_boss_wave(w):
		if w < BOSS_ADDS_FROM:
			return 0
		return mini(BOSS_ADDS_MAX, 2 + int((w - BOSS_ADDS_FROM) / 10))
	var je := _wave_json_entry(w)
	if je.has("enemies"):
		return clampi(int(je["enemies"]), 1, MAX_ENEMIES)
	if w <= 2:
		return 3
	if w <= 4:
		return 4
	return mini(MAX_ENEMIES, 5 + int((w - 5) / 3))


## Entre ondas (intervalo ou antes da primeira): usado pelo WinCondition.
func is_between_waves() -> bool:
	return spawning or not wave_active


func start_wave() -> void:
	spawning = true
	roll_endless_affix(wave)
	if is_boss_wave() and has_node("/root/BossSpawner"):
		get_node("/root/BossSpawner").spawn_boss(wave)
	var extra_e := int(active_affix.get("extra_enemies", 0)) if not is_boss_wave() else 0
	var elites_spawned := 0
	for i in (enemy_count(wave) + extra_e):
		var want_elite := false
		if not is_boss_wave() and wave >= 3 and elites_spawned < 2:
			var flow_e := get_node_or_null("/root/GameFlow")
			var st_e := int(flow_e.current_stage()) if flow_e and flow_e.has_method("current_stage") else 1
			var base_ch := 0.30 if st_e >= 4 else (0.25 if st_e >= 3 else 0.18)
			var ch := base_ch + float(active_affix.get("elite_bonus", 0.0))
			if randf() < ch:
				want_elite = true
				elites_spawned += 1
		spawn_enemy(false, want_elite)
	spawning = false
	wave_active = true
	wave_started.emit(wave)
	if has_node("/root/GameFlow"):
		get_node("/root/GameFlow").report_wave_reached(wave)


## Escolhe o tipo da variedade. Ondas 1-3: só Zumbi (mais lento). Depois entram
## os outros tipos, com mais peso para os tipos já liberados.
func pick_variety(w: int) -> Dictionary:
	if not has_node("/root/EnemyVariety"):
		return {}
	var ev = get_node("/root/EnemyVariety")
	var types: Array = ev.get_enemy_types() if ev.has_method("get_enemy_types") else [ev.get_enemy_type(w)]
	if types.is_empty():
		return {}
	var unlocked := 1
	if w >= 9:
		unlocked = types.size()
	elif w >= 7:
		unlocked = mini(7, types.size())
	elif w >= 5:
		unlocked = mini(6, types.size())
	elif w >= 3:
		unlocked = mini(4, types.size())
	elif w >= 2:
		unlocked = mini(2, types.size())
	return types[randi() % unlocked]


func spawn_enemy(is_boss: bool, force_elite: bool = false) -> void:
	var enemy = CharacterBody3D.new()
	enemy.set_script(load("res://scripts/systems/Enemy.gd"))
	var angle = randf() * TAU
	var dist = randf_range(5, 10)
	enemy.position = Vector3(cos(angle) * dist, 0.5, sin(angle) * dist)
	var variety := {} if is_boss else pick_variety(wave)
	if not variety.is_empty() and enemy.has_method("apply_variety_type"):
		enemy.apply_variety_type(variety)
	if has_node("/root/Difficulty"):
		get_node("/root/Difficulty").apply_to_enemy(enemy, wave, is_boss, variety)
	var je := _wave_json_entry(wave)
	if not je.is_empty() and je.has("hp_mult") and "max_health" in enemy:
		var hm := clampf(float(je["hp_mult"]), 0.8, 1.35)
		enemy.max_health = roundf(float(enemy.max_health) * lerpf(1.0, hm, 0.25))
		enemy.health = enemy.max_health
	if not active_affix.is_empty():
		if "max_health" in enemy:
			enemy.max_health = roundf(float(enemy.max_health) * float(active_affix.get("hp", 1.0)))
			enemy.health = enemy.max_health
		if "speed" in enemy:
			enemy.speed = float(enemy.speed) * float(active_affix.get("speed", 1.0))
		if "attack_damage" in enemy:
			enemy.attack_damage = roundf(float(enemy.attack_damage) * float(active_affix.get("dmg", 1.0)))
	# Curva por fase: Fases 2–4 começam um pouco mais duras (+7% vida e dano por fase acima da 1)
	var flow_s := get_node_or_null("/root/GameFlow")
	if flow_s and not flow_s.endless_mode and flow_s.has_method("current_stage"):
		var stg := clampi(int(flow_s.current_stage()), 1, 4)
		var stage_mult := 1.0 + 0.07 * float(stg - 1)
		if "max_health" in enemy:
			enemy.max_health = maxf(1.0, roundf(float(enemy.max_health) * stage_mult))
			enemy.health = enemy.max_health
		if "damage" in enemy:
			enemy.damage = maxf(1.0, roundf(float(enemy.damage) * stage_mult))
	enemy.set_meta("wave", wave)
	enemy.set_meta("is_boss", is_boss)
	_anexar_inimigo(enemy)
	if force_elite and not is_boss and enemy.has_method("make_elite"):
		enemy.make_elite()


func _pai_spawn() -> Node:
	var arvore := get_tree()
	if arvore != null and arvore.current_scene != null:
		return arvore.current_scene
	if get_parent() != null:
		return get_parent()
	return self


func _anexar_inimigo(enemy: Node) -> void:
	var pai := _pai_spawn()
	if pai == null:
		pai = self
	# Combat.tscn aberto sozinho (ou --script) pode não ter current_scene.
	# add_child direto falha se o pai ainda estiver montando filhos.
	if pai.is_inside_tree():
		pai.add_child.call_deferred(enemy)
	else:
		pai.add_child(enemy)


func _process(_delta: float) -> void:
	if _advancing or not wave_active or spawning:
		return
	var alive = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			alive += 1
	if alive == 0:
		_advance_wave()


func _advance_wave() -> void:
	_advancing = true
	wave_active = false
	spawning = true
	var cleared := wave
	reward_gold = 0
	reward_items = []
	wave_cleared.emit(cleared)
	_recover_player()
	# Recompensa de conclusão da onda (uma vez). O loot por inimigo sai em Enemy.die().
	if has_node("/root/Loot") and has_node("/root/SaveManager"):
		var loot = get_node("/root/Loot")
		var drops: Array = loot.roll_wave_bonus(cleared, is_boss_wave(cleared)) if loot.has_method("roll_wave_bonus") else loot.roll_drops(cleared, is_boss_wave(cleared))
		var s = get_node("/root/SaveManager")
		var gold_ganho := 0
		var itens: Array = []
		for d in drops:
			if d.tipo == "ouro":
				var g_mult := float(active_affix.get("gold", 1.0)) if not active_affix.is_empty() else 1.0
				var g_val := maxi(1, int(roundf(float(d.quantidade) * g_mult)))
				s.save_data.ouro += g_val
				gold_ganho += g_val
			elif d.tipo == "item":
				if not s.save_data.has("inv"):
					s.save_data.inv = []
				s.save_data.inv.append(d.item)
				itens.append(str(d.item.get("nome", "Item")))
		s.store()
		reward_items = itens
		reward_gold = gold_ganho
		if gold_ganho > 0 and has_node("/root/DailyMissions"):
			get_node("/root/DailyMissions").report_gold(gold_ganho)
	var xp_mult := float(active_affix.get("xp", 1.0)) if not active_affix.is_empty() else 1.0
	var xp_ganho := maxi(1, int(roundf(float(5 + cleared * 2) * xp_mult)))
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("wave_clear")
	if has_node("/root/Progression"):
		get_node("/root/Progression").add_xp(xp_ganho)
	if has_node("/root/DailyMissions"):
		get_node("/root/DailyMissions").report_wave()
	# Poção garantida ao concluir onda de chefe; chance nas demais.
	var pocao := ""
	var boss := is_boss_wave(cleared)
	var reward_mats: Dictionary = {}
	if boss and has_node("/root/SaveManager"):
		# Baú do chefe: bônus extra de ouro e materiais de forja garantidos
		var s_b = get_node("/root/SaveManager")
		var chest_gold := 25 + cleared * 5
		s_b.save_data.ouro += chest_gold
		reward_gold += chest_gold
		if not (s_b.save_data.get("mat", null) is Dictionary):
			s_b.save_data["mat"] = {}
		s_b.save_data.mat["pedra"] = int(s_b.save_data.mat.get("pedra", 0)) + 2
		reward_mats["pedra"] = 2
		if cleared >= 10:
			s_b.save_data.mat["perola"] = int(s_b.save_data.mat.get("perola", 0)) + 1
			reward_mats["perola"] = 1
		s_b.store()
		if has_node("/root/DailyMissions"):
			get_node("/root/DailyMissions").report_gold(chest_gold)
	var is_milestone := false
	var flow_m := get_node_or_null("/root/GameFlow")
	if flow_m and flow_m.endless_mode and cleared % 5 == 0:
		is_milestone = true
		if has_node("/root/SaveManager"):
			var sm = get_node("/root/SaveManager")
			var m_gold := 50 + cleared * 10
			sm.save_data.ouro += m_gold
			reward_gold += m_gold
			sm.save_data.mat["perola"] = int(sm.save_data.mat.get("perola", 0)) + 1
			reward_mats["perola"] = int(reward_mats.get("perola", 0)) + 1
			if cleared >= 10:
				sm.save_data.mat["selo"] = int(sm.save_data.mat.get("selo", 0)) + 1
				reward_mats["selo"] = int(reward_mats.get("selo", 0)) + 1
			if cleared % 10 == 0:
				var m_cry := int(cleared / 10)
				sm.save_data["cristais"] = int(sm.save_data.get("cristais", 0)) + m_cry
				reward_mats["cristais"] = m_cry
			sm.store()
		if has_node("/root/Audio"):
			get_node("/root/Audio").play_sfx("milestone")
	var guar_pot := bool(active_affix.get("guaranteed_potion", false))
	if (boss or guar_pot or randf() < 0.25) and has_node("/root/Consumables"):
		var c = get_node("/root/Consumables")
		if c.has_method("add_potion"):
			pocao = "mana" if (not boss and randf() < 0.4) else "vida"
			c.add_potion(pocao)
			if has_node("/root/GameFlow"):
				get_node("/root/GameFlow").report_potion()
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		flow.report_wave_cleared(cleared)
	wave_reward.emit({
		"onda": cleared, "ouro": reward_gold, "xp": xp_ganho, "itens": reward_items,
		"pocao": pocao, "chefe": boss, "bau_chefe": boss, "materiais": reward_mats, "afixo": active_affix.duplicate(true), "marco": is_milestone,
	})
	# Vitória: chefe final da fase concluído -> tela de resultados (exceto Modo Infinito).
	if flow and not flow.endless_mode and cleared >= int(flow.victory_wave):
		_advancing = false
		var directors := get_tree().get_nodes_in_group("combat_director")
		if not directors.is_empty() and directors[0].has_method("finish"):
			directors[0].finish("vitoria")
			return
	wave += 1
	await get_tree().create_timer(BETWEEN_WAVES).timeout
	# A cena pode ter sido trocada durante o intervalo (derrota, pausa -> lobby).
	if not is_inside_tree() or get_tree() == null:
		return
	if flow and not flow.in_combat:
		return
	_advancing = false
	start_wave()

## Recuperação entre ondas: +25% da vida máxima e +20% da mana máxima.
func _recover_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p = players[0]
	if "health" in p and "max_health" in p and not ("is_dead" in p and p.is_dead):
		p.health = minf(p.max_health, p.health + p.max_health * 0.25)
	if has_node("/root/SkillSystem"):
		var sys = get_node("/root/SkillSystem")
		sys.restore_mana(sys.max_mana * 0.20)
