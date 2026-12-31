extends Node
const _VisualBridge := preload("res://scripts/systems/VisualBridge.gd")
# FeedbackService (autoload) — serviço unificado de feedback visual de combate:
#  - Números flutuantes 3D com pool reutilizável, empilhamento sem sobreposição,
#    código de cores padronizado e formatação inteira (sem ".0").
#  - Cobertura total: jogador, inimigos, chefes, veneno (DoT), AoE, absorção de escudo,
#    cura, mana, esquiva, crítico e banners de habilidades.
#  - Hit-stop breve no impacto, tremor de câmera em críticos/golpes de chefe,
#    hit flash e dissolve garantidos em modelos KayKit e procedurais.

const MAX_POOL := 48
const STACK_WINDOW_MS := 650

const COL_DAMAGE := Color(1.0, 0.96, 0.86)
const COL_CRIT := Color(1.0, 0.68, 0.14)
const COL_AOE := Color(1.0, 0.82, 0.34)
const COL_POISON := Color(0.42, 0.96, 0.34)
const COL_PLAYER_HIT := Color(1.0, 0.34, 0.32)
const COL_SHIELD := Color(0.42, 0.88, 1.0)
const COL_HEAL := Color(0.32, 1.0, 0.46)
const COL_MANA := Color(0.38, 0.72, 1.0)
const COL_DODGE := Color(0.55, 0.94, 1.0)

const X_OFFSETS := [0.0, 0.28, -0.28, 0.46, -0.46, 0.16, -0.16]

var _pool: Array[Label3D] = []
var _active: Array[Label3D] = []
var _pool_scene: Node = null
var _stack_tracker: Dictionary = {} # target_id -> {"count": int, "last_ms": int}

# Camera shake
var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0
var _shake_timer: float = 0.0
var _shake_cam: Camera3D = null

# Hit-stop (restaurado por relógio real para nunca travar Engine.time_scale)
var _hitstop_end_ms: int = 0
var _hitstop_active: bool = false

# Métricas para validação automatizada
var stats: Dictionary = {
	"spawned": 0,
	"reused": 0,
	"damage": 0,
	"crit": 0,
	"aoe": 0,
	"poison": 0,
	"heal": 0,
	"mana": 0,
	"shield": 0,
	"dodge": 0,
	"banner": 0,
	"hit_stop": 0,
	"camera_shake": 0,
	"hit_flash": 0,
	"dissolve": 0,
	"loot": 0,
	"perfect_dodge": 0,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_restore_hit_stop()
	_reset_camera_shake()
	clear_pool()


func reset_stats() -> void:
	for k in stats.keys():
		stats[k] = 0


func _process(delta: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var cur := tree.current_scene
	if cur != _pool_scene:
		# Cena mudou: limpa referências do pool anterior e restaura estado
		_restore_hit_stop()
		_reset_camera_shake()
		_pool.clear()
		_active.clear()
		_stack_tracker.clear()
		_pool_scene = cur

	if _hitstop_active and Time.get_ticks_msec() >= _hitstop_end_ms:
		_restore_hit_stop()

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if is_instance_valid(_shake_cam) and _shake_cam.is_inside_tree():
			if _shake_timer <= 0.0:
				_shake_cam.h_offset = 0.0
				_shake_cam.v_offset = 0.0
				_shake_cam = null
			else:
				var falloff := _shake_timer / maxf(0.01, _shake_duration)
				var mag := _shake_intensity * falloff * falloff
				_shake_cam.h_offset = randf_range(-mag, mag)
				_shake_cam.v_offset = randf_range(-mag, mag)
		else:
			_shake_timer = 0.0
			_shake_cam = null


func clear_pool() -> void:
	for lbl in _pool:
		if is_instance_valid(lbl):
			lbl.queue_free()
	for lbl in _active:
		if is_instance_valid(lbl):
			lbl.queue_free()
	_pool.clear()
	_active.clear()
	_stack_tracker.clear()


func get_pool_size() -> int:
	return _pool.size() + _active.size()


func _next_stack_offset(target: Node) -> Vector3:
	var key := target.get_instance_id() if target != null and is_instance_valid(target) else 0
	var now := Time.get_ticks_msec()
	var entry: Dictionary = _stack_tracker.get(key, {"count": 0, "last_ms": 0})
	var idx := 0
	if now - int(entry.get("last_ms", 0)) <= STACK_WINDOW_MS:
		idx = (int(entry.get("count", 0)) + 1) % 7
	_stack_tracker[key] = {"count": idx, "last_ms": now}
	return Vector3(X_OFFSETS[idx], float(idx) * 0.42, 0.0)


func _acquire_label() -> Label3D:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	if _pool_scene != tree.current_scene:
		_pool.clear()
		_active.clear()
		_stack_tracker.clear()
		_pool_scene = tree.current_scene
	while not _pool.is_empty():
		var lbl: Label3D = _pool.pop_back()
		if is_instance_valid(lbl) and lbl.is_inside_tree():
			lbl.visible = true
			stats["reused"] = int(stats["reused"]) + 1
			_active.append(lbl)
			return lbl
	if _active.size() >= MAX_POOL:
		var oldest: Label3D = _active.pop_front()
		if is_instance_valid(oldest) and oldest.is_inside_tree():
			stats["reused"] = int(stats["reused"]) + 1
			_active.append(oldest)
			return oldest
	var fresh := Label3D.new()
	fresh.name = "FloatingNumber"
	fresh.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fresh.no_depth_test = true
	fresh.outline_size = 8
	fresh.outline_modulate = Color(0.05, 0.05, 0.08, 0.92)
	tree.current_scene.add_child(fresh)
	stats["spawned"] = int(stats["spawned"]) + 1
	_active.append(fresh)
	return fresh


func _release_label(lbl: Label3D, gen: int) -> void:
	if not is_instance_valid(lbl):
		return
	if int(lbl.get_meta("fb_gen", -1)) != gen:
		return
	_active.erase(lbl)
	lbl.visible = false
	if _pool.size() < MAX_POOL:
		_pool.append(lbl)
	else:
		lbl.queue_free()


func spawn_floating(target: Node3D, text: String, color: Color, font_size: int = 48, height_offset: float = 2.2, duration: float = 0.62, rise: float = 1.15) -> Label3D:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return null
	var lbl := _acquire_label()
	if lbl == null:
		return null
	var gen := int(lbl.get_meta("fb_gen", 0)) + 1
	lbl.set_meta("fb_gen", gen)
	if lbl.has_meta("fb_tween"):
		var prev_tw = lbl.get_meta("fb_tween")
		if prev_tw is Tween and (prev_tw as Tween).is_valid():
			(prev_tw as Tween).kill()
	var stack_off := _next_stack_offset(target)
	var base_pos := target.global_position + Vector3(0.0, height_offset, 0.0) + stack_off
	lbl.text = text
	lbl.font_size = font_size
	lbl.modulate = Color(color.r, color.g, color.b, 1.0)
	lbl.scale = Vector3.ONE * (1.18 if font_size >= 60 else 1.0)
	lbl.global_position = base_pos
	lbl.visible = true
	var tw := lbl.create_tween()
	lbl.set_meta("fb_tween", tw)
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", base_pos.y + rise, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tw.set_parallel(false)
	tw.tween_callback(_release_label.bind(lbl, gen))
	return lbl


# ---------------------------------------------------------------- API unificada

func show_damage(target: Node3D, amount: float, is_crit: bool = false, is_aoe: bool = false, is_player: bool = false) -> void:
	var val := maxi(1, int(roundf(amount)))
	if is_player:
		stats["damage"] = int(stats["damage"]) + 1
		spawn_floating(target, "-%d" % val, COL_PLAYER_HIT, 48, 2.25, 0.65, 1.1)
		if amount >= 18.0:
			trigger_camera_shake(0.14, 0.12)
		return
	if is_crit:
		stats["crit"] = int(stats["crit"]) + 1
		spawn_floating(target, "CRÍT! %d" % val, COL_CRIT, 64, 2.35, 0.72, 1.35)
		trigger_hit_stop(0.045, 0.22)
		trigger_camera_shake(0.18, 0.14)
	elif is_aoe:
		stats["aoe"] = int(stats["aoe"]) + 1
		spawn_floating(target, "%d" % val, COL_AOE, 50, 2.25, 0.60, 1.15)
	else:
		stats["damage"] = int(stats["damage"]) + 1
		spawn_floating(target, "%d" % val, COL_DAMAGE, 48, 2.2, 0.58, 1.1)


func show_poison_tick(target: Node3D, amount: float) -> void:
	var val := maxi(1, int(roundf(amount)))
	stats["poison"] = int(stats["poison"]) + 1
	spawn_floating(target, "-%d" % val, COL_POISON, 42, 2.05, 0.55, 0.95)


func show_heal(target: Node3D, amount: float, label_suffix: String = " VIDA") -> void:
	var val := maxi(1, int(roundf(amount)))
	stats["heal"] = int(stats["heal"]) + 1
	spawn_floating(target, "+%d%s" % [val, label_suffix], COL_HEAL, 46, 2.3, 0.68, 1.15)


func show_mana(target: Node3D, amount: float) -> void:
	var val := maxi(1, int(roundf(amount)))
	stats["mana"] = int(stats["mana"]) + 1
	spawn_floating(target, "+%d MANA" % val, COL_MANA, 46, 2.3, 0.68, 1.15)


func show_shield_gain(target: Node3D, amount: float) -> void:
	var val := maxi(1, int(roundf(amount)))
	stats["shield"] = int(stats["shield"]) + 1
	spawn_floating(target, "ESCUDO +%d" % val, COL_SHIELD, 46, 2.4, 0.70, 1.15)


func show_shield_absorb(target: Node3D, amount: float) -> void:
	var val := maxi(1, int(roundf(amount)))
	stats["shield"] = int(stats["shield"]) + 1
	spawn_floating(target, "ABSORVIDO %d" % val, COL_SHIELD, 44, 2.3, 0.62, 1.05)


func show_dodge(target: Node3D) -> void:
	stats["dodge"] = int(stats["dodge"]) + 1
	spawn_floating(target, "ESQUIVA!", COL_DODGE, 48, 2.35, 0.62, 1.1)


func show_banner(target: Node3D, text: String, color: Color = COL_CRIT) -> void:
	stats["banner"] = int(stats["banner"]) + 1
	spawn_floating(target, text, color, 58, 2.9, 0.90, 1.3)


# ---------------------------------------------------------------- Hit-stop e Câmera

func trigger_hit_stop(duration: float = 0.032, scale_val: float = 0.28) -> void:
	var st := get_node_or_null("/root/Settings")
	if st != null and "reduce_motion" in st and bool(st.reduce_motion):
		return
	stats["hit_stop"] = int(stats["hit_stop"]) + 1
	if DisplayServer.get_name() == "headless":
		return
	var dur_ms := clampi(int(duration * 1000.0), 14, 48)
	Engine.time_scale = clampf(scale_val, 0.18, 0.55)
	_hitstop_end_ms = maxi(_hitstop_end_ms, Time.get_ticks_msec() + dur_ms)
	_hitstop_active = true


func _restore_hit_stop() -> void:
	if _hitstop_active or not is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = 1.0
	_hitstop_active = false
	_hitstop_end_ms = 0


func trigger_camera_shake(intensity: float = 0.20, duration: float = 0.16) -> void:
	var shake_mult := 1.0
	var st := get_node_or_null("/root/Settings")
	if st != null:
		if "reduce_motion" in st and bool(st.reduce_motion):
			return
		if "screen_shake" in st:
			shake_mult = clampf(float(st.screen_shake), 0.0, 1.0)
	if shake_mult <= 0.01:
		return
	stats["camera_shake"] = int(stats["camera_shake"]) + 1
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var cam := tree.root.get_camera_3d()
	if cam == null or not is_instance_valid(cam):
		return
	_shake_cam = cam
	_shake_intensity = maxf(_shake_intensity, intensity * shake_mult)
	_shake_duration = maxf(duration, 0.05)
	_shake_timer = maxf(_shake_timer, duration)


func _reset_camera_shake() -> void:
	if is_instance_valid(_shake_cam):
		_shake_cam.h_offset = 0.0
		_shake_cam.v_offset = 0.0
	_shake_cam = null
	_shake_intensity = 0.0
	_shake_timer = 0.0


# ---------------------------------------------------------------- Hit Flash e Dissolve garantidos

func flash_entity(target: Node, color: Color = Color(1.0, 0.92, 0.75), duration: float = 0.14) -> void:
	if not is_instance_valid(target):
		return
	stats["hit_flash"] = int(stats["hit_flash"]) + 1
	_VisualBridge.hit_flash(target, duration, color)
	# Garante flash também em modelos procedurais (StandardMaterial3D)
	if not target.is_inside_tree():
		return
	var std_mats: Array[StandardMaterial3D] = []
	for mi in target.find_children("*", "MeshInstance3D", true, false):
		if not (mi is MeshInstance3D) or not (mi as MeshInstance3D).visible:
			continue
		var m := (mi as MeshInstance3D).get_active_material(0)
		if m is StandardMaterial3D:
			var sm := m as StandardMaterial3D
			if not std_mats.has(sm):
				std_mats.append(sm)
	if std_mats.is_empty():
		return
	for sm in std_mats:
		sm.emission_enabled = true
		sm.emission = color
		sm.emission_energy_multiplier = 1.4
	var tw := target.create_tween()
	tw.set_parallel(true)
	for sm in std_mats:
		tw.tween_property(sm, "emission_energy_multiplier", 0.0, duration)


func dissolve_entity(target: Node, duration: float = 0.40, edge_color: Color = Color(1.0, 0.72, 0.25), on_done: Callable = Callable()) -> void:
	if not is_instance_valid(target):
		return
	stats["dissolve"] = int(stats["dissolve"]) + 1
	if not target.is_inside_tree():
		if on_done.is_valid():
			on_done.call()
		return
	var tw := target.create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(target):
			_VisualBridge.set_dissolve(target, v, edge_color)
	, 0.0, 1.0, duration)
	if on_done.is_valid():
		tw.tween_callback(on_done)


const RARITY_COLORS := {
	"comum": Color(0.84, 0.86, 0.90),
	"incomum": Color(0.35, 0.92, 0.45),
	"raro": Color(0.35, 0.68, 1.0),
	"epico": Color(0.78, 0.42, 1.0),
	"lendario": Color(1.0, 0.82, 0.22),
}


func show_loot(target: Node3D, item_name: String, rarity: String = "comum") -> void:
	stats["loot"] = int(stats.get("loot", 0)) + 1
	var rkey := rarity.to_lower()
	var col: Color = RARITY_COLORS.get(rkey, RARITY_COLORS["comum"])
	var prefix := "★ " if rkey in ["epico", "lendario"] else "+ "
	spawn_floating(target, prefix + item_name, col, 46, 2.35, 1.05, 1.08 if rkey in ["epico", "lendario"] else 0.96)
	if has_node("/root/Audio"):
		if rkey in ["epico", "lendario"]:
			get_node("/root/Audio").play_sfx("loot_epic")
		elif rkey == "raro":
			get_node("/root/Audio").play_sfx("loot_rare")


func show_perfect_dodge(target: Node3D) -> void:
	stats["perfect_dodge"] = int(stats.get("perfect_dodge", 0)) + 1
	spawn_floating(target, "ESQUIVA PERFEITA!", Color(1.0, 0.90, 0.30), 54, 2.45, 0.95, 1.15)
	trigger_hit_stop(0.026, 0.35)
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("perfect_dodge")
