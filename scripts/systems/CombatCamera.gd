extends Camera3D
# CombatCamera — câmera de combate com seguimento suave, look-ahead de movimento,
# recuo contra colisão de cenário e zoom suave durante batalhas contra chefes.

const BASE_OFFSET := Vector3(0.0, 5.2, 7.8)
const BOSS_ZOOM_MULT := 1.24
const LOOK_AHEAD_DIST := 1.15
const FOLLOW_SPEED := 7.5
const ZOOM_SPEED := 3.5

var _target: Node3D = null
var _look_ahead: Vector3 = Vector3.ZERO
var _current_zoom: float = 1.0
var _initialized: bool = false


func _ready() -> void:
	setup(get_parent() as Node3D)


func setup(target: Node3D) -> void:
	_target = target
	top_level = true
	set_physics_process(true)
	if _target != null and is_instance_valid(_target) and _target.is_inside_tree():
		global_position = _target.global_position + BASE_OFFSET
		look_at(_target.global_position + Vector3(0.0, 0.8, 0.0), Vector3.UP)
		_initialized = true


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target) or not _target.is_inside_tree():
		var players := get_tree().get_nodes_in_group("player") if is_inside_tree() else []
		if not players.is_empty() and players[0] is Node3D:
			_target = players[0] as Node3D
		else:
			return

	var reduce_motion := false
	var st := get_node_or_null("/root/Settings")
	if st != null and "reduce_motion" in st:
		reduce_motion = bool(st.reduce_motion)

	# 1. Look-ahead na direção do movimento do jogador
	var desired_ahead := Vector3.ZERO
	if not reduce_motion and _target is CharacterBody3D:
		var vel: Vector3 = (_target as CharacterBody3D).velocity
		vel.y = 0.0
		if vel.length() > 0.35:
			desired_ahead = vel.normalized() * LOOK_AHEAD_DIST
	_look_ahead = _look_ahead.lerp(desired_ahead, clampf(delta * 5.0, 0.0, 1.0))

	# 2. Zoom suave quando há chefe ativo
	var has_boss := not get_tree().get_nodes_in_group("bosses").is_empty()
	var target_zoom := BOSS_ZOOM_MULT if has_boss else 1.0
	_current_zoom = lerpf(_current_zoom, target_zoom, clampf(delta * ZOOM_SPEED, 0.0, 1.0))

	var focus := _target.global_position + Vector3(0.0, 0.8, 0.0) + _look_ahead
	var desired_pos := _target.global_position + _look_ahead + BASE_OFFSET * _current_zoom

	# 3. Colisão de câmera com geometria estática (evita paredes/pilares bloquearem a visão)
	var world := get_world_3d()
	if world != null and world.direct_space_state != null:
		var query := PhysicsRayQueryParameters3D.create(focus, desired_pos)
		query.collide_with_areas = false
		var exclude: Array[RID] = []
		if _target is CollisionObject3D:
			exclude.append((_target as CollisionObject3D).get_rid())
		for grp in ["enemies", "bosses", "player"]:
			for n in get_tree().get_nodes_in_group(grp):
				if n is CollisionObject3D:
					exclude.append((n as CollisionObject3D).get_rid())
		query.exclude = exclude
		var hit := world.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit.get("position", desired_pos)
			var dir_back := (focus - desired_pos).normalized()
			if hit_pos.y > 0.4:
				desired_pos = hit_pos + dir_back * 0.45

	if not _initialized:
		global_position = desired_pos
		_initialized = true
	else:
		global_position = global_position.lerp(desired_pos, clampf(delta * FOLLOW_SPEED, 0.0, 1.0))

	if global_position.distance_to(focus) > 0.1:
		look_at(focus, Vector3.UP)
