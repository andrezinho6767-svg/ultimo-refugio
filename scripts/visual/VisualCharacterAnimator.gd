class_name VisualCharacterAnimator
extends Node3D

# ============================================================================
# Último Refúgio 3D — Animador Visual-Only com Suporte a AnimationPlayer (v8)
# - Se o modelo .glb possuir AnimationPlayer, dirige os clipes reais
#   (idle, walk, run, attack, hit, death, spawn) com crossfade suave e
#   LoopOnce para attack/hit/death/spawn.
# - Mantém animação procedural como fallback caso o modelo não tenha clipes.
# - Mantém hit_flash, VisualFX automáticos e troca de classe ao vivo no Lobby.
# ============================================================================

var anim_player: AnimationPlayer
var clip_map: Dictionary = {} # {"idle": "Idle", "walk": "Walking_A", "run": "Running_A", "attack": "...", "hit": "Hit_A", "death": "Death_A", "spawn": "..."}
var model_forward_offset: float = PI # KayKit olha para +Z; Godot look_at() olha para -Z

# Referências procedurais (usadas apenas se anim_player == null)
var body_pivot: Node3D
var head_node: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var cape_node: Node3D
var aura_ring: Node3D

var is_hero: bool = false
var is_lobby: bool = false
var is_boss: bool = false
var base_body_pitch: float = 0.0
var tracked_class: String = ""
var tracked_variety: String = ""
var quality_preset: int = 2

var _time: float = 0.0
var _last_parent_pos: Vector3 = Vector3.ZERO
var _has_last_pos: bool = false
var _last_health: float = -1.0
var _last_shield_t: float = 0.0
var _last_def_t: float = 0.0
var _last_dash_t: float = 0.0
var _last_level: int = -1
var _walk_phase: float = 0.0
var _attack_t: float = 0.0
var _recoil_t: float = 0.0
var _oneshot_timer: float = 0.0
var _current_clip: String = ""
var _collapsed: bool = false
var _lobby_check_accum: float = 0.0
var _skin_mats: Array[ShaderMaterial] = []
var _idle_seed: float = 0.0


func register_material(mat: Material) -> void:
	if mat is ShaderMaterial:
		_skin_mats.append(mat as ShaderMaterial)


func bind_animation_player(ap: AnimationPlayer, clips: Dictionary) -> void:
	anim_player = ap
	clip_map = clips
	if anim_player == null:
		return
	# Configura LoopLinear nos clipes contínuos e LoopNone nos one-shots
	for k in ["idle", "walk", "run"]:
		var cname := String(clip_map.get(k, ""))
		if not cname.is_empty() and anim_player.has_animation(cname):
			anim_player.get_animation(cname).loop_mode = Animation.LOOP_LINEAR
	for k in ["attack", "hit", "death", "spawn"]:
		var cname := String(clip_map.get(k, ""))
		if not cname.is_empty() and anim_player.has_animation(cname):
			anim_player.get_animation(cname).loop_mode = Animation.LOOP_NONE
	# Toca spawn se for inimigo com clipe de spawn, senão idle
	var spawn_c := String(clip_map.get("spawn", ""))
	if not is_hero and not is_lobby and not spawn_c.is_empty() and anim_player.has_animation(spawn_c):
		_play_oneshot("spawn", 0.55)
	else:
		_play_loop("idle")
		# v17: Dessincroniza fase do idle entre instâncias para eliminar movimento robótico em uníssono
		var ic := String(clip_map.get("idle", ""))
		if not ic.is_empty() and anim_player.has_animation(ic):
			var alen := anim_player.get_animation(ic).length
			if alen > 0.2:
				anim_player.seek(fmod(float(get_instance_id() % 97) * 0.17, alen), true)


func _play_loop(key: String, blend: float = 0.22) -> void:
	if anim_player == null or _oneshot_timer > 0.0 or _collapsed:
		return
	var cname := String(clip_map.get(key, ""))
	if cname.is_empty() or not anim_player.has_animation(cname):
		cname = String(clip_map.get("idle", ""))
	if cname.is_empty() or not anim_player.has_animation(cname):
		return
	if _current_clip != cname or not anim_player.is_playing():
		anim_player.play(cname, blend)
		_current_clip = cname


func _play_oneshot(key: String, fallback_dur: float = 0.45) -> void:
	if anim_player == null:
		return
	var cname := String(clip_map.get(key, ""))
	if cname.is_empty() or not anim_player.has_animation(cname):
		return
	anim_player.speed_scale = 1.0
	anim_player.play(cname, 0.10)
	_current_clip = cname
	var anim_res := anim_player.get_animation(cname)
	_oneshot_timer = minf(anim_res.length, 1.2) if anim_res != null else fallback_dur


func set_dissolve(amount: float) -> void:
	for m in _skin_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("dissolve_amount", clampf(amount, 0.0, 1.0))


func play_attack_swing() -> void:
	_attack_t = 1.0
	_play_oneshot("attack", 0.45)
	if is_inside_tree():
		# v17: Antecipação de golpe (coil-back + inclinação) seguida de impacto e retorno elástico
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(self, "scale", Vector3(0.92, 1.09, 0.92), 0.06).set_trans(Tween.TRANS_SINE)
		tw.tween_property(self, "rotation:x", -0.11, 0.06).set_trans(Tween.TRANS_SINE)
		tw.chain().set_parallel(true)
		tw.tween_property(self, "scale", Vector3(1.09, 0.93, 1.09), 0.08).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(self, "rotation:x", 0.12, 0.08).set_trans(Tween.TRANS_QUAD)
		tw.chain().set_parallel(true)
		tw.tween_property(self, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "rotation:x", 0.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func start_spawn_dissolve(duration: float = 0.38) -> void:
	if not is_inside_tree():
		return
	scale = Vector3(0.84, 0.84, 0.84)
	var stw := create_tween()
	stw.tween_property(self, "scale", Vector3.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _skin_mats.is_empty():
		return
	set_dissolve(0.88)
	var tw := create_tween()
	tw.tween_method(Callable(self, "set_dissolve"), 0.88, 0.0, duration)


func _ready() -> void:
	_idle_seed = fmod(float(get_instance_id() % 997) * 0.37, TAU)
	var p := get_parent() as Node3D
	if p != null:
		_last_parent_pos = p.global_position
		_has_last_pos = true
		var h = p.get("health")
		if h is float or h is int:
			_last_health = float(h)
	if is_hero and has_node("/root/SaveManager"):
		var sd = get_node("/root/SaveManager").get("save_data")
		if sd is Dictionary:
			_last_level = int(sd.get("nivel", 1))


func _process(delta: float) -> void:
	_time += delta
	_apply_idle_breath_v18(delta)
	if _oneshot_timer > 0.0:
		_oneshot_timer = maxf(_oneshot_timer - delta, 0.0)
		if _oneshot_timer <= 0.0 and not _collapsed:
			_current_clip = ""
	var parent := get_parent() as Node3D
	if parent == null:
		return

	# 1. Lobby: acompanha troca de classe em tempo real
	if is_lobby and is_hero:
		_lobby_check_accum += delta
		if _lobby_check_accum >= 0.15:
			_lobby_check_accum = 0.0
			var sk_scr := load("res://scripts/visual/VisualCharacterSkins.gd")
			if sk_scr != null:
				var cur_cls: String = String(sk_scr.call("detect_hero_class", parent))
				if cur_cls != tracked_class:
					sk_scr.call("attach_hero_skin", parent, cur_cls, quality_preset, true)
					return

	# 2. Detecção visual-only de dano, morte, habilidades e level-up
	var fx_scr := load("res://scripts/visual/VisualFX.gd")
	var h_val = parent.get("health")
	if h_val is float or h_val is int:
		var hf := float(h_val)
		if _last_health >= 0.0 and hf < _last_health - 0.1:
			_recoil_t = 1.0
			_trigger_local_hit_flash()
			if not _collapsed:
				_play_oneshot("hit", 0.30)
			if fx_scr != null:
				fx_scr.call("play", "hit_spark", parent.global_position)
				if not is_hero:
					fx_scr.call("play", "slash_arc", parent.global_position)
		if not _collapsed and (hf <= 0.0 or parent.get("_dead") == true or parent.get("is_dead") == true):
			_collapsed = true
			if fx_scr != null:
				fx_scr.call("play", "death_burst", parent.global_position)
			_play_death()
		_last_health = hf

	if is_hero and not is_lobby:
		var sh_t := float(parent.get("shield_timer")) if parent.get("shield_timer") != null else 0.0
		var df_t := float(parent.get("defense_buff_timer")) if parent.get("defense_buff_timer") != null else 0.0
		var ds_t := float(parent.get("_dash_timer")) if parent.get("_dash_timer") != null else 0.0
		if (sh_t > _last_shield_t + 0.2) or (df_t > _last_def_t + 0.2):
			play_attack_swing()
			if fx_scr != null:
				fx_scr.call("play", "skill_cast", parent.global_position)
		if ds_t > _last_dash_t + 0.05:
			play_attack_swing()
			if fx_scr != null:
				fx_scr.call("play", "slash_arc", parent.global_position, {"yaw": parent.rotation.y})
		_last_shield_t = sh_t
		_last_def_t = df_t
		_last_dash_t = ds_t

		if has_node("/root/SaveManager"):
			var sd = get_node("/root/SaveManager").get("save_data")
			if sd is Dictionary:
				var lv := int(sd.get("nivel", _last_level))
				if _last_level > 0 and lv > _last_level and fx_scr != null:
					fx_scr.call("play", "level_up", parent.global_position)
				_last_level = lv

	if aura_ring != null:
		aura_ring.rotation.y += delta * 1.4
		var ps := 1.0 + sin(_time * 3.5) * 0.08
		aura_ring.scale = Vector3(ps, 1.0, ps)

	if _collapsed:
		return

	# 3. Velocidade e orientação
	var speed := 0.0
	var move_dir := Vector3.ZERO
	if parent is CharacterBody3D:
		var vel: Vector3 = (parent as CharacterBody3D).velocity
		vel.y = 0.0
		speed = vel.length()
		if speed > 0.15:
			move_dir = vel.normalized()
	if speed < 0.05 and _has_last_pos and delta > 0.0001:
		var diff: Vector3 = parent.global_position - _last_parent_pos
		diff.y = 0.0
		speed = diff.length() / delta
		if speed > 0.15:
			move_dir = diff.normalized()
	_last_parent_pos = parent.global_position

	if not is_hero and move_dir.length_squared() > 0.01:
		var target_yaw: float = atan2(move_dir.x, move_dir.z) + (0.0 if anim_player != null else PI)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 9.0, 0.0, 1.0))

	# 4. Se tem AnimationPlayer real, dirige os clipes esqueléticos com speed_scale sincronizado e variação de idle!
	if anim_player != null:
		if _oneshot_timer <= 0.0:
			if speed > 2.9:
				_play_loop("run", 0.20)
				anim_player.speed_scale = clampf(speed / 4.2, 0.82, 1.50)
			elif speed > 0.22:
				_play_loop("walk", 0.22)
				anim_player.speed_scale = clampf(speed / 2.6, 0.72, 1.45)
			else:
				_play_loop("idle", 0.28)
				# Pequena variação orgânica na respiração/cadência do idle
				anim_player.speed_scale = 0.90 + sin(_time * 0.75 + _idle_seed) * 0.12
				if is_lobby:
					rotation.y = sin(_time * 0.65) * 0.14
		return

	# 5. Fallback procedural (somente se modelo não tiver AnimationPlayer)
	var walk_t: float = clampf(speed / 3.8, 0.0, 1.0)
	_walk_phase += delta * (7.5 + walk_t * 6.0) if walk_t > 0.08 else delta * 2.1
	_attack_t = maxf(_attack_t - delta * 4.5, 0.0)
	_recoil_t = maxf(_recoil_t - delta * 6.0, 0.0)
	var swing: float = sin(_walk_phase) * 0.62 * walk_t
	var atk_swing: float = sin(_attack_t * PI) * 1.45
	var bob: float = absf(sin(_walk_phase)) * 0.085 * walk_t + sin(_time * 2.6) * 0.022 * (1.0 - walk_t)
	if body_pivot != null:
		body_pivot.position.y = bob
		body_pivot.rotation.x = base_body_pitch + walk_t * 0.10 - _recoil_t * 0.24
	if left_leg != null: left_leg.rotation.x = swing
	if right_leg != null: right_leg.rotation.x = -swing
	if left_arm != null: left_arm.rotation.x = -swing * 0.85
	if right_arm != null: right_arm.rotation.x = swing * 0.85 - atk_swing
	if cape_node != null: cape_node.rotation.x = 0.16 + walk_t * 0.34 + sin(_time * 3.8) * 0.09
	if head_node != null: head_node.rotation.y = sin(_time * 1.3) * 0.08 * (1.0 - walk_t)


func _play_death() -> void:
	if anim_player != null:
		_play_oneshot("death", 0.8)
	elif body_pivot != null:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(body_pivot, "rotation:x", -1.45, 0.26)
		tw.tween_property(body_pivot, "position:y", -0.35, 0.26)
	if is_inside_tree() and not _skin_mats.is_empty():
		var dtw := create_tween()
		dtw.tween_interval(0.18)
		dtw.tween_method(Callable(self, "set_dissolve"), 0.0, 1.0, 0.62)


func _trigger_local_hit_flash() -> void:
	if not is_inside_tree():
		return
	# Squash sutil no impacto retornando suavemente à escala exata (1,1,1)
	# v17: Reação de impacto com recuo de tronco + squash-and-stretch
	scale = Vector3(1.12, 0.86, 1.12)
	rotation.x = -0.14
	var stw := create_tween()
	stw.set_parallel(true)
	stw.tween_property(self, "scale", Vector3.ONE, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stw.tween_property(self, "rotation:x", 0.0, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _skin_mats.is_empty():
		return
	for m in _skin_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("hit_flash_color", Color(1.0, 0.94, 0.78))
			m.set_shader_parameter("hit_flash", 1.0)
	var tw := create_tween()
	tw.set_parallel(true)
	for m in _skin_mats:
		if is_instance_valid(m):
			tw.tween_method(func(v: float) -> void:
				if is_instance_valid(m):
					m.set_shader_parameter("hit_flash", v)
			, 1.0, 0.0, 0.14)


var _v18_breath_t: float = 0.0

func _apply_idle_breath_v18(delta: float) -> void:
	# v18: Respiração orgânica sutil em idle/Lobby + rotação suave de runas orbitais do Mago/Taoísta
	_v18_breath_t += delta
	var sig := find_child("HeroSignatureV18", true, false) as Node3D
	if sig != null and sig.get_child_count() >= 3:
		sig.rotation.y = sin(_v18_breath_t * 0.9) * 0.24
		sig.position.y = sin(_v18_breath_t * 2.4) * 0.038
