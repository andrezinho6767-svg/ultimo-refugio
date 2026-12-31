class_name VisualFX
extends RefCounted

# ============================================================================
# Último Refúgio 3D — Sistema de VFX Visuais de Combate (v7)
# - API pública: VisualFX.play(effect_name, world_pos, options)
# - Efeitos: "hit_spark", "slash_arc", "death_burst", "spawn_portal",
#   "level_up", "skill_cast".
# - Leve, limitado por qualidade (cap por cena), auto-limpeza sem vazamentos
#   na troca de cena e seguro caso nós sejam liberados.
# ============================================================================

const CONTAINER_NAME := "VisualFXRoot"
static var _active_count: int = 0
static var _max_active: int = 24
static var _quality: int = 2


static func set_quality(q: int) -> void:
	_quality = clampi(q, 0, 3)
	match _quality:
		0: _max_active = 6
		1: _max_active = 14
		2: _max_active = 24
		_: _max_active = 36


static func reset_counts() -> void:
	_active_count = 0


static func play(effect_name: String, pos: Vector3, options: Dictionary = {}) -> Node3D:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return null
	if _active_count >= _max_active:
		return null
	var root := _get_container(tree.current_scene)
	if root == null:
		return null

	var fx: Node3D = null
	match effect_name.to_lower():
		"hit_spark", "hit", "impact":
			fx = _spawn_hit_spark(root, pos, options)
		"slash_arc", "slash":
			fx = _spawn_slash_arc(root, pos, options)
		"death_burst", "death":
			fx = _spawn_death_burst(root, pos, options)
		"spawn_portal", "spawn":
			fx = _spawn_portal(root, pos, options)
		"level_up", "levelup":
			fx = _spawn_ring_pillar(root, pos, Color(1.0, 0.86, 0.34), 2.1, 0.75)
		"skill_cast", "skill", "buff":
			var col: Color = options.get("color", Color(0.95, 0.78, 0.35))
			fx = _spawn_ring_pillar(root, pos, col, 1.45, 0.45)
		_:
			fx = _spawn_hit_spark(root, pos, options)
	return fx


static func _get_container(scene: Node) -> Node3D:
	var c := scene.get_node_or_null(CONTAINER_NAME) as Node3D
	if c == null and scene is Node3D:
		c = Node3D.new()
		c.name = CONTAINER_NAME
		scene.add_child(c)
	return c


static func _make_glow_mat(col: Color, alpha: float = 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	return m


static func _track_and_free(node: Node3D, duration: float, mats: Array[StandardMaterial3D]) -> void:
	_active_count += 1
	var tree := node.get_tree()
	if tree == null:
		_active_count = maxi(_active_count - 1, 0)
		node.queue_free()
		return
	var tw := node.create_tween()
	tw.set_parallel(true)
	for m in mats:
		var a0: float = m.albedo_color.a
		tw.tween_method(func(a: float) -> void:
			if is_instance_valid(m):
				m.albedo_color.a = a
		, a0, 0.0, duration)
	tw.chain().tween_callback(func() -> void:
		_active_count = maxi(_active_count - 1, 0)
		if is_instance_valid(node):
			node.queue_free()
	)


static func _spawn_hit_spark(parent: Node3D, pos: Vector3, options: Dictionary) -> Node3D:
	var fx := Node3D.new()
	fx.position = pos + Vector3(0.0, 0.85, 0.0)
	parent.add_child(fx)

	var col: Color = options.get("color", Color(1.0, 0.86, 0.42))
	var mat := _make_glow_mat(col, 0.95)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.22; sm.height = 0.44; sm.radial_segments = 10; sm.rings = 5
	core.mesh = sm
	core.material_override = mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(core)

	# v17: Anel de choque no impacto + fagulhas radiais (capped por qualidade)
	if _quality >= 1:
		var ring := MeshInstance3D.new()
		var rtm := TorusMesh.new(); rtm.inner_radius = 0.26; rtm.outer_radius = 0.36; rtm.rings = 14; rtm.ring_segments = 6
		ring.mesh = rtm
		ring.material_override = mat
		ring.rotation.x = PI * 0.5
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(ring)
		# v19: Estrela de impacto diagonal nítida para leitura tátil de acerto (MEDIUM/HIGH)
		for ci in [-1.0, 1.0]:
			var star := MeshInstance3D.new()
			var sbm := BoxMesh.new(); sbm.size = Vector3(0.045, 0.68, 0.045)
			star.mesh = sbm; star.material_override = mat
			star.rotation = Vector3(0.0, 0.0, ci * 0.78)
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx.add_child(star)
	var spark_count := 6 if _quality >= 2 else (4 if _quality == 1 else 2)
	for i in range(spark_count):
		var sp := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.05, 0.34, 0.05)
		sp.mesh = bm
		sp.material_override = mat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.rotation = Vector3(float(i) * 1.1, float(i) * 1.7, 0.85)
		fx.add_child(sp)

	var tw := fx.create_tween()
	tw.tween_property(fx, "scale", Vector3(2.2, 2.2, 2.2), 0.18).from(Vector3(0.4, 0.4, 0.4))
	_track_and_free(fx, 0.20, [mat])
	return fx


static func _spawn_slash_arc(parent: Node3D, pos: Vector3, options: Dictionary) -> Node3D:
	var fx := Node3D.new()
	fx.position = pos + Vector3(0.0, 0.88, 0.0)
	fx.rotation.y = float(options.get("yaw", randf_range(0.0, TAU)))
	parent.add_child(fx)

	var col: Color = options.get("color", Color(1.0, 0.90, 0.56))
	var mat := _make_glow_mat(col, 0.88)
	var arc := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.52
	tm.outer_radius = 0.78
	tm.rings = 16
	tm.ring_segments = 6
	arc.mesh = tm
	arc.material_override = mat
	arc.scale = Vector3(1.1, 0.18, 1.1)
	arc.rotation.z = 0.28
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(arc)
	# v17: Núcleo luminoso interno no arco de corte
	if _quality >= 1:
		var core_arc := MeshInstance3D.new()
		var ctm := TorusMesh.new(); ctm.inner_radius = 0.60; ctm.outer_radius = 0.72; ctm.rings = 14; ctm.ring_segments = 5
		core_arc.mesh = ctm
		core_arc.material_override = _make_glow_mat(Color(1.0, 0.98, 0.86), 0.92)
		core_arc.scale = Vector3(1.08, 0.10, 1.08)
		core_arc.rotation.z = 0.28
		core_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(core_arc)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "rotation:y", fx.rotation.y + 1.4, 0.18)
	tw.tween_property(fx, "scale", Vector3(1.45, 1.45, 1.45), 0.18).from(Vector3(0.65, 0.65, 0.65))
	_track_and_free(fx, 0.20, [mat])
	return fx


static func _spawn_death_burst(parent: Node3D, pos: Vector3, options: Dictionary) -> Node3D:
	var fx := Node3D.new()
	fx.position = pos + Vector3(0.0, 0.35, 0.0)
	parent.add_child(fx)

	var col: Color = options.get("color", Color(0.95, 0.56, 0.22))
	var mat := _make_glow_mat(col, 0.90)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.35; tm.outer_radius = 0.55; tm.rings = 18; tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = mat
	ring.scale = Vector3(1.0, 0.25, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)

	# 3 fagulhas de alma subindo
	var wisps := 3 if _quality >= 1 else 1
	for i in range(wisps):
		var w := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.12; sm.height = 0.24
		w.mesh = sm
		w.material_override = mat
		var ang := float(i) * TAU / float(wisps)
		w.position = Vector3(cos(ang) * 0.35, 0.2, sin(ang) * 0.35)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(w)
		var wtw := w.create_tween()
		wtw.tween_property(w, "position:y", 1.8 + float(i) * 0.3, 0.45)

	var tw := fx.create_tween()
	tw.tween_property(ring, "scale", Vector3(2.4, 0.12, 2.4), 0.40)
	_track_and_free(fx, 0.46, [mat])
	# v19: Fagulhas de alma crepusculares (violeta-ouro) ascendendo suavemente na morte do inimigo (MEDIUM/HIGH)
	if _quality >= 1:
		var wisp_m := _make_glow_mat(Color(0.82, 0.56, 1.0), 0.85)
		var wisp_cnt := 3 if _quality >= 2 else 2
		for wi in range(wisp_cnt):
			var wisp := MeshInstance3D.new()
			var wm := SphereMesh.new(); wm.radius = 0.09; wm.height = 0.18; wm.radial_segments = 8; wm.rings = 4
			wisp.mesh = wm; wisp.material_override = wisp_m
			var wang := float(wi) * TAU / float(wisp_cnt)
			wisp.position = Vector3(cos(wang) * 0.28, 0.4, sin(wang) * 0.28)
			wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fx.add_child(wisp)
			var wtw := wisp.create_tween()
			wtw.set_parallel(true)
			wtw.tween_property(wisp, "position", wisp.position + Vector3(cos(wang) * 0.32, 1.45, sin(wang) * 0.32), 0.52)
			wtw.tween_method(func(a: float) -> void:
				if is_instance_valid(wisp_m):
					wisp_m.albedo_color.a = a
			, 0.85, 0.0, 0.52)
	return fx


static func _spawn_portal(parent: Node3D, pos: Vector3, options: Dictionary) -> Node3D:
	var fx := Node3D.new()
	fx.position = Vector3(pos.x, 0.06, pos.z)
	parent.add_child(fx)

	var col: Color = options.get("color", Color(1.0, 0.78, 0.30))
	var mat := _make_glow_mat(col, 0.85)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.55; tm.outer_radius = 0.74; tm.rings = 20; tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = mat
	ring.scale = Vector3(1.0, 0.15, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(1.5, 0.12, 1.5), 0.48).from(Vector3(0.3, 0.15, 0.3))
	tw.tween_property(fx, "rotation:y", 2.2, 0.48)
	_track_and_free(fx, 0.50, [mat])
	return fx


static func _spawn_ring_pillar(parent: Node3D, pos: Vector3, col: Color, radius: float, dur: float) -> Node3D:
	var fx := Node3D.new()
	fx.position = Vector3(pos.x, 0.1, pos.z)
	parent.add_child(fx)

	var mat := _make_glow_mat(col, 0.85)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = radius * 0.78; tm.outer_radius = radius; tm.rings = 24; tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = mat
	ring.scale = Vector3(1.0, 0.18, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)

	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = radius * 0.55; cm.bottom_radius = radius * 0.72; cm.height = 2.6; cm.radial_segments = 14
	pillar.mesh = cm
	var pmat := _make_glow_mat(col, 0.32)
	pillar.material_override = pmat
	pillar.position.y = 1.3
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(pillar)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(1.8, 0.10, 1.8), dur).from(Vector3(0.45, 0.18, 0.45))
	tw.tween_property(pillar, "scale", Vector3(0.4, 1.3, 0.4), dur).from(Vector3(1.0, 0.7, 1.0))
	_track_and_free(fx, dur + 0.04, [mat, pmat])
	return fx
