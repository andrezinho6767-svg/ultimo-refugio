class_name VisualSceneBootstrap
extends Node3D

var _v18_ambient_t: float = 0.0
var _v18_float_nodes: Array[Node3D] = []
var _v18_float_base_y: Array[float] = []
const _Skins := preload("res://scripts/visual/VisualCharacterSkins.gd")
const _UITheme := preload("res://scripts/visual/VisualUITheme.gd")
const _FX := preload("res://scripts/visual/VisualFX.gd")

## v5 — Inicializador visual completo para Combat.tscn e Lobby.tscn.
## - WorldEnvironment (env_dusk_rift / env_lobby_citadel) + exposição por preset.
## - Iluminação 2-point alinhada à Fenda Dourada (key quente + fill frio + spot da fenda).
## - Chão estilizado com fusão sem emenda no horizonte + cenário modular (VisualSceneryBuilder):
##     * Lobby: piso de pedra sem shadow acne, balaustrada, pedestal em camadas com anel rúnico,
##       colunas caneladas com arcos, lanternas, árvores de outono orgânicas e torres distantes.
##     * Combate: horizon skirt, linha de árvores em MultiMesh, cidadela distante sob a fenda,
##       rochas/ruínas em MultiMesh e raios de luz da fenda.
## - Sombras de contato suaves sob personagens (herói, inimigos).
## - Vinheta sutil de crepúsculo (CanvasLayer, off em LOW).
## - Partículas de folhas e brasas (GPU no Forward+, fallback CPU no Compatibility).
## - Qualidade LOW/MEDIUM/HIGH/ULTRA em tempo real: controla sombras, SSAO, glow,
##   volumétrica, partículas, limites de MultiMesh, cenário distante, raios, vinheta e outline.

enum ScenePreset {
	COMBAT_DUSK_RIFT = 0,
	LOBBY_ELVEN_CITADEL = 1,
}

const ENV_DUSK_RIFT_PATH := "res://environments/env_dusk_rift.tres"
const ENV_LOBBY_PATH := "res://environments/env_lobby_citadel.tres"
const GROUND_MAT_PATH := "res://materials/mat_stylized_ground.tres"
const VFX_SCENE_PATH := "res://scenes/visual/DuskRiftVFX.tscn"
const VIGNETTE_SHADER_PATH := "res://shaders/dusk_vignette.gdshader"

const FILL_LIGHT_NAME := "DuskRiftFillLight"
const RIFT_LIGHT_NAME := "GoldenRiftLight"
const VIGNETTE_LAYER_NAME := "VisualDuskVignette"
const BOOTSTRAP_GROUP := &"visual_scene_bootstrap"

@export var preset: ScenePreset = ScenePreset.COMBAT_DUSK_RIFT
@export var configure_lights: bool = true
@export var add_cool_fill_light: bool = true
@export var add_rift_light: bool = true
@export var rift_light_distance: float = 22.0
@export var stylize_ground: bool = true
@export var stylize_scene_models: bool = true
@export var stylize_late_nodes: bool = true
@export var spawn_ambient_vfx: bool = true
@export var enable_outlines: bool = true
@export var build_lobby_stage: bool = true
@export var lobby_placeholder_hero: bool = true
@export var lobby_backdrop: bool = true
@export var combat_horizon_skirt: bool = true
@export var enable_contact_shadows: bool = true
@export var enable_character_skins: bool = true
@export var enable_ui_theme: bool = true
@export var enable_vignette: bool = true
@export_range(-1, 3, 1) var quality_override: int = -1

var _world_env: WorldEnvironment
var _vfx_node: Node
var _scenery_node: Node3D
var _vignette_layer: CanvasLayer
var _key_light: DirectionalLight3D
var _scene_root: Node
var _quality: int = 2
var _base_ssao_intensity: float = 1.4
var _base_glow_intensity: float = 0.40
var _base_volumetric_density: float = 0.010
var _base_fog_density: float = 0.006
var _pending_late: Array[Node] = []
var _late_flush_queued: bool = false
var _hooked: bool = false
var _quality_poll: float = 0.0
var _ambient_t: float = 0.0
var _shrine_crystal: Node3D = null
var _shrine_light: OmniLight3D = null
var _brazier_flames: Array[Node3D] = []
var _setup_done: bool = false


func _ready() -> void:
	add_to_group(BOOTSTRAP_GROUP)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	setup()


## Aplica toda a configuração visual. Idempotente.
func setup() -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		scene_root = get_parent()
	if scene_root == null:
		return

	for other in get_tree().get_nodes_in_group(BOOTSTRAP_GROUP):
		if other != self and other.get("_scene_root") == scene_root and other.get("_world_env") != null:
			_scene_root = scene_root
			_world_env = other.get("_world_env")
			return
	_scene_root = scene_root

	_quality = _resolve_quality()
	_setup_environment(scene_root)
	if configure_lights:
		_setup_lighting(scene_root)
	if stylize_ground:
		_apply_stylized_ground(scene_root)
	if stylize_scene_models:
		KayKitPainterlyApplier.apply_to_node(scene_root, _scene_options())
		_FX.reset_counts()
		_FX.set_quality(_quality)
		if enable_character_skins:
			_apply_character_skins(scene_root)
		if enable_ui_theme:
			_UITheme.apply_to_scene(scene_root, true)
		if enable_contact_shadows:
			_attach_character_contact_shadows(scene_root)
	_optimize_multimeshes(scene_root)

	if preset == ScenePreset.LOBBY_ELVEN_CITADEL and build_lobby_stage:
		_scenery_node = VisualSceneryBuilder.build_lobby_stage(scene_root, _quality, lobby_backdrop, lobby_placeholder_hero)
		_frame_lobby_camera_v18(scene_root)
		_cache_ambient_nodes_v18()
	elif preset == ScenePreset.COMBAT_DUSK_RIFT and combat_horizon_skirt:
		_scenery_node = VisualSceneryBuilder.build_combat_scenery(scene_root, _quality)

	if spawn_ambient_vfx:
		_spawn_vfx(scene_root)
	if enable_vignette:
		_setup_vignette(scene_root)
	if stylize_late_nodes and stylize_scene_models:
		_hook_late_nodes()

	apply_quality(_quality)
	_setup_done = true


func _resolve_quality() -> int:
	if quality_override >= 0:
		return clampi(quality_override, 0, 3)
	return KayKitPainterlyApplier.get_current_quality(get_tree())


func _scene_options() -> Dictionary:
	var p: Dictionary = VisualArtDirection.preset_params(int(preset))
	return {
		"enable_outline": enable_outlines and _quality >= KayKitPainterlyApplier.QualityPreset.MEDIUM,
		"quality": _quality,
		"rim_strength": float(p.get("rim_strength", 0.78)),
		"skip_nodes": PackedStringArray(["Ground", "DuskRiftVFX", "WorldEnvironment", "LobbyStage", "CombatVisualScenery"]),
	}


## Ajusta qualidade em tempo real: pós-processamento, sombras, partículas,
## MultiMesh, cenário distante, raios, vinheta e contornos.
## 0=LOW, 1=MEDIUM, 2=HIGH, 3=ULTRA.
func apply_quality(quality: int) -> void:
	_quality = clampi(quality, 0, 3)
	var is_low: bool = _quality == KayKitPainterlyApplier.QualityPreset.LOW
	var is_high_plus: bool = _quality >= KayKitPainterlyApplier.QualityPreset.HIGH

	if _world_env != null and is_instance_valid(_world_env) and _world_env.environment != null:
		var env: Environment = _world_env.environment
		match _quality:
			KayKitPainterlyApplier.QualityPreset.LOW:
				env.ssao_enabled = false
				env.volumetric_fog_enabled = false
				env.glow_enabled = false
				env.fog_enabled = true
				env.fog_density = _base_fog_density * 1.2
			KayKitPainterlyApplier.QualityPreset.MEDIUM:
				env.ssao_enabled = false
				env.volumetric_fog_enabled = false
				env.glow_enabled = true
				env.glow_intensity = _base_glow_intensity * 0.85
				env.fog_enabled = true
				env.fog_density = _base_fog_density * 1.1
			KayKitPainterlyApplier.QualityPreset.HIGH:
				env.ssao_enabled = true
				env.ssao_intensity = _base_ssao_intensity
				env.volumetric_fog_enabled = false
				env.volumetric_fog_density = _base_volumetric_density
				env.glow_enabled = true
				env.glow_intensity = _base_glow_intensity
				env.fog_enabled = true
				env.fog_density = _base_fog_density
			KayKitPainterlyApplier.QualityPreset.ULTRA:
				env.ssao_enabled = true
				env.ssao_intensity = _base_ssao_intensity * 1.15
				env.volumetric_fog_enabled = true
				env.volumetric_fog_density = _base_volumetric_density * 1.15
				env.glow_enabled = true
				env.glow_intensity = _base_glow_intensity * 1.1
				env.fog_enabled = true
				env.fog_density = _base_fog_density

	# Sombras da luz principal escalam com a qualidade
	if _key_light != null and is_instance_valid(_key_light):
		var pp_l: Dictionary = VisualArtDirection.preset_params(int(preset))
		var base_ke: float = float(pp_l.get("key_energy", 1.05))
		if is_low:
			_key_light.shadow_enabled = false
			# v19: Modo LOW menos plano (contraste direcional mais rico + saturação/contraste painterly sem custo de shadow map)
			_key_light.light_energy = base_ke * 1.14
			if _world_env != null and _world_env.environment != null:
				_world_env.environment.adjustment_enabled = true
				_world_env.environment.adjustment_contrast = 1.10
				_world_env.environment.adjustment_saturation = 1.16
		else:
			_key_light.shadow_enabled = true
			_key_light.light_energy = base_ke
			if _world_env != null and _world_env.environment != null:
				_world_env.environment.adjustment_contrast = 1.07
				_world_env.environment.adjustment_saturation = 1.14
			_key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if is_high_plus else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_key_light.directional_shadow_max_distance = 45.0 if is_high_plus else 34.0

	if _vfx_node != null and is_instance_valid(_vfx_node) and _vfx_node.has_method("set_quality"):
		_vfx_node.call("set_quality", _quality)

	var rift_light: Node = _scene_root.get_node_or_null(RIFT_LIGHT_NAME) if _scene_root != null else null
	if rift_light is Light3D:
		(rift_light as Light3D).visible = not is_low

	if _vignette_layer != null and is_instance_valid(_vignette_layer):
		_vignette_layer.visible = enable_vignette

	if _scenery_node != null and is_instance_valid(_scenery_node):
		var rays: Node = _scenery_node.get_node_or_null("RiftGodRays")
		if rays is Node3D:
			(rays as Node3D).visible = not is_low
		var shafts: Node = _scenery_node.find_child("SoftLightShaftsV19", true, false)
		if shafts is Node3D:
			(shafts as Node3D).visible = is_high_plus
		var props: Node = _scenery_node.get_node_or_null("EdgeRocksMultiMesh")
		if props is Node3D:
			(props as Node3D).visible = not is_low
		var tufts: Node = _scenery_node.get_node_or_null("CombatGrassTuftsMultiMesh")
		if tufts is MultiMeshInstance3D:
			(tufts as MultiMeshInstance3D).visible = not is_low
			var mm: MultiMesh = (tufts as MultiMeshInstance3D).multimesh
			if mm != null:
				mm.visible_instance_count = 160 if _quality == KayKitPainterlyApplier.QualityPreset.MEDIUM else mm.instance_count
		for c in _scenery_node.get_children():
			if c.name == "ElvenLantern":
				var l: Node = c.get_node_or_null("LanternLight")
				if l is Light3D:
					(l as Light3D).visible = not is_low

	if _scene_root != null and is_instance_valid(_scene_root):
		_optimize_multimeshes(_scene_root)
		KayKitPainterlyApplier.set_outlines_enabled(_scene_root, enable_outlines and not is_low)


func restyle_scene() -> void:
	if _scene_root != null and is_instance_valid(_scene_root):
		KayKitPainterlyApplier.apply_to_node(_scene_root, _scene_options())


func get_quality() -> int:
	return _quality


func _setup_environment(scene_root: Node) -> void:
	var env_path: String = ENV_LOBBY_PATH if preset == ScenePreset.LOBBY_ELVEN_CITADEL else ENV_DUSK_RIFT_PATH
	var base_env: Environment = null
	if ResourceLoader.exists(env_path):
		base_env = load(env_path) as Environment
	if base_env == null:
		push_warning("VisualSceneBootstrap: ambiente não encontrado em %s; usando fallback." % env_path)
		base_env = _fallback_environment()

	_world_env = scene_root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _world_env == null:
		_world_env = WorldEnvironment.new()
		_world_env.name = "WorldEnvironment"
		scene_root.add_child(_world_env)

	var env: Environment = base_env.duplicate(true) as Environment
	_world_env.environment = env
	_base_ssao_intensity = env.ssao_intensity
	_base_glow_intensity = env.glow_intensity
	_base_volumetric_density = env.volumetric_fog_density
	_base_fog_density = env.fog_density

	var pp: Dictionary = VisualArtDirection.preset_params(int(preset))
	if pp.has("exposure"):
		env.tonemap_exposure = float(pp["exposure"])

	if env.sky != null and env.sky.sky_material is ShaderMaterial:
		var sky_mat := env.sky.sky_material as ShaderMaterial
		if sky_mat.shader != null and sky_mat.shader.resource_path.ends_with("dusk_rift_sky.gdshader"):
			sky_mat.set_shader_parameter("rift_direction", VisualArtDirection.RIFT_DIRECTION)


func _setup_lighting(scene_root: Node) -> void:
	var p: Dictionary = VisualArtDirection.preset_params(int(preset))
	var rift_dir: Vector3 = VisualArtDirection.RIFT_DIRECTION.normalized()

	var key_light: DirectionalLight3D = _find_key_light(scene_root)
	if key_light == null:
		key_light = DirectionalLight3D.new()
		key_light.name = "DirectionalLight3D"
		scene_root.add_child(key_light)
	_key_light = key_light

	key_light.light_color = p.get("key_color", VisualArtDirection.LIGHT_WARM)
	key_light.light_energy = float(p.get("key_energy", 1.05))
	key_light.shadow_enabled = true
	key_light.shadow_opacity = 0.60 if preset == VisualArtDirection.PRESET_LOBBY else 0.44
	key_light.shadow_blur = 2.8
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	key_light.directional_shadow_max_distance = 45.0
	key_light.directional_shadow_blend_splits = true
	key_light.shadow_bias = 0.05
	key_light.shadow_normal_bias = 1.4
	var sun_dir: Vector3 = Vector3(0.34, 0.72, -0.60).normalized()
	key_light.rotation_degrees = VisualArtDirection.light_rotation_degrees_from_direction(sun_dir)

	if add_cool_fill_light:
		var fill: DirectionalLight3D = scene_root.get_node_or_null(FILL_LIGHT_NAME) as DirectionalLight3D
		if fill == null:
			fill = DirectionalLight3D.new()
			fill.name = FILL_LIGHT_NAME
			scene_root.add_child(fill)
		fill.shadow_enabled = false
		fill.light_color = VisualArtDirection.FILL_COOL
		fill.light_energy = float(p.get("fill_energy", 0.30))
		var opposite := Vector3(-rift_dir.x, maxf(rift_dir.y * 0.6, 0.15), -rift_dir.z)
		fill.rotation_degrees = VisualArtDirection.light_rotation_degrees_from_direction(opposite)

	if add_rift_light:
		var rift_light: SpotLight3D = scene_root.get_node_or_null(RIFT_LIGHT_NAME) as SpotLight3D
		if rift_light == null:
			rift_light = SpotLight3D.new()
			rift_light.name = RIFT_LIGHT_NAME
			scene_root.add_child(rift_light)
		rift_light.shadow_enabled = false
		rift_light.light_color = VisualArtDirection.RIFT_INNER
		rift_light.light_energy = float(p.get("rift_light_energy", 0.50))
		rift_light.spot_range = rift_light_distance * 2.2
		rift_light.spot_angle = 55.0
		rift_light.spot_angle_attenuation = 0.6
		rift_light.light_volumetric_fog_energy = 1.2
		var pos: Vector3 = rift_dir * rift_light_distance
		rift_light.position = pos
		if rift_light.is_inside_tree() and pos.length() > 0.01:
			rift_light.look_at(Vector3.ZERO, Vector3.UP)


func _find_key_light(scene_root: Node) -> DirectionalLight3D:
	var named: Node = scene_root.get_node_or_null("DirectionalLight3D")
	if named is DirectionalLight3D:
		return named as DirectionalLight3D
	for child in scene_root.get_children():
		if child is DirectionalLight3D and child.name != FILL_LIGHT_NAME:
			return child as DirectionalLight3D
	return null


func _apply_stylized_ground(scene_root: Node) -> void:
	var ground: Node = scene_root.get_node_or_null("Ground")
	if ground == null:
		return
	var ground_mat: Material = null
	if ResourceLoader.exists(GROUND_MAT_PATH):
		var src := load(GROUND_MAT_PATH) as ShaderMaterial
		if src != null and src.shader != null:
			var sm := src.duplicate() as ShaderMaterial
			var p: Dictionary = VisualArtDirection.preset_params(int(preset))
			sm.set_shader_parameter("horizon_haze_color", p.get("horizon_color", VisualArtDirection.SKY_HORIZON_COMBAT))
			ground_mat = sm
	if ground_mat == null:
		var fb := StandardMaterial3D.new()
		fb.albedo_color = Color(0.32, 0.36, 0.26)
		fb.roughness = 0.95
		ground_mat = fb
	if ground is MeshInstance3D:
		var gmi := ground as MeshInstance3D
		gmi.material_override = ground_mat
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in ground.get_children():
		if child is MeshInstance3D:
			var cmi := child as MeshInstance3D
			cmi.material_override = ground_mat
			cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_vfx(scene_root: Node) -> void:
	var existing: Node = scene_root.get_node_or_null("DuskRiftVFX")
	if existing != null:
		_vfx_node = existing
	elif ResourceLoader.exists(VFX_SCENE_PATH):
		var packed: PackedScene = load(VFX_SCENE_PATH) as PackedScene
		if packed != null:
			_vfx_node = packed.instantiate()
			_vfx_node.name = "DuskRiftVFX"
			scene_root.add_child(_vfx_node)
	if _vfx_node != null and _vfx_node.has_method("set_quality"):
		_vfx_node.call("set_quality", _quality)


func _setup_vignette(scene_root: Node) -> void:
	var existing := scene_root.get_node_or_null(VIGNETTE_LAYER_NAME) as CanvasLayer
	if existing != null:
		_vignette_layer = existing
		return
	if not ResourceLoader.exists(VIGNETTE_SHADER_PATH):
		return
	var sh := load(VIGNETTE_SHADER_PATH) as Shader
	if sh == null:
		return
	var layer := CanvasLayer.new()
	layer.name = VIGNETTE_LAYER_NAME
	layer.layer = -1 # fica atrás do HUD se HUD estiver em layer >= 0
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var pp: Dictionary = VisualArtDirection.preset_params(int(preset))
	mat.set_shader_parameter("vignette_strength", float(pp.get("vignette_strength", 0.16)))
	rect.material = mat
	layer.add_child(rect)
	scene_root.add_child(layer)
	_vignette_layer = layer


func _apply_character_skins(scene_root: Node) -> void:
	var opts := _scene_options()
	var is_lob: bool = preset == ScenePreset.LOBBY_ELVEN_CITADEL
	for n_name in ["Player", "Hero"]:
		var ch := scene_root.get_node_or_null(n_name)
		if ch is Node3D:
			_Skins.apply_to_character(ch as Node3D, _quality, is_lob, opts)
	for grp in ["player", "enemies", "enemy", "boss"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D and scene_root.is_ancestor_of(n) and n.get_node_or_null(_Skins.SKIN_NODE_NAME) == null:
				_Skins.apply_to_character(n as Node3D, _quality, is_lob, opts)


func _attach_character_contact_shadows(scene_root: Node) -> void:
	for grp in ["player", "enemies", "enemy", "boss"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D and scene_root.is_ancestor_of(n):
				VisualSceneryBuilder.attach_contact_shadow(n as Node3D, 0.72 if grp == "boss" else 0.55)
	var player := scene_root.get_node_or_null("Player") as Node3D
	if player != null:
		VisualSceneryBuilder.attach_contact_shadow(player, 0.58)


# ---------------------------------------------------------------- nós tardios & qualidade

func _hook_late_nodes() -> void:
	if _hooked:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	_hooked = true


func _process(delta: float) -> void:
	_tick_ambient_motion_v18(delta)
	if _setup_done and _scene_root != null and is_instance_valid(_scene_root):
		_ambient_t += delta
		# v16: Animação ambiente leve (flutuação/rotação do cristal rúnico do Santuário + pulso suave da luz rúnica)
		if _shrine_crystal == null and _ambient_t < 2.0:
			_shrine_crystal = _scene_root.find_child("ShrineRuneCrystal", true, false) as Node3D
			_shrine_light = _scene_root.find_child("ShrineRuneLight", true, false) as OmniLight3D
		if _shrine_crystal != null and is_instance_valid(_shrine_crystal):
			_shrine_crystal.position.y = 1.24 + sin(_ambient_t * 2.2) * 0.10
			_shrine_crystal.rotation.y += delta * 0.85
		if _shrine_light != null and is_instance_valid(_shrine_light):
			_shrine_light.light_energy = (1.65 if _quality >= 2 else 1.15) + sin(_ambient_t * 3.1) * 0.18
		if _brazier_flames.is_empty() and _ambient_t < 2.0:
			for bn in ["LobbyBrazier_L", "LobbyBrazier_R"]:
				var bnode := _scene_root.find_child(bn, true, false)
				if bnode != null:
					var bf := bnode.find_child("BrazierFlameOuter", true, false) as Node3D
					if bf != null:
						_brazier_flames.append(bf)
		for fi in range(_brazier_flames.size()):
			var bf := _brazier_flames[fi]
			if bf != null and is_instance_valid(bf):
				bf.scale.y = 1.0 + sin(_ambient_t * 6.4 + float(fi) * 1.9) * 0.08
	if not _setup_done or quality_override >= 0:
		return
	_quality_poll += delta
	if _quality_poll < 0.5:
		return
	_quality_poll = 0.0
	var q: int = _resolve_quality()
	if q != _quality:
		apply_quality(q)


func _exit_tree() -> void:
	var tree: SceneTree = get_tree()
	if _hooked and tree != null and tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	_hooked = false
	_pending_late.clear()
	_setup_done = false


func _on_node_added(node: Node) -> void:
	if enable_ui_theme and node is Label:
		var l := node as Label
		if l.text.is_valid_int() or l.text.begins_with("-") or l.text.begins_with("+"):
			_UITheme.style_floating_label(l)
		return
	if not (node is MeshInstance3D or node is MultiMeshInstance3D or node is CharacterBody3D):
		return
	_pending_late.append(node)
	if not _late_flush_queued:
		_late_flush_queued = true
		call_deferred("_flush_late_nodes")


func _flush_late_nodes() -> void:
	_late_flush_queued = false
	var pending: Array[Node] = _pending_late
	_pending_late = []
	var opts: Dictionary = _scene_options()
	for node in pending:
		if node == null or not is_instance_valid(node) or not node.is_inside_tree():
			continue
		if _scene_root != null and not _scene_root.is_ancestor_of(node):
			continue
		if _has_skipped_ancestor(node):
			continue
		if enable_character_skins and node is CharacterBody3D:
			_Skins.apply_to_character(node as Node3D, _quality, preset == ScenePreset.LOBBY_ELVEN_CITADEL, opts)
			continue
		KayKitPainterlyApplier.apply_to_node(node, opts)
		if node is MeshInstance3D:
			var parent := node.get_parent()
			if parent is CharacterBody3D and (parent.is_in_group("enemies") or parent.is_in_group("enemy") or parent.is_in_group("boss")):
				if enable_character_skins and parent.get_node_or_null(_Skins.SKIN_NODE_NAME) == null:
					_Skins.apply_to_character(parent as Node3D, _quality, false, opts)
				elif enable_contact_shadows:
					VisualSceneryBuilder.attach_contact_shadow(parent as Node3D, 0.55)


func _has_skipped_ancestor(node: Node) -> bool:
	var current: Node = node
	while current != null and current != _scene_root:
		var n: String = String(current.name)
		if n == "Ground" or n == "DuskRiftVFX" or n == "LobbyStage" or n == "CombatVisualScenery" or current.is_in_group("no_painterly") or current.has_meta("no_painterly"):
			return true
		current = current.get_parent()
	return false


func _fallback_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = VisualArtDirection.SKY_HORIZON_COMBAT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.64)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = VisualArtDirection.FOG_DUSK
	env.fog_density = 0.005
	return env


func _optimize_multimeshes(scene_root: Node) -> void:
	var stack: Array[Node] = [scene_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MultiMeshInstance3D:
			var n: String = String(node.name).to_lower()
			var foliage: bool = n.contains("leaf") or n.contains("bush") or n.contains("grass") or n.contains("tree") or n.contains("folha") or n.contains("canop")
			KayKitPainterlyApplier.optimize_multimesh(node as MultiMeshInstance3D, _quality, foliage)
		for child in node.get_children():
			stack.append(child)


func _frame_lobby_camera_v18(scene_root: Node) -> void:
	# v18: Enquadramento equilibrado da câmera do Lobby — herói centralizado com folga generosa acima da crista do Guerreiro e vista ampla da balaustrada/cidadela
	if not is_instance_valid(scene_root):
		return
	var cam := scene_root.get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		var cams := scene_root.find_children("*", "Camera3D", true, false)
		if not cams.is_empty():
			cam = cams[0] as Camera3D
	if cam == null:
		return
	# v19: Herói + pedestal totalmente acima do painel de seleção inferior, mantendo folga generosa sobre a crista
	cam.fov = 52.0
	cam.position = Vector3(0.0, 2.24, 6.05)
	cam.look_at(Vector3(0.0, 0.68, 0.0), Vector3.UP)


func _cache_ambient_nodes_v18() -> void:
	_v18_float_nodes.clear()
	_v18_float_base_y.clear()
	if _quality <= 0 or not is_instance_valid(_scenery_node):
		return
	for n in _scenery_node.find_children("*", "Node3D", true, false):
		var nm := n.name
		if nm == "ElvenGuardianStatue" or nm == "LobbyGrandVistaV18":
			for ch in n.get_children():
				if ch is MeshInstance3D and (ch as MeshInstance3D).is_in_group("no_painterly") and ch.position.y > 2.6:
					_v18_float_nodes.append(ch as Node3D)
					_v18_float_base_y.append((ch as Node3D).position.y)

func _tick_ambient_motion_v18(delta: float) -> void:
	if _quality <= 0 or _v18_float_nodes.is_empty():
		return
	_v18_ambient_t += delta
	for i in range(_v18_float_nodes.size()):
		var nd := _v18_float_nodes[i]
		if is_instance_valid(nd):
			nd.position.y = _v18_float_base_y[i] + sin(_v18_ambient_t * 2.2 + float(i) * 1.1) * 0.045
			nd.rotation.y += delta * 0.55
