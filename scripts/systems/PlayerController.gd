extends CharacterBody3D
class_name PlayerController
const _KayKit := preload("res://scripts/visual/KayKitPainterlyApplier.gd")
const _ProcChars := preload("res://scripts/systems/ProceduralCharacters.gd")
const _VisualBridge := preload("res://scripts/systems/VisualBridge.gd")
const _Skins := preload("res://scripts/visual/VisualCharacterSkins.gd")
const _CombatSys := preload("res://scripts/systems/CombatSys.gd")

signal dodged_hit

var classe: String = "warrior"
var health: float = 100.0
var max_health: float = 100.0
var atk: float = 18.0
var speed: float = 5.0
var crit_chance: float = 0.0
var defense: float = 0.0          # redução de dano da passiva + equipamento (0..1)
var combat_stats: Dictionary = {}

# Estados temporários aplicados pelas habilidades
var shield: float = 0.0
var shield_timer: float = 0.0
var defense_buff: float = 0.0     # redução extra (Muralha)
var defense_buff_timer: float = 0.0
var is_dead: bool = false
var damage_taken_total: float = 0.0
var damage_prevented_total: float = 0.0

# Esquiva (rolamento com invulnerabilidade) — tecla Espaço ou Shift
const DODGE_TIME := 0.24
const DODGE_INVULN := 0.35
const DODGE_COOLDOWN := 2.5
const DODGE_DISTANCE := 3.6
var invuln_timer: float = 0.0
var dodge_cooldown: float = 0.0
var _lt_held: bool = false
var _removed_accept_a: bool = false
var dodge_cd_bonus: float = 0.0
var _visual_root: Node3D = null
var _idle_time: float = 0.0
var _target_ring: MeshInstance3D = null

const DASH_TIME := 0.18
var _dash_velocity: Vector3 = Vector3.ZERO
var _dash_timer: float = 0.0


## Controles de gamepad: analógico esquerdo/direcional para mover, X ataque,
## A/B/Y habilidades, RB esquiva, LB poção de vida, LT poção de mana.
func _setup_gamepad() -> void:
	var buttons := {
		"skill_1": JOY_BUTTON_X,
		"skill_2": JOY_BUTTON_A,
		"skill_3": JOY_BUTTON_B,
		"skill_4": JOY_BUTTON_Y,
	}
	for action in buttons:
		if not InputMap.has_action(action):
			continue
		var jb := InputEventJoypadButton.new()
		jb.button_index = buttons[action]
		if not InputMap.action_has_event(action, jb):
			InputMap.action_add_event(action, jb)
	# Evita que o botão A (habilidade 1) também acione ui_accept (poção) no combate
	if InputMap.has_action("ui_accept"):
		for ev in InputMap.action_get_events("ui_accept"):
			if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == JOY_BUTTON_A:
				InputMap.action_erase_event("ui_accept", ev)
				_removed_accept_a = true
	var axes := {
		"move_left": [JOY_AXIS_LEFT_X, -1.0],
		"move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_up": [JOY_AXIS_LEFT_Y, -1.0],
		"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	}
	for action in axes:
		if not InputMap.has_action(action):
			continue
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[action][0]
		jm.axis_value = axes[action][1]
		if not InputMap.action_has_event(action, jm):
			InputMap.action_add_event(action, jm)
	var dpad := {"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT, "move_up": JOY_BUTTON_DPAD_UP, "move_down": JOY_BUTTON_DPAD_DOWN}
	for action in dpad:
		if not InputMap.has_action(action):
			continue
		var db := InputEventJoypadButton.new()
		db.button_index = dpad[action]
		if not InputMap.action_has_event(action, db):
			InputMap.action_add_event(action, db)


func _ready() -> void:
	add_to_group("player")
	_setup_gamepad()
	if has_node("/root/EquipSys") and get_node("/root/EquipSys").has_method("get_classe"):
		classe = str(get_node("/root/EquipSys").get_classe()).to_lower()
	elif has_node("/root/SaveManager"):
		classe = str(get_node("/root/SaveManager").save_data.get("classe", "warrior")).to_lower()
	apply_class()
	apply_class_passive()
	if has_node("/root/Talents") and get_node("/root/Talents").has_method("apply_to_player"):
		get_node("/root/Talents").apply_to_player(self)
	var combat := _CombatSys.garantir(self)
	if combat != null and combat.has_method("vincular_jogador"):
		combat.vincular_jogador(self)
	if has_node("/root/SkillSystem"):
		get_node("/root/SkillSystem").reset()
	# Buffs e combo são autoloads: não carregar estado de um combate anterior
	if has_node("/root/Buffs") and get_node("/root/Buffs").has_method("clear"):
		get_node("/root/Buffs").clear()
	if has_node("/root/Combo") and get_node("/root/Combo").has_method("reset"):
		get_node("/root/Combo").reset()
	load_model()
	create_fallback_visual()
	_KayKit.apply_to_node(self)
	var cam := get_node_or_null("Camera3D") as Camera3D
	if cam != null and cam.get_script() == null and ResourceLoader.exists("res://scripts/systems/CombatCamera.gd"):
		cam.set_script(load("res://scripts/systems/CombatCamera.gd"))
		if cam.has_method("setup"):
			cam.call("setup", self)


func _exit_tree() -> void:
	if _removed_accept_a and InputMap.has_action("ui_accept"):
		var jb := InputEventJoypadButton.new()
		jb.button_index = JOY_BUTTON_A
		if not InputMap.action_has_event("ui_accept", jb):
			InputMap.action_add_event("ui_accept", jb)
		_removed_accept_a = false
	if _target_ring != null and is_instance_valid(_target_ring):
		_target_ring.queue_free()
	_target_ring = null


func apply_class() -> void:
	if has_node("/root/GameData"):
		var data = get_node("/root/GameData").classes.get(classe, {})
		max_health = 120.0 * data.get("vida", 1.0)
		health = max_health
		atk = 18.0 * data.get("dano", 1.0)
		speed = 5.2 * data.get("vel", 1.0)
		crit_chance = float(data.get("crit", 0.0))


## Passiva da classe (data/classes.json -> "passiva": [tipo, [nv1, nv2, nv3]]).
func apply_class_passive() -> void:
	if not has_node("/root/GameData"):
		return
	var data = get_node("/root/GameData").classes.get(classe, {})
	var passiva = data.get("passiva", [])
	if not (passiva is Array) or passiva.size() < 2 or not (passiva[1] is Array) or passiva[1].is_empty():
		return
	var lv := 1
	if has_node("/root/Progression"):
		lv = int(get_node("/root/Progression").level)
	elif has_node("/root/SaveManager"):
		lv = int(get_node("/root/SaveManager").save_data.get("nivel", 1))
	var tier := 2 if lv >= 10 else (1 if lv >= 5 else 0)
	tier = clampi(tier, 0, passiva[1].size() - 1)
	var v := float(passiva[1][tier])
	match str(passiva[0]):
		"vida":
			max_health += v
			health = max_health
		"ataque %":
			atk *= 1.0 + v / 100.0
		"crítico %":
			crit_chance += v / 100.0
		"defesa":
			defense = clampf(v / 100.0, 0.0, 0.8)
		"velocidade":
			speed = minf(7.8, speed * (1.0 + v / 100.0))


func load_model() -> void:
	var path := "res://assets/models/heroi_%s.glb" % classe
	if not _Skins.can_load_glb(path):
		return
	var res := ResourceLoader.load(path)
	if res is PackedScene:
		var model := (res as PackedScene).instantiate()
		if model is Node3D:
			model.name = "HeroModelGLB"
			model.scale = Vector3(1.2, 1.2, 1.2)
			add_child(model)
			_KayKit.apply_to_node(self)


func create_fallback_visual() -> void:
	if _visual_root == null and get_node_or_null("HeroModelGLB") == null:
		_visual_root = _ProcChars.build_hero(classe)
		if _visual_root == null:
			_visual_root = Node3D.new()
			_visual_root.name = "HeroVisual"
			var mi := MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = 0.38
			cap.height = 1.5
			mi.mesh = cap
			mi.position.y = 0.78
			_visual_root.add_child(mi)
		add_child(_visual_root)
	var has_col := false
	for ch in get_children():
		if ch is CollisionShape3D:
			has_col = true
			break
	if not has_col:
		var col := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.42
		shape.height = 1.65
		col.shape = shape
		col.position.y = 0.82
		add_child(col)


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_idle_time += delta
	if _visual_root != null and is_instance_valid(_visual_root) and _visual_root.visible and not is_dead:
		_visual_root.position.y = sin(_idle_time * 3.5) * 0.04
	_update_target_ring()
	if is_dead:
		return
	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity.x = _dash_velocity.x
		velocity.z = _dash_velocity.z
		move_and_slide()
		global_position.x = clampf(global_position.x, -23.5, 23.5)
		global_position.z = clampf(global_position.z, -23.5, 23.5)
		return
	var input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir = Vector3(input.x, 0, input.y).normalized()
	var eff_speed := speed
	if has_node("/root/Buffs"):
		eff_speed *= 1.0 + float(get_node("/root/Buffs").get_bonus("speed"))
	if dir.length() > 0.1:
		velocity.x = dir.x * eff_speed
		velocity.z = dir.z * eff_speed
		var target_basis := Basis.looking_at(dir, Vector3.UP)
		global_transform.basis = global_transform.basis.orthonormalized().slerp(target_basis, clampf(delta * 14.0, 0.0, 1.0))
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	move_and_slide()
	global_position.x = clampf(global_position.x, -23.5, 23.5)
	global_position.z = clampf(global_position.z, -23.5, 23.5)


func _update_timers(delta: float) -> void:
	if shield_timer > 0.0:
		shield_timer -= delta
		if shield_timer <= 0.0:
			shield = 0.0
	if defense_buff_timer > 0.0:
		defense_buff_timer -= delta
		if defense_buff_timer <= 0.0:
			defense_buff = 0.0
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if dodge_cooldown > 0.0:
		dodge_cooldown = maxf(0.0, dodge_cooldown - delta)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	# README: 1 = ataque básico, 2/3/4 = habilidades da classe, Espaço/Shift = esquiva
	if event.is_action_pressed("skill_1"):
		basic_attack()
	elif event.is_action_pressed("skill_2"):
		use_class_skill(0)
	elif event.is_action_pressed("skill_3"):
		use_class_skill(1)
	elif event.is_action_pressed("skill_4"):
		use_class_skill(2)
	elif event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_SPACE or event.physical_keycode == KEY_SHIFT):
		dodge()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
		dodge()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_LEFT_SHOULDER:
		if has_node("/root/Consumables"):
			get_node("/root/Consumables").use_health_potion()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_LEFT and event.axis_value > 0.6 and not _lt_held:
		_lt_held = true
		if has_node("/root/Consumables") and get_node("/root/Consumables").has_method("use_mana_potion_keyed"):
			get_node("/root/Consumables").use_mana_potion_keyed()
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_LEFT and event.axis_value < 0.3:
		_lt_held = false
	elif event.is_action_pressed("ui_accept"):
		if has_node("/root/Consumables"):
			var c = get_node("/root/Consumables")
			if not c.use_potion() and c.has_method("use_mana_potion"):
				c.use_mana_potion()


func basic_attack() -> void:
	_play_attack_anim()
	var combat := _CombatSys.atual(self)
	if combat != null and combat.has_method("ataque_basico"):
		combat.ataque_basico(self)
	elif has_node("/root/SkillSystem"):
		get_node("/root/SkillSystem").basic_attack(self)
	else:
		deal_damage(atk, 2.5)


func _play_attack_anim() -> void:
	# Gira suavemente na direção do alvo mais próximo antes de golpear
	if is_inside_tree():
		var nearest: Node3D = null
		var best_d := 6.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node3D:
				var d := global_position.distance_to((e as Node3D).global_position)
				if d < best_d:
					best_d = d
					nearest = e as Node3D
		if nearest != null:
			var to_t := nearest.global_position - global_position
			to_t.y = 0.0
			if to_t.length() > 0.05:
				var target_basis := Basis.looking_at(to_t.normalized(), Vector3.UP)
				global_transform.basis = global_transform.basis.orthonormalized().slerp(target_basis, 0.65)
	_VisualBridge.play_attack(self)
	_VisualBridge.play_fx("slash_arc", global_position + Vector3(0, 0.9, 0))
	if _visual_root == null or not is_instance_valid(_visual_root) or not _visual_root.visible:
		return
	var wp := _visual_root.get_node_or_null("WeaponPivot") as Node3D
	if wp:
		var tw := create_tween()
		tw.tween_property(wp, "rotation_degrees:x", -65.0, 0.07)
		tw.tween_property(wp, "rotation_degrees:x", 0.0, 0.14)


## Esquiva com invulnerabilidade temporária (i-frames).
func dodge() -> bool:
	if is_dead or dodge_cooldown > 0.0:
		return false
	var combat := _CombatSys.atual(self)
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := Vector3(input.x, 0.0, input.y)
	if dir.length() < 0.1:
		dir = -global_transform.basis.z
		dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	_dash_velocity = (dir * DODGE_DISTANCE) / DODGE_TIME
	_dash_timer = DODGE_TIME
	invuln_timer = DODGE_INVULN
	dodge_cooldown = maxf(0.8, DODGE_COOLDOWN - dodge_cd_bonus)
	var fb := get_node_or_null("/root/FeedbackService")
	if fb and fb.has_method("show_dodge"):
		fb.show_dodge(self)
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("dodge")
	if has_node("/root/GameFlow") and get_node("/root/GameFlow").has_method("report_dodge"):
		get_node("/root/GameFlow").report_dodge()
	if combat != null and combat.furia != null:
		combat.furia.ganhar_esquiva()
	return true


## Usa a habilidade da classe (índice 0..2 = teclas 2/3/4). Também chamada pela SkillBar.
func use_class_skill(index: int) -> bool:
	if is_dead or not has_node("/root/SkillSystem"):
		return false
	var sys = get_node("/root/SkillSystem")
	var skill: Dictionary = sys.get_skill(classe, index) if sys.has_method("get_skill") else {}
	var combat := _CombatSys.atual(self)
	if combat != null and combat.has_method("pagar_habilidade") and not skill.is_empty():
		if not combat.pagar_habilidade(skill):
			return false
	var mana_antes := float(sys.mana) if "mana" in sys else 0.0
	var ok: bool = sys.use_skill(index, self)
	if ok:
		if combat != null and combat.has_method("confirmar_gasto_habilidade"):
			combat.confirmar_gasto_habilidade(skill, mana_antes)
		_play_attack_anim()
	return ok


## Mantido por compatibilidade: dano em área ao redor do jogador.
func deal_damage(amount: float, rng: float) -> void:
	var hit := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and global_position.distance_to(e.global_position) <= rng:
			if e.has_method("take_damage"):
				e.take_damage(amount * (get_node("/root/Combo").get_multiplier() if has_node("/root/Combo") else 1.0))
				hit = true
	if hit and has_node("/root/Combo"):
		get_node("/root/Combo").register_hit()


# ---------------------------------------------------------------- efeitos das habilidades

func heal(amount: float) -> void:
	if is_dead:
		return
	var gained := minf(max_health - health, amount)
	health = minf(max_health, health + amount)
	if gained >= 1.0:
		var fb := get_node_or_null("/root/FeedbackService")
		if fb and fb.has_method("show_heal"):
			fb.show_heal(self, gained)
		else:
			show_floating_text("+%d VIDA" % int(roundf(gained)), Color(0.35, 1.0, 0.45))


func add_shield(amount: float, duration: float) -> void:
	shield = max(shield, amount)
	shield_timer = max(shield_timer, duration)
	var fb := get_node_or_null("/root/FeedbackService")
	if fb and fb.has_method("show_shield_gain"):
		fb.show_shield_gain(self, amount)
	else:
		show_floating_text("ESCUDO +%d" % int(roundf(amount)), Color(0.45, 0.85, 1.0))


func add_defense_buff(reduction: float, duration: float) -> void:
	defense_buff = max(defense_buff, clampf(reduction, 0.0, 0.9))
	defense_buff_timer = max(defense_buff_timer, duration)


func dash(offset: Vector3) -> void:
	if is_dead:
		return
	offset.y = 0.0
	_dash_velocity = offset / DASH_TIME
	_dash_timer = DASH_TIME


func show_floating_text(txt: String, color: Color = Color.WHITE) -> void:
	if not is_inside_tree():
		return
	var fb := get_node_or_null("/root/FeedbackService")
	if fb and fb.has_method("spawn_floating"):
		fb.spawn_floating(self, txt, color, 46, 2.3, 0.65, 1.15)


func take_damage(amount: float, opts: Dictionary = {}) -> void:
	if is_dead:
		return
	var fb := get_node_or_null("/root/FeedbackService")
	if invuln_timer > 0.0:
		damage_prevented_total += amount
		if fb and fb.has_method("show_dodge"):
			fb.show_dodge(self)
		dodged_hit.emit()
		return
	var dmg := amount
	var absorbed := 0.0
	var combat := _CombatSys.atual(self)
	if combat != null and combat.has_method("resolver_contra_jogador"):
		var res: Dictionary = combat.resolver_contra_jogador(self, amount, opts)
		if bool(res.get("esquivou", false)):
			damage_prevented_total += amount
			if fb and fb.has_method("show_dodge"):
				fb.show_dodge(self)
			dodged_hit.emit()
			return
		absorbed = float(res.get("absorvido_escudo", 0.0))
		if absorbed > 0.0:
			shield = maxf(0.0, shield - absorbed)
		dmg = float(res.get("dano_vida", amount))
		if combat.has_method("apos_dano_no_jogador"):
			combat.apos_dano_no_jogador(dmg)
	else:
		# Redução multiplicativa: passiva/equipamento e Muralha não somam linearmente
		var reduction := 1.0 - (1.0 - clampf(defense, 0.0, 0.9)) * (1.0 - clampf(defense_buff, 0.0, 0.9))
		dmg = amount * (1.0 - reduction)
		if shield > 0.0:
			absorbed = min(shield, dmg)
			shield -= absorbed
			dmg -= absorbed
	if absorbed >= 1.0:
		if fb and fb.has_method("show_shield_absorb"):
			fb.show_shield_absorb(self, absorbed)
		if has_node("/root/Audio"):
			get_node("/root/Audio").play_sfx("shield_block")
	if dmg >= 1.0:
		_VisualBridge.play_hit(self)
		if fb and fb.has_method("flash_entity"):
			fb.flash_entity(self, Color(1.0, 0.45, 0.35), 0.14)
		else:
			_VisualBridge.hit_flash(self, 0.14, Color(1.0, 0.45, 0.35))
		if fb and fb.has_method("show_damage"):
			fb.show_damage(self, dmg, false, false, true)
		else:
			show_floating_text("-%d" % int(round(dmg)), Color(1.0, 0.38, 0.35))
		_VisualBridge.play_fx("hit_spark", global_position + Vector3(0, 0.9, 0))
	if _visual_root != null and is_instance_valid(_visual_root) and _visual_root.visible and dmg >= 1.0:
		var htw := create_tween()
		htw.tween_property(_visual_root, "scale", Vector3(1.12, 0.9, 1.12), 0.05)
		htw.tween_property(_visual_root, "scale", Vector3.ONE, 0.09)
	damage_taken_total += minf(dmg, health)
	damage_prevented_total += maxf(0.0, amount - dmg)
	health = max(0.0, health - dmg)
	if health <= 0.0:
		is_dead = true
		_VisualBridge.play_death(self)
		_VisualBridge.set_dissolve(self, 0.45, Color(0.95, 0.35, 0.25))
		_VisualBridge.play_fx("death_burst", global_position + Vector3(0, 0.8, 0))
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree():
			return
		var directors := get_tree().get_nodes_in_group("combat_director")
		if not directors.is_empty() and directors[0].has_method("finish"):
			directors[0].finish("derrota")
		else:
			get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")


func _update_target_ring() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	if _target_ring == null or not is_instance_valid(_target_ring):
		_target_ring = MeshInstance3D.new()
		_target_ring.name = "TargetLockRing"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.62
		torus.outer_radius = 0.76
		torus.rings = 16
		torus.ring_segments = 8
		_target_ring.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.35, 0.25, 0.85)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.32, 0.18)
		mat.emission_energy_multiplier = 1.6
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_target_ring.material_override = mat
		_target_ring.visible = false
		get_tree().current_scene.add_child(_target_ring)
	var nearest: Node3D = null
	var best_d := 10.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node3D:
			var d := global_position.distance_to((e as Node3D).global_position)
			if d < best_d:
				best_d = d
				nearest = e as Node3D
	if nearest != null:
		_target_ring.visible = true
		_target_ring.global_position = Vector3(nearest.global_position.x, 0.06, nearest.global_position.z)
		_target_ring.rotation.y += 0.04
	else:
		_target_ring.visible = false
