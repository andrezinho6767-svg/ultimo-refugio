extends Node
const _VisualBridge := preload("res://scripts/systems/VisualBridge.gd")
# SkillSystem (autoload) — habilidades das 5 classes ligadas ao combate.
# Teclas (README): 1 = ataque básico, 2/3/4 = habilidades da classe (índices 0/1/2).
# Fluxo: PlayerController -> use_skill(index, player) -> valida mana/recarga/alvo
#        -> aplica efeito (dano via Combat/Enemy.take_damage, cura, buffs, controle)
#        -> emite sinais para a SkillBar / HUD.

signal skill_used(skill_name: String)
signal skill_cast(hero_class: String, index: int, skill: Dictionary)
signal skill_failed(index: int, reason: String)
signal mana_changed(mana: float, max_mana: float)
signal skills_changed(hero_class: String)

const BASIC_ATTACK_COOLDOWN := 0.45

# Campos extras por habilidade:
#   tipo: aoe | alvo | multi | dash | recuo | cura | buff | escudo | veneno | controle
#   mult: multiplicador sobre player.atk | alcance: raio/distância em metros
#   golpes: nº de acertos (multi) | stun: segundos parado | duracao: duração do efeito
#   valor: intensidade do buff/escudo | dot: dano por segundo (veneno)
# Balanceamento (ver CHANGELOG_balanceamento.md). "mult" = multiplicador sobre player.atk.
# Referência de dano por uso, com o atk base da classe (combo/crítico à parte):
#   warrior tank | trojan bruiser de área | archer à distância | ninja burst/assassino | taoist suporte
const SKILLS = {
	"warrior": [
		{"id": "golpe_escudo", "nome": "Golpe de Escudo", "cooldown": 6.0, "mana": 14,
			"tipo": "aoe", "mult": 1.5, "alcance": 3.0, "stun": 1.2},
		{"id": "muralha", "nome": "Muralha", "cooldown": 16.0, "mana": 25,
			"tipo": "buff", "buff": "defesa", "valor": 0.5, "duracao": 6.0},
		{"id": "provocar", "nome": "Provocar", "cooldown": 14.0, "mana": 18,
			"tipo": "controle", "mult": 0.6, "alcance": 8.0, "stun": 2.5},
	],
	"trojan": [
		{"id": "redemoinho", "nome": "Redemoinho", "cooldown": 7.0, "mana": 18,
			"tipo": "aoe", "mult": 1.8, "alcance": 3.8},
		{"id": "furia_laminas", "nome": "Fúria das Lâminas", "cooldown": 18.0, "mana": 32,
			"tipo": "buff", "buff": "ataque", "valor": 0.4, "duracao": 8.0, "mult": 2.2, "alcance": 3.2},
		{"id": "investida", "nome": "Investida", "cooldown": 7.0, "mana": 14,
			"tipo": "dash", "mult": 2.0, "alcance": 2.5, "distancia": 6.0},
	],
	"archer": [
		{"id": "tiro_triplo", "nome": "Tiro Triplo", "cooldown": 5.0, "mana": 12,
			"tipo": "multi", "mult": 0.8, "golpes": 3, "alcance": 14.0},
		{"id": "chuva_flechas", "nome": "Chuva de Flechas", "cooldown": 12.0, "mana": 24,
			"tipo": "aoe", "mult": 1.6, "alcance": 5.0, "no_alvo": true, "raio_busca": 14.0},
		{"id": "recuo_agil", "nome": "Recuo Ágil", "cooldown": 9.0, "mana": 14,
			"tipo": "recuo", "mult": 0.8, "alcance": 4.0, "distancia": 4.0},
	],
	"ninja": [
		{"id": "passo_sombrio", "nome": "Passo Sombrio", "cooldown": 6.0, "mana": 12,
			"tipo": "dash", "mult": 1.7, "alcance": 2.5, "distancia": 5.0},
		{"id": "lamina_venenosa", "nome": "Lâmina Venenosa", "cooldown": 9.0, "mana": 18,
			"tipo": "veneno", "mult": 1.2, "alcance": 3.0, "dot": 0.4, "duracao": 5.0},
		{"id": "execucao", "nome": "Execução", "cooldown": 11.0, "mana": 26,
			"tipo": "alvo", "mult": 2.6, "alcance": 3.5, "exec_limite": 0.35, "exec_mult": 2.0},
	],
	"taoist": [
		{"id": "cura_espiritual", "nome": "Cura Espiritual", "cooldown": 10.0, "mana": 24,
			"tipo": "cura", "valor": 0.3},
		{"id": "trovao_celestial", "nome": "Trovão Celestial", "cooldown": 6.0, "mana": 16,
			"tipo": "alvo", "mult": 1.8, "alcance": 10.0, "raio": 3.0, "stun": 0.6},
		{"id": "escudo_espiritual", "nome": "Escudo Espiritual", "cooldown": 18.0, "mana": 30,
			"tipo": "escudo", "valor": 0.35, "duracao": 8.0},
	],
	# Monge, mapa 1.2. Combate legado continua com 3 índices; a barra de 4 slots é o gancho 11.
	"monk": [
		{"id": "palma_do_vazio", "nome": "Palma do Vazio", "cooldown": 6.0, "mana": 35,
			"tipo": "aoe", "mult": 3.0, "alcance": 3.2},
		{"id": "sino_dourado", "nome": "Sino Dourado", "cooldown": 12.0, "mana": 30,
			"tipo": "buff", "buff": "defesa", "valor": 0.6, "duracao": 3.0},
		{"id": "salto_da_garca", "nome": "Salto da Garça", "cooldown": 4.0, "mana": 20,
			"tipo": "dash", "mult": 1.2, "alcance": 2.5, "distancia": 4.0},
	],
}

# Mana por classe: [máximo, regeneração por segundo].
const CLASS_MANA = {
	"warrior": [110.0, 4.5],
	"trojan": [100.0, 6.0],
	"archer": [100.0, 5.0],
	"ninja": [100.0, 5.5],
	"taoist": [130.0, 5.0],
	"monk": [100.0, 5.5],
}

# Alcance do ataque básico (tecla 1) por classe, em metros.
const CLASS_FX_COLOR := {
	"warrior": Color(1.0, 0.82, 0.32),
	"trojan": Color(1.0, 0.35, 0.28),
	"archer": Color(0.45, 0.95, 0.55),
	"ninja": Color(0.78, 0.42, 1.0),
	"taoist": Color(0.38, 0.88, 1.0),
	"monk": Color(0.79, 0.47, 0.17),
}

const BASIC_RANGE = {
	"warrior": 2.8,
	"trojan": 2.8,
	"archer": 12.0,
	"ninja": 2.6,
	"taoist": 7.0,
	"monk": 2.6,
}

var cooldowns: Dictionary = {}      # nome da habilidade -> segundos restantes
var mana: float = 100.0
var max_mana: float = 100.0
var mana_regen: float = 4.0
var basic_cooldown: float = 0.0
var current_class: String = ""


func _ready() -> void:
	current_class = get_current_class()
	_apply_class_mana(current_class)


func _process(delta: float) -> void:
	var before := mana
	mana = min(mana + mana_regen * delta, max_mana)
	if not is_equal_approx(before, mana):
		mana_changed.emit(mana, max_mana)
	for skill in cooldowns:
		if cooldowns[skill] > 0.0:
			cooldowns[skill] = max(0.0, cooldowns[skill] - delta)
	if basic_cooldown > 0.0:
		basic_cooldown = max(0.0, basic_cooldown - delta)
	var c := get_current_class()
	if c != current_class:
		current_class = c
		_apply_class_mana(c)
		mana = max_mana
		mana_changed.emit(mana, max_mana)
		skills_changed.emit(c)


# ---------------------------------------------------------------- consultas

func get_current_class() -> String:
	if has_node("/root/SaveManager"):
		var c = get_node("/root/SaveManager").save_data.get("classe", "warrior")
		if c is String and SKILLS.has(c.to_lower()):
			return c.to_lower()
	return "warrior"


func get_skills(hero_class: String) -> Array:
	return SKILLS.get(hero_class.to_lower(), [])


func get_skill(hero_class: String, index: int) -> Dictionary:
	var skills := get_skills(hero_class)
	if index < 0 or index >= skills.size():
		return {}
	return skills[index]


func get_cooldown(hero_class: String, index: int) -> float:
	var skill := get_skill(hero_class, index)
	if skill.is_empty():
		return 0.0
	return max(0.0, float(cooldowns.get(skill.nome, 0.0)))


func get_cooldown_ratio(hero_class: String, index: int) -> float:
	var skill := get_skill(hero_class, index)
	if skill.is_empty():
		return 0.0
	var total := float(skill.get("cooldown", 1.0))
	if total <= 0.0:
		return 0.0
	return clampf(get_cooldown(hero_class, index) / total, 0.0, 1.0)


func can_use_skill(hero_class: String, index: int) -> bool:
	var skill := get_skill(hero_class, index)
	if skill.is_empty():
		return false
	return get_cooldown(hero_class, index) <= 0.0 and mana >= float(skill.get("mana", 0))


func restore_mana(amount: float) -> void:
	mana = clampf(mana + amount, 0.0, max_mana)
	mana_changed.emit(mana, max_mana)


func _apply_class_mana(hero_class: String) -> void:
	var m: Array = CLASS_MANA.get(hero_class, [100.0, 4.0])
	max_mana = float(m[0])
	mana_regen = float(m[1])


func reset() -> void:
	cooldowns.clear()
	basic_cooldown = 0.0
	current_class = get_current_class()
	_apply_class_mana(current_class)
	mana = max_mana
	mana_changed.emit(mana, max_mana)


# ---------------------------------------------------------------- uso

## Compatibilidade com o código antigo: só valida mana/recarga, gasta e emite skill_used.
## Para aplicar o efeito no combate use use_skill(index, player).
func try_use_skill(hero_class: String, index: int) -> bool:
	var skill := get_skill(hero_class, index)
	if skill.is_empty():
		return false
	if not can_use_skill(hero_class, index):
		return false
	_pay(skill)
	skill_used.emit(skill.nome)
	return true


## Usa a habilidade [index] (0..2) da classe atual do jogador e aplica o efeito.
func use_skill(index: int, player: Node) -> bool:
	if not is_instance_valid(player):
		return false
	var hero_class := _player_class(player)
	var skill := get_skill(hero_class, index)
	if skill.is_empty():
		skill_failed.emit(index, "invalida")
		return false
	if not is_unlocked(index):
		skill_failed.emit(index, "bloqueada")
		return false
	if get_cooldown(hero_class, index) > 0.0:
		skill_failed.emit(index, "recarga")
		return false
	if mana < float(skill.get("mana", 0)):
		skill_failed.emit(index, "mana")
		return false
	if _needs_target(skill) and _enemies_in_range(player, player.global_position, _search_range(skill)).is_empty():
		skill_failed.emit(index, "sem_alvo")
		return false
	_pay(skill)
	_apply_skill(skill, player)
	skill_used.emit(skill.nome)
	skill_cast.emit(hero_class, index, skill)
	return true


## Ataque básico (tecla 1), com alcance por classe, crítico e combo.
func basic_attack(player: Node) -> bool:
	if not is_instance_valid(player) or basic_cooldown > 0.0:
		return false
	basic_cooldown = BASIC_ATTACK_COOLDOWN
	var hero_class := _player_class(player)
	var rng := float(BASIC_RANGE.get(hero_class, 2.5))
	var targets := _enemies_in_range(player, player.global_position, rng)
	# Classes de longo alcance (archer/taoist) focam o alvo mais próximo; corpo a corpo acerta todos no raio.
	if rng > 5.0 and not targets.is_empty():
		targets = [targets[0]]
		if targets[0] is Node3D:
			_VisualBridge.play_fx("hit_spark", targets[0].global_position + Vector3(0, 0.9, 0))
	_damage_targets(player, targets, _player_atk(player), true, false)
	return true


func _pay(skill: Dictionary) -> void:
	mana -= float(skill.get("mana", 0))
	var cd := float(skill.get("cooldown", 0.0))
	var tal := get_node_or_null("/root/Talents")
	if tal and tal.has_method("get_bonuses"):
		var red := clampf(float(tal.get_bonuses(current_class).get("cd_red", 0.0)), 0.0, 0.5)
		cd *= (1.0 - red)
	cooldowns[skill.nome] = cd
	mana_changed.emit(mana, max_mana)
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("skill")


func _player_class(player: Node) -> String:
	if "classe" in player and player.classe is String and SKILLS.has(player.classe.to_lower()):
		return player.classe.to_lower()
	return get_current_class()


func _needs_target(skill: Dictionary) -> bool:
	return skill.get("tipo", "") in ["alvo", "multi", "veneno"] or bool(skill.get("no_alvo", false))


func _search_range(skill: Dictionary) -> float:
	if skill.has("raio_busca"):
		return float(skill.raio_busca)
	return float(skill.get("alcance", 3.0))


# ---------------------------------------------------------------- efeitos

func _apply_skill(skill: Dictionary, player: Node) -> void:
	var tipo: String = skill.get("tipo", "aoe")
	var alcance := float(skill.get("alcance", 3.0))
	var dmg := _player_atk(player) * float(skill.get("mult", 1.0))
	var fx_col: Color = CLASS_FX_COLOR.get(_player_class(player), Color(0.95, 0.78, 0.35))
	match tipo:
		"aoe":
			var center: Vector3 = player.global_position
			if skill.get("no_alvo", false):
				var t := _nearest_enemy(player, _search_range(skill))
				if t:
					center = t.global_position
			_VisualBridge.play_fx("skill_cast", center, {"color": fx_col})
			var hit := _enemies_in_range(player, center, alcance)
			_damage_targets(player, hit, dmg, true, true, true)
			_stun_targets(hit, float(skill.get("stun", 0.0)))
		"alvo":
			var target := _nearest_enemy(player, alcance)
			if target == null:
				return
			var group: Array = [target]
			_VisualBridge.play_fx("skill_cast", target.global_position, {"color": fx_col})
			if skill.has("raio"):
				group = _enemies_in_range(player, target.global_position, float(skill.raio))
			var total_hits := 0
			for e in group:
				var d := dmg
				if skill.has("exec_limite") and "health" in e and "max_health" in e and e.max_health > 0.0:
					if e.health / e.max_health <= float(skill.exec_limite):
						d *= float(skill.get("exec_mult", 2.0))
						var fb_ex := get_node_or_null("/root/FeedbackService")
						if fb_ex and e is Node3D:
							if fb_ex.has_method("show_banner"):
								fb_ex.show_banner(e, "EXECUÇÃO!", Color(1.0, 0.32, 0.78))
							if fb_ex.has_method("trigger_hit_stop"):
								fb_ex.trigger_hit_stop(0.04, 0.24)
				total_hits += _damage_targets(player, [e], d, false)
			if total_hits > 0 and has_node("/root/Combo"):
				get_node("/root/Combo").register_hit()
			_stun_targets(group, float(skill.get("stun", 0.0)))
		"multi":
			var target := _nearest_enemy(player, alcance)
			if target == null:
				return
			var total_hits := 0
			for i in int(skill.get("golpes", 1)):
				if not is_instance_valid(target) or target.is_queued_for_deletion():
					target = _nearest_enemy(player, alcance)
					if target == null:
						break
				total_hits += _damage_targets(player, [target], dmg, false)
			if total_hits > 0 and has_node("/root/Combo"):
				get_node("/root/Combo").register_hit()
		"veneno":
			var hit := _enemies_in_range(player, player.global_position, alcance)
			_damage_targets(player, hit, dmg)
			var dot := _player_atk(player) * float(skill.get("dot", 0.3))
			for e in hit:
				if is_instance_valid(e) and e.has_method("apply_poison"):
					e.apply_poison(dot, float(skill.get("duracao", 4.0)))
		"controle":
			var hit := _enemies_in_range(player, player.global_position, alcance)
			_damage_targets(player, hit, dmg)
			_stun_targets(hit, float(skill.get("stun", 2.0)))
		"dash":
			var dir := _facing(player)
			var from: Vector3 = player.global_position
			_move_player(player, dir * float(skill.get("distancia", 5.0)))
			var hit := _enemies_near_segment(player, from, player.global_position, alcance)
			_damage_targets(player, hit, dmg)
		"recuo":
			var hit := _enemies_in_range(player, player.global_position, alcance)
			_damage_targets(player, hit, dmg)
			_move_player(player, -_facing(player) * float(skill.get("distancia", 4.0)))
		"cura":
			if player.has_method("heal"):
				player.heal(float(player.max_health) * float(skill.get("valor", 0.3)))
			if player is Node3D:
				_VisualBridge.play_fx("skill_cast", player.global_position, {"color": Color(0.32, 1.0, 0.55)})
			if has_node("/root/Audio"):
				get_node("/root/Audio").play_sfx("heal")
		"buff":
			var buff_name: String = skill.get("buff", "")
			var dur := float(skill.get("duracao", 5.0))
			if buff_name == "defesa" and player.has_method("add_defense_buff"):
				player.add_defense_buff(float(skill.get("valor", 0.5)), dur)
			elif buff_name == "ataque":
				if has_node("/root/Buffs"):
					get_node("/root/Buffs").apply(skill.id, "atk", float(skill.get("valor", 0.3)), dur)
				if skill.has("mult"):
					var hit := _enemies_in_range(player, player.global_position, alcance)
					_damage_targets(player, hit, dmg)
		"escudo":
			if player.has_method("add_shield"):
				player.add_shield(float(player.max_health) * float(skill.get("valor", 0.3)), float(skill.get("duracao", 8.0)))
			if player is Node3D:
				_VisualBridge.play_fx("skill_cast", player.global_position, {"color": Color(0.42, 0.80, 1.0)})
		_:
			push_warning("SkillSystem: tipo desconhecido '%s' em %s" % [tipo, skill.get("nome", "?")])


func _player_atk(player: Node) -> float:
	var a := float(player.atk) if "atk" in player else 18.0
	if has_node("/root/Buffs"):
		a *= 1.0 + float(get_node("/root/Buffs").get_bonus("atk"))
	return a


func _damage_targets(player: Node, targets: Array, amount: float, count_combo: bool = true, from_skill: bool = true, is_aoe: bool = false) -> int:
	var combo_mult := 1.0
	var combo: Node = get_node_or_null("/root/Combo")
	if combo:
		combo_mult = combo.get_multiplier()
	var crit_chance := float(player.crit_chance) if "crit_chance" in player else 0.0
	if has_node("/root/Buffs"):
		crit_chance = clampf(crit_chance + float(get_node("/root/Buffs").get_bonus("crit")), 0.0, 0.95)
	var origin: Vector3 = player.global_position if player is Node3D else Vector3.ZERO
	var hits := 0
	for e in targets:
		if not is_instance_valid(e) or e.is_queued_for_deletion() or not e.has_method("take_damage"):
			continue
		var d := amount * combo_mult
		var is_crit := false
		if crit_chance > 0.0 and randf() < crit_chance:
			d *= 2.0
			is_crit = true
		e.take_damage(d, is_crit, origin, from_skill, is_aoe)
		hits += 1
	if hits > 0 and combo and count_combo:
		combo.register_hit()
	return hits


func _stun_targets(targets: Array, duration: float) -> void:
	if duration <= 0.0:
		return
	for e in targets:
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e.has_method("apply_stun"):
			e.apply_stun(duration)


func _alive_enemies(player: Node) -> Array:
	var out: Array = []
	for e in player.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e is Node3D:
			if "health" in e and e.health <= 0.0:
				continue
			out.append(e)
	return out


func _enemies_in_range(player: Node, center: Vector3, radius: float) -> Array:
	var out: Array = []
	for e in _alive_enemies(player):
		if _flat_distance(center, e.global_position) <= radius:
			out.append(e)
	out.sort_custom(func(a, b): return _flat_distance(center, a.global_position) < _flat_distance(center, b.global_position))
	return out


func _nearest_enemy(player: Node, radius: float) -> Node3D:
	var list := _enemies_in_range(player, player.global_position, radius)
	return list[0] if not list.is_empty() else null


func _enemies_near_segment(player: Node, a: Vector3, b: Vector3, radius: float) -> Array:
	var out: Array = []
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	for e in _alive_enemies(player):
		var p := Vector2(e.global_position.x, e.global_position.z)
		var closest := Geometry2D.get_closest_point_to_segment(p, a2, b2)
		if p.distance_to(closest) <= radius:
			out.append(e)
	return out


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func _facing(player: Node3D) -> Vector3:
	var f := -player.global_transform.basis.z
	f.y = 0.0
	if f.length() < 0.01:
		return Vector3.FORWARD
	return f.normalized()


func _move_player(player: Node3D, offset: Vector3) -> void:
	if player.has_method("dash"):
		player.dash(offset)
	else:
		player.global_position += offset


# ---------------------------------------------------------------- desbloqueio por nível
# Tecla 2 (índice 0): nível 1 | tecla 3 (índice 1): nível 3 | tecla 4 (índice 2): nível 5.
# Uma habilidade desbloqueada fica registrada em save_data["skills_desbloqueadas"][classe]
# e não volta a bloquear.

const UNLOCK_LEVELS := [1, 3, 5]


func unlock_level(index: int) -> int:
	if index < 0 or index >= UNLOCK_LEVELS.size():
		return 999
	return UNLOCK_LEVELS[index]


func player_level() -> int:
	var p := get_node_or_null("/root/Progression")
	if p != null and "level" in p:
		return int(p.level)
	var s := get_node_or_null("/root/SaveManager")
	if s != null:
		return int(s.save_data.get("nivel", 1))
	return 1


## A tela de Habilidades procura upgrade / upgrade_skill / invest_skill.
## Índice 0/1/2 = ofensiva / defensiva / mobilidade. Índice 3 = passiva.
func upgrade(hero_class: String, index: int) -> Dictionary:
	return upgrade_skill(hero_class, index)


func upgrade_skill(hero_class: String, index: int) -> Dictionary:
	return invest_skill(hero_class, index)


func invest_skill(hero_class: String, index: int) -> Dictionary:
	var slots := ["ofensiva", "defensiva", "mobilidade", "passiva"]
	if index < 0 or index >= slots.size():
		return {"ok": false, "motivo": "slot", "msg": "Slot inválido"}
	var scr: Variant = load("res://scripts/systems/HabilidadesManager.gd")
	if scr == null or not scr.has_method("obter"):
		return {"ok": false, "motivo": "api", "msg": "HabilidadesManager indisponível"}
	var hab: Variant = scr.obter()
	if hab == null or not hab.has_method("upar"):
		return {"ok": false, "motivo": "api", "msg": "HabilidadesManager sem upar"}
	var res: Variant = hab.upar(slots[index], hero_class)
	if res is Dictionary:
		var out: Dictionary = res
		if bool(out.get("ok", false)):
			out["msg"] = "Habilidade melhorada."
			skills_changed.emit(hero_class)
		else:
			out["msg"] = str(out.get("motivo", "Não foi possível melhorar."))
		return out
	return {"ok": false, "msg": "Retorno inválido"}


func is_unlocked(index: int, hero_class: String = "") -> bool:
	if index <= 0:
		return true
	if player_level() >= unlock_level(index):
		return true
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return true
	var c := hero_class if hero_class != "" else get_current_class()
	var saved = s.save_data.get("skills_desbloqueadas", {})
	if saved is Dictionary:
		var lst = saved.get(c, [])
		if lst is Array and lst.has(index):
			return true
	return false


func _record_unlock(index: int, hero_class: String = "") -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	var c := hero_class if hero_class != "" else get_current_class()
	if not (s.save_data.get("skills_desbloqueadas", null) is Dictionary):
		s.save_data["skills_desbloqueadas"] = {}
	var saved: Dictionary = s.save_data["skills_desbloqueadas"]
	var lst: Array = saved.get(c, []) if saved.get(c, []) is Array else []
	if not lst.has(index):
		lst.append(index)
		saved[c] = lst
