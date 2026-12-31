extends CharacterBody3D
class_name Enemy
const _ProcChars := preload("res://scripts/systems/ProceduralCharacters.gd")
const _KayKit := preload("res://scripts/visual/KayKitPainterlyApplier.gd")
const _VisualBridge := preload("res://scripts/systems/VisualBridge.gd")
const _CombatSys := preload("res://scripts/systems/CombatSys.gd")

signal boss_enraged(boss: Node)
signal boss_special(kind: String)

@export var max_health: float = 70.0
@export var speed: float = 2.2
@export var damage: float = 7.0
var health: float
var visual_tint: Color = Color.WHITE
var _visual_mesh: Node3D
var archetype: String = "melee"
var _ranged_cd: float = 2.0
var _charge_cd: float = 4.2
var _charge_telegraph: float = 0.0
var _charge_timer: float = 0.0
var _charge_dir: Vector3 = Vector3.ZERO
var _heal_cd: float = 3.6

# Efeitos de habilidades e combate
var stun_timer: float = 0.0
var poison_dps: float = 0.0
var poison_timer: float = 0.0
var _poison_tick: float = 0.0
var _dead: bool = false
var variety_name: String = ""
var is_boss: bool = false
var is_elite: bool = false
var _elite_ring: Node3D = null
var _arcane_ring: Node3D = null
var _elite_pulse_t: float = 0.0
## Arquétipo do Elite: "" | "guardiao" | "veloz" | "vampirico" | "arcano"
var elite_kind: String = ""
var _elite_nova_cd: float = 6.0
var _final_fury: bool = false

const ELITE_KINDS := {
	"guardiao": {"nome": "Guardião", "cor": Color(0.95, 0.55, 1.0), "emissao": Color(0.9, 0.35, 1.0)},
	"veloz": {"nome": "Veloz", "cor": Color(0.45, 0.95, 1.0), "emissao": Color(0.2, 0.85, 1.0)},
	"vampirico": {"nome": "Vampírico", "cor": Color(1.0, 0.35, 0.4), "emissao": Color(1.0, 0.12, 0.2)},
	"arcano": {"nome": "Arcano", "cor": Color(1.0, 0.82, 0.35), "emissao": Color(1.0, 0.65, 0.1)},
}
var boss_name: String = ""
var boss_tier: int = 1
var enraged: bool = false
var _loot_dropped: bool = false
var _killed_by_skill: bool = false

# Hit flash + knockback
var _flash_timer: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO

# Ataques especiais do chefe
var _aoe_cd: float = 6.0
var _summon_cd: float = 11.0
var _aoe_casting: bool = false
var _aoe_timer: float = 0.0
var _aoe_pos: Vector3 = Vector3.ZERO
var _aoe_ring: Node3D = null
var _aoe_is_nova: bool = false

const CONTACT_DPS_FACTOR := 0.9
const CONTACT_RANGE := 1.4
const BOSS_AOE_RADIUS := 3.0
const BOSS_AOE_TELEGRAPH := 1.1
const BOSS_NOVA_RADIUS := 4.2
const BOSS_NOVA_TELEGRAPH := 0.95


func apply_variety(wave: int) -> void:
	if has_node("/root/EnemyVariety"):
		apply_variety_type(get_node("/root/EnemyVariety").get_enemy_type(wave))


func apply_variety_type(t: Dictionary) -> void:
	var cor = t.get("cor", Color.WHITE)
	variety_name = str(t.get("nome", ""))
	archetype = str(t.get("archetype", "melee"))
	visual_tint = cor if cor is Color else Color.WHITE
	if "speed" in self and t.has("speed"):
		speed = float(t.speed)
	if _visual_mesh != null and is_instance_valid(_visual_mesh):
		_visual_mesh.queue_free()
		_visual_mesh = _ProcChars.build_enemy(archetype, visual_tint, is_boss)
		add_child(_visual_mesh)
		_KayKit.apply_to_node(_visual_mesh, {"tint_override": visual_tint})


func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	_CombatSys.garantir(self)
	if is_boss:
		add_to_group("bosses")
		get_tree().call_group("combat_director", "_update_boss_bar")
	if boss_tier >= 4:
		call_deferred("_add_emperor_aura")
	create_visual()


func _exit_tree() -> void:
	_clear_aoe_ring()
	_clear_elite_ring()


func create_visual() -> void:
	var vis := _ProcChars.build_enemy(archetype, visual_tint, is_boss)
	if vis == null:
		vis = Node3D.new()
		vis.name = "EnemyVisual"
		var mi := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.45 if is_boss else 0.32
		cap.height = 1.6 if is_boss else 1.15
		mi.mesh = cap
		mi.position.y = cap.height * 0.5
		vis.add_child(mi)
	add_child(vis)
	_visual_mesh = vis
	var opcoes_visuais := {"tint_override": visual_tint}
	if has_meta("painterly_options"):
		opcoes_visuais = get_meta("painterly_options")
	_KayKit.apply_to_node(self, opcoes_visuais)
	var col = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.0
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if is_elite and _elite_ring != null and is_instance_valid(_elite_ring):
		_elite_pulse_t += delta
		var ps := 1.0 + 0.08 * sin(_elite_pulse_t * 4.0)
		_elite_ring.scale = Vector3(ps, 1.0, ps)
		_elite_ring.rotate_y(delta * 1.2)
	if is_elite and elite_kind == "arcano":
		_elite_nova_cd -= delta
		if _elite_nova_cd <= 0.0:
			_elite_nova_cd = 7.0
			_elite_arcane_burst()
	_update_status(delta)
	if _dead:
		return
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _visual_mesh and is_instance_valid(_visual_mesh):
			var s := 1.18 if _flash_timer > 0.0 else 1.0
			_visual_mesh.scale = Vector3(s, s, s)
	if stun_timer > 0.0:
		stun_timer -= delta
		velocity = Vector3.ZERO
		return
	if _knockback_vel.length() > 0.15:
		velocity = _knockback_vel
		_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)
		move_and_slide()
		return
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var target = players[0]
	if not is_instance_valid(target):
		return
	if is_boss:
		_process_boss_ai(delta, target)
	elif archetype == "ranged":
		_process_ranged_ai(delta, target)
		return
	elif archetype == "charger":
		if _process_charger_ai(delta, target):
			return
	elif archetype == "healer":
		_process_healer_ai(delta, target)
		return
	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist_to_player := to_target.length()
	var dir := to_target.normalized() if dist_to_player > 0.01 else Vector3.ZERO
	var sep := _separation_vector()
	var standoff := 1.45 if is_boss else 1.05
	var move_v: Vector3 = Vector3.ZERO
	if dist_to_player < standoff:
		# Mantém anel de combate limpo sem empilhar em cima do jogador
		move_v = (-dir * 0.9 + sep * 1.15)
	else:
		move_v = (dir + sep * 1.15)
	if move_v.length() > 0.01:
		move_v = move_v.normalized()
	var face_v := dir if dir.length() > 0.05 else move_v
	if face_v.length() > 0.05:
		var tb := Basis.looking_at(face_v, Vector3.UP)
		global_transform.basis = global_transform.basis.orthonormalized().slerp(tb, clampf(delta * 10.0, 0.0, 1.0))
	velocity = move_v * speed
	move_and_slide()
	_clamp_arena()
	if global_position.distance_to(target.global_position) < CONTACT_RANGE:
		if target.has_method("take_damage"):
			var dealt := damage * CONTACT_DPS_FACTOR * delta
			target.take_damage(dealt, {"kind": "tick"})
			_elite_lifesteal(dealt)


func _clamp_arena() -> void:
	global_position.x = clampf(global_position.x, -23.5, 23.5)
	global_position.z = clampf(global_position.z, -23.5, 23.5)


func _separation_vector() -> Vector3:
	var push := Vector3.ZERO
	if not is_inside_tree():
		return push
	var min_dist := 1.65 if not is_boss else 2.4
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other) or not (other is Node3D):
			continue
		var diff: Vector3 = global_position - (other as Node3D).global_position
		diff.y = 0.0
		var d := diff.length()
		if d < min_dist:
			if d < 0.001:
				var ang := float((get_instance_id() % 360)) * PI / 180.0
				push += Vector3(cos(ang), 0.0, sin(ang))
			else:
				var w := (min_dist - d) / min_dist
				var n := diff / d
				# Componente radial + leve desvio tangencial para fluir ao redor sem travar
				var tangent := Vector3(-n.z, 0.0, n.x) * (0.28 if (get_instance_id() & 1) == 0 else -0.28)
				push += (n + tangent) * (w * 1.35)
	return push


func _process_ranged_ai(delta: float, target: Node3D) -> void:
	var dist := global_position.distance_to(target.global_position)
	var dir := (target.global_position - global_position)
	dir.y = 0.0
	var sep := _separation_vector()
	var n_dir := dir.normalized() if dir.length() > 0.01 else Vector3.ZERO
	if dist > 6.8:
		velocity = (n_dir + sep * 0.9).normalized() * speed
		move_and_slide()
	elif dist < 3.8:
		velocity = (-n_dir * 0.8 + sep * 1.0).normalized() * speed * 0.85
		move_and_slide()
	elif sep.length() > 0.15:
		velocity = sep.normalized() * speed * 0.6
		move_and_slide()
	else:
		velocity = Vector3.ZERO
	_clamp_arena()
	_ranged_cd -= delta
	if _ranged_cd <= 0.0 and dist <= 11.0:
		_ranged_cd = 2.4
		_fire_projectile(target.global_position)


func _fire_projectile(target_pos: Vector3) -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var combat := _CombatSys.atual(self)
	if combat != null and combat.has_method("disparar_inimigo"):
		combat.disparar_inimigo(self, target_pos, damage * 1.1)
		return
	var proj := Node3D.new()
	proj.name = "EnemyProjectile"
	var orb := _ProcChars._sph(0.18, Vector3.ZERO, Color(0.95, 0.3, 1.0), Color(0.9, 0.2, 1.0))
	proj.add_child(orb)
	var start := global_position + Vector3(0, 0.9, 0)
	proj.position = start
	var dir := (Vector3(target_pos.x, start.y, target_pos.z) - start).normalized()
	get_tree().current_scene.add_child(proj)
	var dmg_val := damage * 1.1
	var tw := proj.create_tween()
	tw.tween_method(func(step: float):
		if not is_instance_valid(proj) or not proj.is_inside_tree():
			return
		proj.position = start + dir * step
		var players := proj.get_tree().get_nodes_in_group("player")
		if not players.is_empty() and is_instance_valid(players[0]):
			if proj.position.distance_to(players[0].global_position + Vector3(0, 0.9, 0)) < 0.85:
				if players[0].has_method("take_damage"):
					players[0].take_damage(dmg_val)
				proj.queue_free()
	, 0.0, 12.0, 1.3)
	tw.tween_callback(func():
		if is_instance_valid(proj):
			proj.queue_free())


func _process_charger_ai(delta: float, target: Node3D) -> bool:
	if _charge_telegraph > 0.0:
		_charge_telegraph -= delta
		velocity = Vector3.ZERO
		if _charge_telegraph <= 0.0:
			_charge_timer = 0.55
		return true
	if _charge_timer > 0.0:
		_charge_timer -= delta
		velocity = _charge_dir * speed * 3.4
		move_and_slide()
		if global_position.distance_to(target.global_position) < CONTACT_RANGE + 0.3:
			if target.has_method("take_damage"):
				target.take_damage(damage * 1.35, {"kind": "hit"})
				_elite_lifesteal(damage * 1.35)
			_charge_timer = 0.0
		return true
	_charge_cd -= delta
	if _charge_cd <= 0.0 and global_position.distance_to(target.global_position) <= 8.5:
		_charge_cd = 4.5
		_charge_telegraph = 0.55
		_charge_dir = (target.global_position - global_position)
		_charge_dir.y = 0.0
		_charge_dir = _charge_dir.normalized() if _charge_dir.length() > 0.01 else Vector3.FORWARD
		show_banner("INVESTIDA!", Color(1.0, 0.55, 0.2))
		return true
	return false


func _process_healer_ai(delta: float, target: Node3D) -> void:
	var dist := global_position.distance_to(target.global_position)
	var dir := (target.global_position - global_position)
	dir.y = 0.0
	var sep := _separation_vector()
	var n_dir := dir.normalized() if dir.length() > 0.01 else Vector3.ZERO
	if dist > 6.0:
		velocity = (n_dir + sep * 0.9).normalized() * speed
		move_and_slide()
	elif dist < 3.5:
		velocity = (-n_dir * 0.7 + sep * 1.0).normalized() * speed * 0.75
		move_and_slide()
	elif sep.length() > 0.15:
		velocity = sep.normalized() * speed * 0.55
		move_and_slide()
	else:
		velocity = Vector3.ZERO
	_clamp_arena()
	_heal_cd -= delta
	if _heal_cd <= 0.0:
		_heal_cd = 4.0
		var best: Node = null
		var best_ratio := 0.99
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e != self and "health" in e and "max_health" in e and float(e.max_health) > 0.0:
				var r := float(e.health) / float(e.max_health)
				if r < best_ratio and global_position.distance_to(e.global_position) <= 9.0:
					best_ratio = r
					best = e
		if best != null:
			var heal_amt := float(best.max_health) * 0.18
			best.health = minf(float(best.max_health), float(best.health) + heal_amt)
			var fb := get_node_or_null("/root/FeedbackService")
			if fb and fb.has_method("show_heal"):
				fb.show_heal(best, heal_amt, "")
			elif best.has_method("show_banner"):
				best.show_banner("+%d" % int(roundf(heal_amt)), Color(0.3, 1.0, 0.45))


func _process_boss_ai(delta: float, target: Node3D) -> void:
	# Enrage a 50% de vida
	if not enraged and max_health > 0.0 and health <= max_health * 0.5:
		enraged = true
		speed *= 1.25
		damage *= 1.2
		show_banner("FÚRIA!", Color(1.0, 0.25, 0.2))
		boss_enraged.emit(self)
	# Imperador Sombrio (tier 4): fase final a 25% de vida
	if is_boss and boss_tier >= 4 and not _final_fury and max_health > 0.0 and health <= max_health * 0.25:
		_final_fury = true
		speed *= 1.15
		damage *= 1.15
		show_banner("FÚRIA FINAL DO IMPERADOR!", Color(1.0, 0.15, 0.45))
		if has_node("/root/Audio"):
			get_node("/root/Audio").play_sfx("boss_fury")
		_summon_adds()
		boss_enraged.emit(self)
	# Golpe em área telegrafado
	if _aoe_casting:
		_aoe_timer -= delta
		if _aoe_ring != null and is_instance_valid(_aoe_ring):
			var total_t := BOSS_NOVA_TELEGRAPH if _aoe_is_nova else BOSS_AOE_TELEGRAPH
			var prog := clampf(1.0 - (_aoe_timer / maxf(0.1, total_t)), 0.0, 1.0)
			var inner := _aoe_ring.get_node_or_null("InnerFill") as Node3D
			if inner != null:
				var fill_s := lerpf(0.18, 1.0, prog)
				inner.scale = Vector3(fill_s, 1.0, fill_s)
			var border := _aoe_ring.get_node_or_null("OuterBorder") as Node3D
			if border != null:
				var pulse := 0.97 + 0.05 * sin(prog * TAU * 4.0)
				border.scale = Vector3(pulse, 1.0, pulse)
		if _aoe_timer <= 0.0:
			_aoe_casting = false
			_clear_aoe_ring()
			var fb_aoe := get_node_or_null("/root/FeedbackService")
			if fb_aoe and fb_aoe.has_method("trigger_camera_shake"):
				fb_aoe.trigger_camera_shake(0.30, 0.22)
			var hit_rad := BOSS_NOVA_RADIUS if _aoe_is_nova else BOSS_AOE_RADIUS
			if is_instance_valid(target) and target.global_position.distance_to(_aoe_pos) <= hit_rad:
				if "invuln_timer" in target and float(target.invuln_timer) > 0.0:
					if fb_aoe and fb_aoe.has_method("show_perfect_dodge"):
						fb_aoe.show_perfect_dodge(target)
					if has_node("/root/SaveManager"):
						get_node("/root/SaveManager").add_stat("esquivas_perfeitas")
					if has_node("/root/Buffs") and get_node("/root/Buffs").has_method("add_buff"):
						get_node("/root/Buffs").add_buff("Esquiva Perfeita", 3.0, {"crit": 0.15, "speed": 0.25})
				elif target.has_method("take_damage"):
					target.take_damage(damage * 2.0, {"kind": "hit"})
			boss_special.emit("aoe")
	else:
		_aoe_cd -= delta
		if _aoe_cd <= 0.0:
			_aoe_cd = 4.2 if _final_fury else (5.5 if enraged else 7.5)
			var use_nova := (boss_tier >= 3 and enraged and randf() < (0.75 if _final_fury else 0.5))
			_start_aoe_telegraph(global_position if use_nova else target.global_position, use_nova)
	# Invocar reforços (a partir do 2º chefe ou em fúria)
	if boss_tier >= 2 or enraged:
		_summon_cd -= delta
		if _summon_cd <= 0.0:
			_summon_cd = 8.0 if _final_fury else 12.0
			_summon_adds()


func _start_aoe_telegraph(pos: Vector3, is_nova: bool = false) -> void:
	_aoe_is_nova = is_nova
	_aoe_casting = true
	_aoe_timer = BOSS_NOVA_TELEGRAPH if is_nova else BOSS_AOE_TELEGRAPH
	_aoe_pos = Vector3(pos.x, 0.1, pos.z)
	_clear_aoe_ring()
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var rad := BOSS_NOVA_RADIUS if is_nova else BOSS_AOE_RADIUS
	var root_ring := Node3D.new()
	root_ring.name = "BossAoeTelegraph"
	root_ring.position = _aoe_pos
	# Borda externa fixa indicando o raio exato de perigo
	var border := MeshInstance3D.new()
	border.name = "OuterBorder"
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.2, rad - 0.16)
	torus.outer_radius = rad
	border.mesh = torus
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.82, 0.30, 1.0, 0.92) if is_nova else Color(1.0, 0.26, 0.18, 0.92)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.emission_enabled = true
	bmat.emission = Color(0.85, 0.28, 1.0) if is_nova else Color(1.0, 0.18, 0.10)
	bmat.emission_energy_multiplier = 3.2
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	border.material_override = bmat
	root_ring.add_child(border)
	# Disco interno que cresce até preencher a borda no momento do impacto
	var inner := MeshInstance3D.new()
	inner.name = "InnerFill"
	var cyl := CylinderMesh.new()
	cyl.top_radius = rad
	cyl.bottom_radius = rad
	cyl.height = 0.05
	inner.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.18, 0.98, 0.34) if is_nova else Color(1.0, 0.15, 0.15, 0.32)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.75, 0.20, 1.0) if is_nova else Color(0.95, 0.12, 0.12)
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner.material_override = mat
	inner.scale = Vector3(0.18, 1.0, 0.18)
	root_ring.add_child(inner)
	get_tree().current_scene.add_child(root_ring)
	_aoe_ring = root_ring
	show_banner("NOVA SOMBRIA!" if is_nova else "GOLPE EM ÁREA!", Color(0.85, 0.35, 1.0) if is_nova else Color(1.0, 0.55, 0.2))
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("boss_telegraph")


func _clear_aoe_ring() -> void:
	if _aoe_ring != null and is_instance_valid(_aoe_ring):
		_aoe_ring.queue_free()
	_aoe_ring = null


func _clear_elite_ring() -> void:
	if _elite_ring != null and is_instance_valid(_elite_ring):
		_elite_ring.queue_free()
	_elite_ring = null
	if _arcane_ring != null and is_instance_valid(_arcane_ring):
		_arcane_ring.queue_free()
	_arcane_ring = null


func _elite_lifesteal(dealt: float) -> void:
	if not is_elite or elite_kind != "vampirico" or _dead or dealt <= 0.0:
		return
	var before := health
	health = minf(max_health, health + dealt * 0.6)
	if health - before >= 1.0:
		var fb := get_node_or_null("/root/FeedbackService")
		if fb and fb.has_method("show_heal"):
			fb.show_heal(self, health - before, "")


## Elite Arcano: explosão curta ao redor de si, telegrafada por um anel dourado.
func _elite_arcane_burst() -> void:
	if _dead or not is_inside_tree() or get_tree().current_scene == null:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty() or global_position.distance_to(players[0].global_position) > 6.0:
		return
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.3
	torus.outer_radius = 2.6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.3, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.65, 0.1)
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.position = Vector3(global_position.x, 0.08, global_position.z)
	if _arcane_ring != null and is_instance_valid(_arcane_ring):
		_arcane_ring.queue_free()
	get_tree().current_scene.add_child(ring)
	_arcane_ring = ring
	show_banner("EXPLOSÃO ARCANA!", Color(1.0, 0.82, 0.35))
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("elite_arcane")
	await get_tree().create_timer(0.9).timeout
	if is_instance_valid(ring):
		ring.queue_free()
	if _arcane_ring == ring:
		_arcane_ring = null
	if _dead or not is_inside_tree():
		return
	players = get_tree().get_nodes_in_group("player")
	if players.is_empty() or not is_instance_valid(players[0]):
		return
	var t = players[0]
	if global_position.distance_to(t.global_position) <= 2.6 and t.has_method("take_damage"):
		if "invuln_timer" in t and float(t.invuln_timer) > 0.0:
			var fb := get_node_or_null("/root/FeedbackService")
			if fb and fb.has_method("show_perfect_dodge"):
				fb.show_perfect_dodge(t)
		else:
			t.take_damage(damage * 1.2, {"kind": "hit"})


func _add_emperor_aura() -> void:
	if not is_inside_tree() or get_node_or_null("EmperorAura") != null:
		return
	var aura := Node3D.new()
	aura.name = "EmperorAura"
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.25
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.25, 1.0, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.15, 1.0)
	mat.emission_energy_multiplier = 3.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.position = Vector3(0, 0.04, 0)
	aura.add_child(ring)
	var lbl := Label3D.new()
	lbl.text = "IMPERADOR SOMBRIO"
	lbl.font_size = 56
	lbl.outline_size = 12
	lbl.modulate = Color(0.9, 0.65, 1.0)
	lbl.outline_modulate = Color(0.1, 0.0, 0.18)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = Vector3(0, 1.9, 0)
	aura.add_child(lbl)
	add_child(aura)


func make_elite() -> void:
	if is_boss or is_elite:
		return
	is_elite = true
	max_health = roundf(max_health * 1.55)
	health = max_health
	damage = roundf(damage * 1.25)
	scale = Vector3(1.24, 1.24, 1.24)
	var kinds := ["guardiao", "veloz", "vampirico", "arcano"]
	elite_kind = kinds[randi() % kinds.size()]
	match elite_kind:
		"guardiao":
			max_health = roundf(max_health * 1.30)
			health = max_health
		"veloz":
			speed *= 1.40
		"vampirico":
			damage = roundf(damage * 1.10)
		"arcano":
			_elite_nova_cd = 5.0
	var kind_nome := str(ELITE_KINDS[elite_kind]["nome"])
	if variety_name != "":
		variety_name = "[ELITE %s] %s" % [kind_nome.to_upper(), variety_name]
	else:
		variety_name = "[ELITE] " + kind_nome
	var ring := Node3D.new()
	ring.name = "EliteAura"
	# Anel externo brilhante no chão
	var disc := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.78
	torus.outer_radius = 1.12
	disc.mesh = torus
	var mat := StandardMaterial3D.new()
	var kcol: Color = ELITE_KINDS[elite_kind]["cor"]
	var kemis: Color = ELITE_KINDS[elite_kind]["emissao"]
	mat.albedo_color = Color(kcol.r, kcol.g, kcol.b, 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = kemis
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = mat
	disc.position = Vector3(0, 0.05, 0)
	ring.add_child(disc)
	# Coluna de luz translúcida ao redor do corpo
	var col := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.86
	cyl.bottom_radius = 0.98
	cyl.height = 1.7
	cyl.cap_top = false
	cyl.cap_bottom = false
	col.mesh = cyl
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(kcol.r, kcol.g, kcol.b, 0.22)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.emission_enabled = true
	cmat.emission = kemis
	cmat.emission_energy_multiplier = 2.2
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	col.material_override = cmat
	col.position = Vector3(0, 0.85, 0)
	ring.add_child(col)
	# Rótulo "ELITE" acima da cabeça
	var lbl := Label3D.new()
	lbl.name = "EliteLabel"
	lbl.text = "ELITE " + str(ELITE_KINDS[elite_kind]["nome"]).to_upper()
	lbl.font_size = 64
	lbl.outline_size = 14
	lbl.modulate = kcol.lightened(0.25)
	lbl.outline_modulate = Color(0.15, 0.02, 0.25)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = Vector3(0, 2.15, 0)
	ring.add_child(lbl)
	ring.position = Vector3.ZERO
	add_child(ring)
	_elite_ring = ring
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("elite_spawn")


func _summon_adds() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	if get_tree().get_nodes_in_group("enemies").size() >= 7:
		return
	show_banner("INVOCAR!", Color(0.85, 0.35, 1.0))
	boss_special.emit("summon")
	var w := current_wave()
	var base_ang := randf() * TAU
	var add_count := 3 if _final_fury else 2
	for i in add_count:
		var minion := CharacterBody3D.new()
		minion.set_script(load("res://scripts/systems/Enemy.gd"))
		minion.max_health = maxf(25.0, max_health * 0.1)
		minion.health = minion.max_health
		minion.damage = maxf(4.0, damage * 0.45)
		minion.speed = 2.6
		var ang := base_ang + float(i) * (TAU / float(add_count))
		var spawn_pos := global_position + Vector3(cos(ang) * 2.8, 0.0, sin(ang) * 2.8)
		spawn_pos.x = clampf(spawn_pos.x, -22.5, 22.5)
		spawn_pos.z = clampf(spawn_pos.z, -22.5, 22.5)
		minion.position = spawn_pos
		minion.set_meta("wave", w)
		minion.set_meta("is_boss", false)
		get_tree().current_scene.add_child(minion)


func _update_status(delta: float) -> void:
	if poison_timer > 0.0:
		poison_timer -= delta
		_poison_tick += delta
		if _poison_tick >= 0.5:
			var d := poison_dps * _poison_tick
			_poison_tick = 0.0
			health -= d
			var fb_p := get_node_or_null("/root/FeedbackService")
			if fb_p and fb_p.has_method("show_poison_tick"):
				fb_p.show_poison_tick(self, d)
			else:
				show_damage(d, false, Color(0.45, 0.95, 0.35))
			if health <= 0:
				_killed_by_skill = true
				die()
				return
		if poison_timer <= 0.0:
			poison_dps = 0.0


func apply_stun(duration: float) -> void:
	stun_timer = max(stun_timer, duration)


func apply_poison(dps: float, duration: float) -> void:
	poison_dps = max(poison_dps, dps)
	poison_timer = max(poison_timer, duration)


func is_stunned() -> bool:
	return stun_timer > 0.0


func receber_golpe_combate(amount: float, opts: Dictionary = {}) -> void:
	var kb: Vector3 = opts.get("knockback_from", Vector3.ZERO) if opts.get("knockback_from", Vector3.ZERO) is Vector3 else Vector3.ZERO
	take_damage(amount, bool(opts.get("is_crit", false)), kb, bool(opts.get("from_skill", false)), bool(opts.get("is_aoe", false)), opts)


func take_damage(amount: float, is_crit: bool = false, knockback_from: Vector3 = Vector3.ZERO, from_skill: bool = false, is_aoe: bool = false, opts: Dictionary = {}) -> void:
	if _dead:
		return
	var combat := _CombatSys.atual(self)
	var dano := amount
	if combat != null and combat.has_method("resolver_contra_inimigo"):
		var hit_opts := opts.duplicate(true)
		if not hit_opts.has("kind"):
			hit_opts["kind"] = "hit"
		# SkillSystem já rolou crítico e aplicou o multiplicador antigo (2x).
		if from_skill or is_crit or bool(opts.get("crit_resolvido", false)):
			hit_opts["crit_resolvido"] = true
			hit_opts["is_crit"] = is_crit
			hit_opts["crit_ja_aplicado"] = is_crit
		elif not hit_opts.has("crit_resolvido"):
			hit_opts["crit_resolvido"] = false
		var res: Dictionary = combat.resolver_contra_inimigo(self, amount, hit_opts)
		if bool(res.get("esquivou", false)):
			show_banner("ESQUIVA", Color(0.7, 0.9, 1.0))
			return
		dano = float(res.get("dano_vida", amount))
		is_crit = bool(res.get("critico", is_crit))
		var jogador: Node = opts.get("atacante", null)
		if jogador == null and is_inside_tree():
			var players := get_tree().get_nodes_in_group("player")
			if not players.is_empty():
				jogador = players[0]
		if combat.has_method("apos_dano_em_inimigo"):
			combat.apos_dano_em_inimigo(jogador, dano)
	health -= dano
	amount = dano
	_flash_timer = 0.12
	if knockback_from != Vector3.ZERO:
		var push := global_position - knockback_from
		push.y = 0.0
		if push.length() > 0.01:
			var force := 2.4 if is_boss else (6.5 if is_crit else 5.5)
			_knockback_vel = push.normalized() * force
	var fb := get_node_or_null("/root/FeedbackService")
	if fb and fb.has_method("show_damage"):
		fb.show_damage(self, amount, is_crit, is_aoe, false)
	else:
		show_damage(amount, is_crit)
	_VisualBridge.play_hit(self)
	var flash_col := Color(1.0, 0.92, 0.55) if is_crit else Color(1.0, 0.85, 0.72)
	if fb and fb.has_method("flash_entity"):
		fb.flash_entity(self, flash_col, 0.14)
	else:
		_VisualBridge.hit_flash(self, 0.14, flash_col)
	if is_boss and is_crit and fb and fb.has_method("trigger_camera_shake"):
		fb.trigger_camera_shake(0.24, 0.18)
	_VisualBridge.play_fx("hit_spark", global_position + Vector3(0, 0.8, 0))
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("crit" if is_crit else "hit")
	if health <= 0:
		_killed_by_skill = from_skill
		die()


func show_damage(amount: float, is_crit: bool = false, custom_color: Color = Color.TRANSPARENT) -> void:
	if not is_inside_tree():
		return
	var fb := get_node_or_null("/root/FeedbackService")
	if fb:
		if custom_color.a > 0.0:
			fb.spawn_floating(self, str(maxi(1, int(roundf(amount)))), custom_color, 48, 2.2, 0.58, 1.1)
		else:
			fb.show_damage(self, amount, is_crit, false, false)


func show_banner(txt: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var fb := get_node_or_null("/root/FeedbackService")
	if fb and fb.has_method("show_banner"):
		fb.show_banner(self, txt, color)


func die() -> void:
	if _dead:
		return
	_dead = true
	_clear_aoe_ring()
	_clear_elite_ring()
	var wave := current_wave()
	if is_elite:
		if has_node("/root/SaveManager"):
			get_node("/root/SaveManager").add_stat("elites_total")
		if has_node("/root/DailyMissions") and get_node("/root/DailyMissions").has_method("report_elite"):
			get_node("/root/DailyMissions").report_elite()
		var fb_e := get_node_or_null("/root/FeedbackService")
		if fb_e and fb_e.has_method("show_banner"):
			var kn := str(ELITE_KINDS.get(elite_kind, {}).get("nome", ""))
			fb_e.show_banner(self, "ELITE DERROTADO!" if kn == "" else "ELITE %s DERROTADO!" % kn.to_upper(), Color(1.0, 0.8, 0.3))
	if has_node("/root/Progression"):
		var xp_val := (4 + wave * 2) * (2 if is_elite else 1)
		get_node("/root/Progression").add_xp(xp_val)
	if has_node("/root/DailyMissions"):
		get_node("/root/DailyMissions").report_kill()
	if has_node("/root/GameFlow"):
		get_node("/root/GameFlow").report_kill(is_boss, _killed_by_skill, is_elite)
	_drop_loot(wave)
	remove_from_group("enemies")
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	_VisualBridge.play_death(self)
	_VisualBridge.play_fx("death_burst", global_position + Vector3(0, 0.7, 0))
	var fb_d := get_node_or_null("/root/FeedbackService")
	if fb_d and fb_d.has_method("dissolve_entity"):
		fb_d.dissolve_entity(self, 0.40, Color(1.0, 0.72, 0.25), queue_free)
	elif is_inside_tree():
		var tw := create_tween()
		tw.tween_method(func(v: float): _VisualBridge.set_dissolve(self, v, Color(1.0, 0.72, 0.25)), 0.0, 1.0, 0.40)
		tw.tween_callback(queue_free)
	else:
		queue_free()


func current_wave() -> int:
	if has_meta("wave"):
		return int(get_meta("wave"))
	if is_inside_tree():
		var waves := get_tree().get_nodes_in_group("wave_manager")
		if not waves.is_empty() and "wave" in waves[0]:
			return int(waves[0].wave)
	return 1


## Loot por morte: ouro, equipamentos, poções e materiais de forja.
func _drop_loot(wave: int) -> void:
	if _loot_dropped:
		return
	_loot_dropped = true
	if not has_node("/root/Loot") or not has_node("/root/SaveManager"):
		return
	var loot = get_node("/root/Loot")
	if not loot.has_method("roll_kill_drops"):
		return
	var boss := is_boss or bool(get_meta("is_boss", false))
	var drops: Array = loot.roll_kill_drops(wave, boss or is_elite)
	var s = get_node("/root/SaveManager")
	var gold_ganho := 0
	for d in drops:
		if d.tipo == "ouro":
			s.save_data.ouro += d.quantidade
			gold_ganho += int(d.quantidade)
		elif d.tipo == "item":
			if not (s.save_data.get("inv", null) is Array):
				s.save_data.inv = []
			s.save_data.inv.append(d.item)
			var fb_l := get_node_or_null("/root/FeedbackService")
			if fb_l and fb_l.has_method("show_loot") and d.item is Dictionary:
				fb_l.show_loot(self, str(d.item.get("nome", "Item")), str(d.item.get("raridade", "comum")))
	# Materiais de forja: inimigos comuns (12% pedra), chefes sempre derrubam materiais
	if not (s.save_data.get("mat", null) is Dictionary):
		s.save_data["mat"] = {}
	var mats: Dictionary = s.save_data["mat"]
	if boss:
		mats["pedra"] = int(mats.get("pedra", 0)) + 2
		mats["frag"] = int(mats.get("frag", 0)) + 1
		if wave >= 10:
			mats["perola"] = int(mats.get("perola", 0)) + 1
		if wave >= 15:
			mats["essencia"] = int(mats.get("essencia", 0)) + 1
	elif is_elite:
		mats["pedra"] = int(mats.get("pedra", 0)) + 1
		if randf() < 0.5:
			mats["frag"] = int(mats.get("frag", 0)) + 1
	elif randf() < 0.12:
		mats["pedra"] = int(mats.get("pedra", 0)) + 1
	# Poções
	var chance := 0.35 if boss else (0.30 if is_elite else 0.06)
	if randf() < chance and has_node("/root/Consumables"):
		var c = get_node("/root/Consumables")
		if c.has_method("add_potion"):
			var pocao := "mana" if randf() < 0.4 else "vida"
			c.add_potion(pocao)
			if has_node("/root/GameFlow"):
				get_node("/root/GameFlow").report_potion()
	if not drops.is_empty() or boss:
		s.store()
	if gold_ganho > 0 and has_node("/root/DailyMissions"):
		get_node("/root/DailyMissions").report_gold(gold_ganho)
