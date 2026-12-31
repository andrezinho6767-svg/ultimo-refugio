class_name DuskRiftVFX
extends Node3D

## v5 — Partículas atmosféricas do crepúsculo na cidadela élfica:
## 1) Folhas de outono (dourado, âmbar, carmesim, ferrugem) com forma orgânica
##    de folha (textura procedural suave, nunca quadrados brancos).
## 2) Brasas douradas da Fenda Dourada subindo com brilho suave circular.
## Usa GPUParticles3D no Forward+/Vulkan e cai automaticamente para
## CPUParticles3D no renderizador Compatibility/OpenGL3. Escala com a qualidade.

@export var follow_player: bool = true
@export var area_radius: float = 14.0
@export var base_leaf_amount: int = 34
@export var base_ember_amount: int = 24

var _leaves: Node = null
var _embers: Node = null
var _use_cpu: bool = false

static var _leaf_texture: Texture2D = null
static var _ember_texture: Texture2D = null


func _ready() -> void:
	add_to_group("no_painterly")
	_use_cpu = _should_use_cpu_particles()
	if _use_cpu:
		_leaves = _create_cpu_leaves()
		_embers = _create_cpu_embers()
	else:
		_leaves = _create_gpu_leaves()
		_embers = _create_gpu_embers()
	add_child(_leaves)
	add_child(_embers)
	set_quality(KayKitPainterlyApplier.get_current_quality(get_tree()))


func _process(delta: float) -> void:
	if not follow_player:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var first: Node = players[0]
	if first == null or not is_instance_valid(first) or not (first is Node3D):
		return
	var target_pos: Vector3 = (first as Node3D).global_position
	global_position = global_position.lerp(Vector3(target_pos.x, 0.0, target_pos.z), clampf(delta * 3.0, 0.0, 1.0))


func set_quality(quality: int) -> void:
	var mult: float = 1.0
	match quality:
		KayKitPainterlyApplier.QualityPreset.LOW:
			mult = 0.28
		KayKitPainterlyApplier.QualityPreset.MEDIUM:
			mult = 0.62
		KayKitPainterlyApplier.QualityPreset.HIGH:
			mult = 1.0
		KayKitPainterlyApplier.QualityPreset.ULTRA:
			mult = 1.35

	var leaf_amt: int = maxi(4, int(round(base_leaf_amount * mult)))
	var ember_amt: int = maxi(4, int(round(base_ember_amount * mult)))
	if _leaves != null:
		_leaves.set("amount", leaf_amt)
	if _embers != null:
		_embers.set("amount", ember_amt)


func _should_use_cpu_particles() -> bool:
	var method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))
	if method == "gl_compatibility":
		return true
	var driver_info: PackedStringArray = OS.get_video_adapter_driver_info()
	var driver: String = str(driver_info) if driver_info.size() > 0 else ""
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return true
	if driver.to_lower().contains("llvmpipe"):
		return true
	return false


static func _get_leaf_texture() -> Texture2D:
	if _leaf_texture != null:
		return _leaf_texture
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var u: float = (float(x) + 0.5) / float(sz) * 2.0 - 1.0
			var v: float = (float(y) + 0.5) / float(sz) * 2.0 - 1.0
			# Forma de folha pontuda (elipse afinada nas pontas)
			var w: float = maxf(0.05, 0.58 * (1.0 - v * v))
			var d: float = absf(u) / w
			var alpha: float = clampf(1.0 - smoothstep(0.68, 1.0, d), 0.0, 1.0)
			alpha *= clampf(1.0 - smoothstep(0.82, 1.0, absf(v)), 0.0, 1.0)
			var shade: float = 0.85 + 0.15 * (1.0 - d)
			img.set_pixel(x, y, Color(shade, shade * 0.96, shade * 0.90, alpha))
	_leaf_texture = ImageTexture.create_from_image(img)
	return _leaf_texture


static func _get_ember_texture() -> Texture2D:
	if _ember_texture != null:
		return _ember_texture
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var u: float = (float(x) + 0.5) / float(sz) * 2.0 - 1.0
			var v: float = (float(y) + 0.5) / float(sz) * 2.0 - 1.0
			var r: float = sqrt(u * u + v * v)
			var alpha: float = pow(clampf(1.0 - r, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1.0, 0.96, 0.86, alpha))
	_ember_texture = ImageTexture.create_from_image(img)
	return _ember_texture


func _make_gradient(offsets: PackedFloat32Array, colors: PackedColorArray) -> Gradient:
	var grad := Gradient.new()
	grad.offsets = offsets
	grad.colors = colors
	return grad


func _make_ramp(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture1D:
	var tex := GradientTexture1D.new()
	tex.gradient = _make_gradient(offsets, colors)
	return tex


func _make_leaf_mesh() -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.28, 0.18)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _get_leaf_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mesh.material = mat
	return mesh


func _make_ember_mesh() -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.22, 0.22)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _get_ember_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = mat
	return mesh


func _leaf_colors() -> PackedColorArray:
	return PackedColorArray([
		Color(0.92, 0.70, 0.24, 0.0),
		Color(0.92, 0.70, 0.24, 0.88),
		Color(0.84, 0.48, 0.16, 0.85),
		Color(0.64, 0.20, 0.16, 0.78),
		Color(0.48, 0.25, 0.14, 0.0),
	])


func _ember_colors() -> PackedColorArray:
	return PackedColorArray([
		Color(1.0, 0.96, 0.82, 0.0),
		Color(1.0, 0.84, 0.46, 0.90),
		Color(0.98, 0.66, 0.24, 0.72),
		Color(0.86, 0.44, 0.16, 0.0),
	])


func _create_gpu_leaves() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "AutumnLeavesParticles"
	p.amount = base_leaf_amount
	p.lifetime = 7.5
	p.preprocess = 3.0
	p.visibility_aabb = AABB(Vector3(-area_radius, -1.0, -area_radius), Vector3(area_radius * 2.0, 12.0, area_radius * 2.0))

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(area_radius, 3.5, area_radius)
	proc.direction = Vector3(0.75, -0.45, 0.35)
	proc.spread = 32.0
	proc.initial_velocity_min = 0.55
	proc.initial_velocity_max = 1.3
	proc.gravity = Vector3(0.22, -0.50, 0.14)
	proc.angular_velocity_min = -90.0
	proc.angular_velocity_max = 90.0
	proc.scale_min = 0.7
	proc.scale_max = 1.35
	proc.color_ramp = _make_ramp(PackedFloat32Array([0.0, 0.22, 0.55, 0.82, 1.0]), _leaf_colors())
	p.process_material = proc
	p.draw_pass_1 = _make_leaf_mesh()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0.0, 9.5, 0.0)
	p.preprocess = 2.5
	return p


func _create_gpu_embers() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "RiftEmbersParticles"
	p.amount = base_ember_amount
	p.lifetime = 5.5
	p.preprocess = 2.0
	p.visibility_aabb = AABB(Vector3(-area_radius, -1.0, -area_radius), Vector3(area_radius * 2.0, 14.0, area_radius * 2.0))

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(area_radius * 0.9, 1.5, area_radius * 0.9)
	proc.direction = Vector3(0.18, 1.0, -0.18)
	proc.spread = 24.0
	proc.initial_velocity_min = 0.35
	proc.initial_velocity_max = 0.95
	proc.gravity = Vector3(0.06, 0.22, -0.06)
	proc.scale_min = 0.55
	proc.scale_max = 1.25
	proc.color_ramp = _make_ramp(PackedFloat32Array([0.0, 0.22, 0.72, 1.0]), _ember_colors())
	p.process_material = proc
	p.draw_pass_1 = _make_ember_mesh()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0.0, 1.2, 0.0)
	p.preprocess = 2.0
	return p


func _create_cpu_leaves() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "AutumnLeavesParticles"
	p.amount = base_leaf_amount
	p.lifetime = 7.5
	p.preprocess = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(area_radius, 3.5, area_radius)
	p.direction = Vector3(0.75, -0.45, 0.35)
	p.spread = 32.0
	p.initial_velocity_min = 0.55
	p.initial_velocity_max = 1.3
	p.gravity = Vector3(0.22, -0.50, 0.14)
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.35
	p.color_ramp = _make_gradient(PackedFloat32Array([0.0, 0.22, 0.55, 0.82, 1.0]), _leaf_colors())
	p.mesh = _make_leaf_mesh()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0.0, 9.5, 0.0)
	p.preprocess = 2.5
	return p


func _create_cpu_embers() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "RiftEmbersParticles"
	p.amount = base_ember_amount
	p.lifetime = 5.5
	p.preprocess = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(area_radius * 0.9, 1.5, area_radius * 0.9)
	p.direction = Vector3(0.18, 1.0, -0.18)
	p.spread = 24.0
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.95
	p.gravity = Vector3(0.06, 0.22, -0.06)
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.25
	p.color_ramp = _make_gradient(PackedFloat32Array([0.0, 0.22, 0.72, 1.0]), _ember_colors())
	p.mesh = _make_ember_mesh()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0.0, 1.2, 0.0)
	p.preprocess = 2.0
	return p
