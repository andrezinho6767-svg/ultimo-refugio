extends Node3D
## Aura 3D da Metamorfose no herói. Não altera scripts de sistema.

const SHADER_PATH := "res://ui/hud/shaders/metamorfose_aura.gdshader"

const FORM_COLORS := {
	0: Color(1.0, 0.65, 0.23),
	1: Color(0.50, 0.95, 1.0),
	2: Color(1.0, 0.88, 0.40),
	3: Color(1.0, 0.30, 0.94),
}

var active: bool = false
var form_evo: int = 0
var _shell: MeshInstance3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _particles: GPUParticles3D
var _mat: ShaderMaterial
var _t: float = 0.0


func _ready() -> void:
	name = "MetamorfoseAura"
	_build()
	set_active(false, 0)


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	var pulse := 1.0 + sin(_t * 5.0) * 0.06
	scale = Vector3.ONE * pulse
	if _light != null:
		_light.light_energy = 2.2 + sin(_t * 6.0) * 0.6
	if _mat != null:
		_mat.set_shader_parameter("pulse", 1.0 + sin(_t * 3.0) * 0.25)


func set_active(on: bool, evo: int = 0) -> void:
	active = on
	form_evo = clampi(evo, 0, 3)
	visible = on
	var col: Color = FORM_COLORS.get(form_evo, FORM_COLORS[0])
	if _mat != null:
		_mat.set_shader_parameter("aura_color", Color(col.r, col.g, col.b, 0.82))
		_mat.set_shader_parameter("intensity", 1.0 if on else 0.0)
	if _light != null:
		_light.light_color = col
		_light.visible = on
	if _particles != null:
		_particles.emitting = on
		var pm := _particles.process_material as ParticleProcessMaterial
		if pm != null:
			pm.color = col
	if _ring != null:
		_ring.visible = on
	if not on:
		scale = Vector3.ONE


func form_name() -> String:
	match form_evo:
		1:
			return "Dragão Celestial"
		2:
			return "Fênix Ancestral"
		3:
			return "Divindade Primordial"
		_:
			return "Espírito do Tigre"


func _build() -> void:
	_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_PATH):
		_mat.shader = load(SHADER_PATH) as Shader
	var sphere := SphereMesh.new()
	sphere.radius = 1.15
	sphere.height = 2.3
	_shell = MeshInstance3D.new()
	_shell.name = "AuraShell"
	_shell.mesh = sphere
	_shell.material_override = _mat
	_shell.position = Vector3(0, 1.05, 0)
	add_child(_shell)

	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.92
	_ring = MeshInstance3D.new()
	_ring.name = "AuraRing"
	_ring.mesh = torus
	_ring.material_override = _mat
	_ring.position = Vector3(0, 0.08, 0)
	add_child(_ring)

	_light = OmniLight3D.new()
	_light.name = "AuraLight"
	_light.light_energy = 2.4
	_light.omni_range = 4.5
	_light.position = Vector3(0, 1.2, 0)
	add_child(_light)

	_particles = GPUParticles3D.new()
	_particles.name = "AuraParticles"
	_particles.amount = 28
	_particles.lifetime = 1.1
	_particles.visibility_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 4, 4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.55
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, 0.4, 0)
	pm.scale_min = 0.04
	pm.scale_max = 0.10
	pm.color = FORM_COLORS[0]
	_particles.process_material = pm
	var draw := SphereMesh.new()
	draw.radius = 0.05
	draw.height = 0.10
	_particles.draw_pass_1 = draw
	_particles.position = Vector3(0, 0.9, 0)
	add_child(_particles)
