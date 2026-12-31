class_name VisualSceneryBuilder
extends RefCounted
const _Skins := preload("res://scripts/visual/VisualCharacterSkins.gd")

## v5 — Construtor modular de cenário para Lobby (Terraço da Cidadela Élfica)
## e Combate (Horizonte sem emenda, árvores de outono em MultiMesh, torres
## distantes da cidadela sob a Fenda Dourada, rochas/ruínas e raios de luz).
## Tudo com custo baixo (MultiMesh, sem sombras em cenário distante,
## visibility_range ajustável por qualidade).

const GROUND_MAT_PATH := "res://materials/mat_stylized_ground.tres"
const FOLIAGE_MAT_PATH := "res://materials/mat_autumn_foliage.tres"
const BACKDROP_MAT_PATH := "res://materials/mat_citadel_backdrop.tres"
const GOD_RAYS_MAT_PATH := "res://materials/mat_rift_god_rays.tres"
const CONTACT_SHADOW_MAT_PATH := "res://materials/mat_contact_shadow.tres"
const BANNER_MAT_PATH := "res://materials/mat_cloth_banner.tres"


# ================================================================ utilitários

static func make_painterly_mat(color: Color, quality: int, extra: Dictionary = {}) -> Material:
	var std := StandardMaterial3D.new()
	std.albedo_color = color
	std.roughness = 0.88
	var holder := MeshInstance3D.new()
	holder.mesh = BoxMesh.new()
	holder.material_override = std
	var opts := {"enable_outline": false, "quality": quality}
	KayKitPainterlyApplier.apply_to_node(holder, opts)
	var mat: Material = holder.material_override
	holder.free()
	if mat is ShaderMaterial:
		var sm := (mat as ShaderMaterial).duplicate() as ShaderMaterial
		for k in extra.keys():
			sm.set_shader_parameter(String(k), extra[k])
		return sm
	return std


static func make_backdrop_mat(haze_color: Color, haze_amount: float, enable_windows: bool = true) -> Material:
	if ResourceLoader.exists(BACKDROP_MAT_PATH):
		var src := load(BACKDROP_MAT_PATH) as ShaderMaterial
		if src != null and src.shader != null:
			var sm := src.duplicate() as ShaderMaterial
			sm.set_shader_parameter("haze_color", haze_color)
			sm.set_shader_parameter("haze_amount", haze_amount)
			sm.set_shader_parameter("enable_windows", enable_windows)
			return sm
	var fb := StandardMaterial3D.new()
	fb.albedo_color = haze_color.lerp(Color(0.55, 0.50, 0.58), 0.5)
	fb.roughness = 1.0
	return fb


static func attach_contact_shadow(target: Node3D, radius: float = 0.65) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.get_node_or_null("VisualContactShadow") != null:
		return
	if not ResourceLoader.exists(CONTACT_SHADOW_MAT_PATH):
		return
	var mat := load(CONTACT_SHADOW_MAT_PATH) as Material
	if mat == null:
		return
	var quad := MeshInstance3D.new()
	quad.name = "VisualContactShadow"
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	quad.mesh = pm
	quad.material_override = mat
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.add_to_group("no_painterly")
	# v14: Ancora sempre no plano do chão (world y=0.03), mesmo quando target (Player/Enemy) tem pivô em y=0.5!
	var local_y: float = 0.03
	if target.is_inside_tree():
		local_y = clampf(0.03 - target.global_position.y, -1.5, 0.03)
	quad.position = Vector3(0.0, local_y, 0.0)
	target.add_child(quad)


# ================================================================ LOBBY

static func build_lobby_stage(scene_root: Node, quality: int, with_backdrop: bool, with_placeholder_hero: bool) -> Node3D:
	var existing: Node = scene_root.get_node_or_null("LobbyStage")
	if existing is Node3D:
		return existing as Node3D

	var stage := Node3D.new()
	stage.name = "LobbyStage"
	stage.add_to_group("no_painterly")
	scene_root.add_child(stage)

	var stone_ivory: Material = make_painterly_mat(VisualArtDirection.STONE_IVORY.darkened(0.05), quality)
	var stone_fluted: Material = make_painterly_mat(VisualArtDirection.STONE_IVORY.darkened(0.03), quality, {
		"fluting_strength": 0.075,
		"fluting_count": 14.0,
	})
	var stone_base: Material = make_painterly_mat(VisualArtDirection.STONE_SANDSTONE.darkened(0.08), quality)
	var gold_mat: Material = make_painterly_mat(VisualArtDirection.GOLD_TRIM, quality, {
		"metallic_sheen": 0.75,
		"specular_strength": 0.22,
	})

	# 1. Piso circular do terraço: lajotas menores de pedra marfim, juntas suaves,
	#    sem auto-sombra (elimina listras/shadow acne).
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "LobbyFloor"
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 7.2
	floor_mesh.bottom_radius = 7.6
	floor_mesh.height = 0.34
	floor_mesh.radial_segments = 64
	floor_mi.mesh = floor_mesh
	floor_mi.material_override = _lobby_floor_material(stone_base)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mi.position = Vector3(0.0, -0.17, 0.0)
	stage.add_child(floor_mi)

	# 2. Balaustrada baixa na borda traseira do terraço (tira o aspecto de disco flutuante)
	var rail_root := Node3D.new()
	rail_root.name = "TerraceBalustrade"
	stage.add_child(rail_root)
	for i in range(11):
		var a: float = deg_to_rad(185.0 + 17.0 * float(i))
		var rx: float = cos(a) * 6.85
		var rz: float = sin(a) * 6.85
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.14
		pm.bottom_radius = 0.18
		pm.height = 0.62
		pm.radial_segments = 10
		post.mesh = pm
		post.material_override = stone_base
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		post.position = Vector3(rx, 0.31, rz)
		rail_root.add_child(post)
		if i < 10:
			var a2: float = deg_to_rad(185.0 + 17.0 * float(i + 1))
			var p1 := Vector3(rx, 0.56, rz)
			var p2 := Vector3(cos(a2) * 6.85, 0.56, sin(a2) * 6.85)
			var seg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(p1.distance_to(p2) + 0.08, 0.12, 0.22)
			seg.mesh = bm
			seg.material_override = stone_ivory
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.position = (p1 + p2) * 0.5
			seg.rotation.y = -atan2(p2.z - p1.z, p2.x - p1.x)
			rail_root.add_child(seg)

	# 3. Pedestal em 3 camadas com filete dourado e anel luminoso suave
	var hero: Node3D = scene_root.get_node_or_null("Hero") as Node3D
	var hero_pos: Vector3 = hero.global_position if hero != null else Vector3.ZERO
	_build_hero_pedestal(stage, hero_pos, stone_ivory, stone_base, gold_mat)
	# v17: Incrustação sutil e desgastada em latão antigo no piso do Lobby + pétalas/folhas de outono caídas cobrindo parcialmente os anéis
	var compass := Node3D.new()
	compass.name = "LobbyRunicCompass"
	stage.add_child(compass)
	var worn_brass := make_painterly_mat(Color(0.68, 0.58, 0.42), quality, {"metallic_sheen": 0.34, "specular_strength": 0.18, "height_ao_strength": 0.10})
	var faint_brass := make_painterly_mat(Color(0.73, 0.65, 0.52), quality, {"metallic_sheen": 0.22, "specular_strength": 0.12})
	for ri_idx in range(2):
		var rad_r: float = 2.62 if ri_idx == 0 else 3.78
		var cring := MeshInstance3D.new()
		var ctm := TorusMesh.new(); ctm.inner_radius = rad_r - 0.018; ctm.outer_radius = rad_r + 0.018; ctm.rings = 48; ctm.ring_segments = 6
		cring.mesh = ctm
		cring.position = Vector3(hero_pos.x, 0.005, hero_pos.z)
		cring.scale = Vector3(1.0, 0.10, 1.0)
		cring.material_override = worn_brass if ri_idx == 0 else faint_brass
		cring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		compass.add_child(cring)
	# Apenas 4 marcadores cardeais curtos e discretos (em vez de 8 raios chamativos)
	for si in range(4):
		var sang := float(si) * PI * 0.5 + PI * 0.25
		var spoke := MeshInstance3D.new()
		var sbm := BoxMesh.new(); sbm.size = Vector3(0.026, 0.005, 0.58)
		spoke.mesh = sbm
		spoke.position = Vector3(hero_pos.x + sin(sang) * 3.18, 0.004, hero_pos.z + cos(sang) * 3.18)
		spoke.rotation.y = sang
		spoke.material_override = faint_brass
		spoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		compass.add_child(spoke)
	# Folhas e pétalas de outono caídas suavizando organicamente os anéis de latão no piso
	var petal_mats := [
		make_painterly_mat(Color(0.84, 0.52, 0.20), 1),
		make_painterly_mat(Color(0.76, 0.30, 0.18), 1),
		make_painterly_mat(Color(0.90, 0.72, 0.30), 1),
	]
	var leaf_spots := [
		Vector3(-2.5, 0.012,  1.2), Vector3(-2.7, 0.012,  0.9), Vector3(-1.9, 0.012,  2.1),
		Vector3( 2.4, 0.012,  1.4), Vector3( 2.8, 0.012,  0.7), Vector3( 3.5, 0.012,  1.3),
		Vector3(-3.4, 0.012,  1.1), Vector3(-3.6, 0.012, -0.4), Vector3( 3.7, 0.012, -0.5),
		Vector3(-1.2, 0.012,  2.5), Vector3( 1.5, 0.012,  2.3), Vector3( 0.4, 0.012,  3.6),
		Vector3(-2.2, 0.012, -1.8), Vector3( 2.3, 0.012, -1.6), Vector3(-0.9, 0.012,  3.7),
	]
	for li in range(leaf_spots.size()):
		var lf := MeshInstance3D.new()
		var lfm := CylinderMesh.new(); lfm.top_radius = 0.08 + float(li % 3) * 0.025; lfm.bottom_radius = lfm.top_radius; lfm.height = 0.008; lfm.radial_segments = 6
		lf.mesh = lfm
		lf.position = hero_pos + leaf_spots[li]
		lf.scale = Vector3(1.4, 1.0, 0.78)
		lf.rotation.y = float(li) * 1.15
		lf.material_override = petal_mats[li % petal_mats.size()]
		lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		compass.add_child(lf)

	# 4. 5 Colunas élficas caneladas + arcos ligando colunas adjacentes
	var col_positions: Array[Vector3] = []
	var col_tops: Array[float] = []
	for i in range(5):
		var ang: float = deg_to_rad(198.0 + 36.0 * float(i))
		var cx: float = cos(ang) * 5.65
		var cz: float = sin(ang) * 5.65
		var h: float = 4.35 if i % 2 == 0 else 3.85
		col_positions.append(Vector3(cx, 0.0, cz))
		col_tops.append(0.32 + h)
		_build_elven_column(stage, i, cx, cz, h, stone_fluted, stone_ivory, stone_base, gold_mat)

	# Arcos finos ligando os topos das colunas
	for i in range(4):
		_build_column_arch(stage, col_positions[i], col_positions[i + 1], minf(col_tops[i], col_tops[i + 1]), stone_ivory, gold_mat)

	_build_lobby_kaykit_accents(stage, quality)
	# 4b. Estandartes élficos com vento nas colunas laterais
	_build_lobby_banners(stage, col_positions)

	# 5. Duas lanternas élficas flanqueando o herói
	_build_elven_lantern(stage, Vector3(-2.65, 0.0, -1.75), stone_ivory, gold_mat, quality)
	_build_elven_lantern(stage, Vector3(2.65, 0.0, -1.75), stone_ivory, gold_mat, quality)

	# 6. Backdrop da cidadela + árvores de outono orgânicas
	if with_backdrop:
		_build_lobby_backdrop(stage, quality)

	# 7. Skin estilizada do herói no Lobby (acompanha troca de classe em tempo real)
	if with_placeholder_hero and hero != null:
		var cls: String = _Skins.detect_hero_class(hero)
		_Skins.attach_hero_skin(hero, cls, quality, true)
	elif hero != null:
		attach_contact_shadow(hero, 0.7)

	return stage


static func _build_hero_pedestal(stage: Node3D, hero_pos: Vector3, stone_ivory: Material, stone_base: Material, gold_mat: Material) -> void:
	var ped_root := Node3D.new()
	ped_root.name = "HeroPedestal"
	stage.add_child(ped_root)
	ped_root.global_position = Vector3(hero_pos.x, 0.0, hero_pos.z)

	# Degrau inferior
	var t1 := MeshInstance3D.new()
	var m1 := CylinderMesh.new()
	m1.top_radius = 1.65
	m1.bottom_radius = 1.82
	m1.height = 0.12
	m1.radial_segments = 48
	t1.mesh = m1
	t1.material_override = stone_base
	t1.position = Vector3(0.0, 0.06, 0.0)
	ped_root.add_child(t1)

	# Degrau principal
	var t2 := MeshInstance3D.new()
	var m2 := CylinderMesh.new()
	m2.top_radius = 1.28
	m2.bottom_radius = 1.44
	m2.height = 0.14
	m2.radial_segments = 48
	t2.mesh = m2
	t2.material_override = stone_ivory
	t2.position = Vector3(0.0, 0.17, 0.0)
	ped_root.add_child(t2)

	# Filete dourado na borda do degrau principal
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 1.25
	rm.outer_radius = 1.33
	rm.rings = 36
	rm.ring_segments = 10
	ring.mesh = rm
	ring.material_override = gold_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0.0, 0.24, 0.0)
	ped_root.add_child(ring)

	# Anel rúnico suave no topo do pedestal
	var glow_ring := MeshInstance3D.new()
	glow_ring.name = "PedestalGlowRing"
	var gm := TorusMesh.new()
	gm.inner_radius = 0.86
	gm.outer_radius = 0.91
	gm.rings = 36
	gm.ring_segments = 8
	glow_ring.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_color = Color(1.0, 0.86, 0.48, 0.55)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_ring.material_override = gmat
	glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow_ring.position = Vector3(0.0, 0.245, 0.0)
	ped_root.add_child(glow_ring)


static func _build_elven_column(stage: Node3D, idx: int, cx: float, cz: float, h: float, fluted_mat: Material, ivory_mat: Material, base_mat: Material, gold_mat: Material) -> void:
	var plinth := MeshInstance3D.new()
	plinth.name = "CitadelColumnBase%d" % idx
	var pm := BoxMesh.new()
	pm.size = Vector3(0.96, 0.26, 0.96)
	plinth.mesh = pm
	plinth.material_override = base_mat
	plinth.position = Vector3(cx, 0.13, cz)
	stage.add_child(plinth)

	var torus_base := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.41
	tm.rings = 20
	tm.ring_segments = 8
	torus_base.mesh = tm
	torus_base.material_override = ivory_mat
	torus_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torus_base.position = Vector3(cx, 0.29, cz)
	stage.add_child(torus_base)

	var col := MeshInstance3D.new()
	col.name = "CitadelColumn%d" % idx
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.34
	cm.height = h
	cm.radial_segments = 28
	col.mesh = cm
	col.material_override = fluted_mat
	col.position = Vector3(cx, 0.30 + h * 0.5, cz)
	stage.add_child(col)

	# Duas faixas douradas delicadas (meio-alto e abaixo do capitel)
	for frac in [0.58, 0.92]:
		var band := MeshInstance3D.new()
		var bm := TorusMesh.new()
		var r_here: float = lerpf(0.34, 0.24, frac)
		bm.inner_radius = r_here - 0.03
		bm.outer_radius = r_here + 0.04
		bm.rings = 24
		bm.ring_segments = 8
		band.mesh = bm
		band.material_override = gold_mat
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		band.position = Vector3(cx, 0.30 + h * frac, cz)
		stage.add_child(band)

	var cap := MeshInstance3D.new()
	cap.name = "CitadelColumnCap%d" % idx
	var cap_m := CylinderMesh.new()
	cap_m.top_radius = 0.48
	cap_m.bottom_radius = 0.26
	cap_m.height = 0.28
	cap_m.radial_segments = 24
	cap.mesh = cap_m
	cap.material_override = ivory_mat
	cap.position = Vector3(cx, 0.30 + h + 0.14, cz)
	stage.add_child(cap)

	var abacus := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.92, 0.12, 0.92)
	abacus.mesh = am
	abacus.material_override = base_mat
	abacus.position = Vector3(cx, 0.30 + h + 0.34, cz)
	stage.add_child(abacus)


static func _build_column_arch(stage: Node3D, p1: Vector3, p2: Vector3, top_y: float, stone_mat: Material, gold_mat: Material) -> void:
	var mid: Vector3 = (p1 + p2) * 0.5
	var span: float = p1.distance_to(p2)
	var yaw: float = -atan2(p2.z - p1.z, p2.x - p1.x)
	# Arco suave feito de 5 segmentos inclinados
	var steps := 5
	for s in range(steps):
		var t0: float = float(s) / float(steps)
		var t1: float = float(s + 1) / float(steps)
		var tm: float = (t0 + t1) * 0.5
		var rise0: float = sin(t0 * PI) * 0.85
		var rise1: float = sin(t1 * PI) * 0.85
		var a := p1.lerp(p2, t0) + Vector3(0.0, top_y + 0.25 + rise0, 0.0)
		var b := p1.lerp(p2, t1) + Vector3(0.0, top_y + 0.25 + rise1, 0.0)
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(a.distance_to(b) + 0.10, 0.24, 0.32)
		seg.mesh = bm
		seg.material_override = gold_mat if s == 2 else stone_mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.position = (a + b) * 0.5
		seg.rotation.y = yaw
		var dy: float = b.y - a.y
		var dxz: float = Vector2(b.x - a.x, b.z - a.z).length()
		seg.rotation.z = atan2(dy, maxf(dxz, 0.001))
		stage.add_child(seg)
	var _unused = mid + Vector3(span, 0.0, 0.0)


static func _build_elven_lantern(stage: Node3D, pos: Vector3, stone_mat: Material, gold_mat: Material, quality: int) -> void:
	var root := Node3D.new()
	root.name = "ElvenLantern"
	root.position = pos
	stage.add_child(root)

	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.13
	pm.height = 1.45
	pm.radial_segments = 12
	post.mesh = pm
	post.material_override = stone_mat
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	post.position = Vector3(0.0, 0.725, 0.0)
	root.add_child(post)

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.22
	cm.height = 0.22
	cm.radial_segments = 12
	cap.mesh = cm
	cap.material_override = gold_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.position = Vector3(0.0, 1.82, 0.0)
	root.add_child(cap)

	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.13
	om.height = 0.28
	om.radial_segments = 12
	om.rings = 8
	orb.mesh = om
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = Color(1.0, 0.90, 0.62)
	emat.emission_enabled = true
	emat.emission = Color(1.0, 0.78, 0.36)
	emat.emission_energy_multiplier = 2.0
	orb.material_override = emat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.position = Vector3(0.0, 1.58, 0.0)
	root.add_child(orb)

	var light := OmniLight3D.new()
	light.name = "LanternLight"
	light.light_color = Color(1.0, 0.80, 0.44)
	light.light_energy = 0.30
	light.omni_range = 3.5
	light.shadow_enabled = false
	light.visible = quality >= KayKitPainterlyApplier.QualityPreset.MEDIUM
	light.position = Vector3(0.0, 1.60, 0.0)
	root.add_child(light)


static func _lobby_floor_material(fallback: Material) -> Material:
	if not ResourceLoader.exists(GROUND_MAT_PATH):
		return fallback
	var src := load(GROUND_MAT_PATH) as ShaderMaterial
	if src == null or src.shader == null:
		return fallback
	var mat := src.duplicate() as ShaderMaterial
	mat.set_shader_parameter("stone_everywhere", 1.0)
	mat.set_shader_parameter("stone_tile_scale", 2.0)
	mat.set_shader_parameter("mortar_strength", 0.05)
	mat.set_shader_parameter("mortar_color", Color(0.50, 0.48, 0.45))
	mat.set_shader_parameter("moss_in_cracks", 0.18)
	mat.set_shader_parameter("litter_coverage", 0.0)
	mat.set_shader_parameter("edge_darkening", 0.08)
	mat.set_shader_parameter("map_half_size", 7.2)
	mat.set_shader_parameter("edge_fade_width", 2.2)
	mat.set_shader_parameter("horizon_haze_strength", 0.0)
	mat.set_shader_parameter("stone_color_a", Color(0.56, 0.54, 0.50))
	mat.set_shader_parameter("stone_color_b", Color(0.66, 0.63, 0.58))
	return mat


static func _build_lobby_backdrop(stage: Node3D, quality: int) -> void:
	var back := Node3D.new()
	back.name = "CitadelBackdrop"
	stage.add_child(back)

	# 1. Árvores de outono orgânicas (tronco marrom-casca afilado com galhos + copa em cachos)
	var bark_mat: Material = make_painterly_mat(VisualArtDirection.TREE_BARK, quality, {
		"brush_strength": 0.06,
		"height_ao_strength": 0.28,
		"ground_contact_ao": 0.12,
	})
	var foliage_mat: Material = null
	if ResourceLoader.exists(FOLIAGE_MAT_PATH):
		foliage_mat = load(FOLIAGE_MAT_PATH) as Material
	if foliage_mat == null:
		foliage_mat = make_painterly_mat(VisualArtDirection.AUTUMN_AMBER, quality)

	var tree_specs := [
		{"ang": 212.0, "dist": 10.8, "scale": 1.05, "seed": 1.1},
		{"ang": 244.0, "dist": 13.5, "scale": 0.95, "seed": 2.3},
		{"ang": 292.0, "dist": 13.2, "scale": 1.00, "seed": 3.7},
		{"ang": 326.0, "dist": 10.6, "scale": 1.08, "seed": 4.9},
	]
	for spec in tree_specs:
		var a: float = deg_to_rad(float(spec["ang"]))
		var r: float = float(spec["dist"])
		var pos := Vector3(cos(a) * r, -0.6, sin(a) * r)
		_build_autumn_tree(back, pos, float(spec["scale"]), float(spec["seed"]), bark_mat, foliage_mat)

	# 2. Arquitetura élfica distante com fade atmosférico (torres esguias + pontes em arco)
	var spire_mat: Material = make_backdrop_mat(VisualArtDirection.SKY_HORIZON_LOBBY, 0.56, true)
	var bridge_mat: Material = make_backdrop_mat(VisualArtDirection.SKY_HORIZON_LOBBY, 0.62, false)
	# v16: Cidadela Élfica distante mais imponente e visível entre as colunas do terraço + torres extras de profundidade
	var spire_specs := [
		{"ang": 216.0, "dist": 36.0, "h": 16.0, "r": 1.30},
		{"ang": 238.0, "dist": 40.0, "h": 19.5, "r": 1.48},
		{"ang": 258.0, "dist": 46.0, "h": 22.5, "r": 1.65},
		{"ang": 282.0, "dist": 45.0, "h": 21.5, "r": 1.58},
		{"ang": 304.0, "dist": 39.0, "h": 18.5, "r": 1.42},
		{"ang": 324.0, "dist": 35.0, "h": 15.5, "r": 1.28},
	]
	var spire_pts: Array[Vector3] = []
	for sp in spire_specs:
		var a2: float = deg_to_rad(float(sp["ang"]))
		var d2: float = float(sp["dist"])
		var pt := Vector3(cos(a2) * d2, -4.6, sin(a2) * d2)
		spire_pts.append(pt)
		_build_elven_spire(back, pt, float(sp["h"]), float(sp["r"]), spire_mat)

	# Pontes em arco élfico ligando as torres distantes
	for i in range(spire_pts.size() - 1):
		var a_pt: Vector3 = spire_pts[i] + Vector3(0.0, 11.4, 0.0)
		var b_pt: Vector3 = spire_pts[i + 1] + Vector3(0.0, 11.4, 0.0)
		_build_distant_arch_bridge(back, a_pt, b_pt, bridge_mat)

	# v15: Vista panorâmica do terraço do Lobby — colinas distantes enevoadas + raios dourados suaves da Fenda
	var hill_mat: Material = make_backdrop_mat(VisualArtDirection.SKY_HORIZON_LOBBY, 0.76, false)
	var lobby_hills := [
		{"pos": Vector3(-34.0, -10.5, -62.0), "s": Vector3(22.0, 11.5, 16.0)},
		{"pos": Vector3(-14.0, -11.2, -68.0), "s": Vector3(20.0, 10.0, 15.0)},
		{"pos": Vector3(  8.0, -11.5, -72.0), "s": Vector3(24.0, 10.8, 16.0)},
		{"pos": Vector3( 30.0, -10.2, -62.0), "s": Vector3(22.0, 11.8, 16.0)},
	]
	for lh in lobby_hills:
		var hm := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 16; sm.rings = 8
		hm.mesh = sm
		hm.position = lh["pos"] as Vector3
		hm.scale = lh["s"] as Vector3
		hm.material_override = hill_mat
		hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		back.add_child(hm)
	if quality >= 1:
		_build_lobby_god_rays(stage, quality)


static func _build_autumn_tree(parent: Node3D, pos: Vector3, sc: float, seed_v: float, bark_mat: Material, foliage_mat: Material) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * sc
	parent.add_child(tree)

	# Base com raízes abertas + tronco afilado marrom-casca
	var root_flare := MeshInstance3D.new()
	var rfm := CylinderMesh.new()
	rfm.top_radius = 0.28
	rfm.bottom_radius = 0.52
	rfm.height = 0.75
	rfm.radial_segments = 10
	root_flare.mesh = rfm
	root_flare.material_override = bark_mat
	root_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_flare.position = Vector3(0.0, 0.35, 0.0)
	tree.add_child(root_flare)

	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.14
	tm.bottom_radius = 0.30
	tm.height = 3.1
	tm.radial_segments = 10
	trunk.mesh = tm
	trunk.material_override = bark_mat
	trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trunk.position = Vector3(0.0, 2.0, 0.0)
	trunk.rotation.z = sin(seed_v * 3.1) * 0.07
	tree.add_child(trunk)

	# 3 galhos principais saindo do tronco
	for b in range(3):
		var ba: float = seed_v * 2.0 + float(b) * 2.1
		var br := MeshInstance3D.new()
		var brm := CylinderMesh.new()
		brm.top_radius = 0.06
		brm.bottom_radius = 0.12
		brm.height = 1.45
		brm.radial_segments = 8
		br.mesh = brm
		br.material_override = bark_mat
		br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		br.position = Vector3(cos(ba) * 0.45, 3.1 + float(b) * 0.18, sin(ba) * 0.45)
		br.rotation.z = -cos(ba) * 0.58
		br.rotation.x = sin(ba) * 0.58
		tree.add_child(br)

	# Copa em 7 cachos orgânicos achatados e sobrepostos
	var offsets := [
		Vector3(0.0, 4.15, 0.0),
		Vector3(0.95, 3.75, 0.35),
		Vector3(-0.92, 3.70, 0.25),
		Vector3(0.35, 3.80, -0.88),
		Vector3(-0.45, 3.65, -0.78),
		Vector3(0.55, 4.45, -0.15),
		Vector3(-0.50, 4.35, 0.30),
	]
	var radii := [1.18, 0.95, 0.92, 0.88, 0.85, 0.82, 0.78]
	for i in range(offsets.size()):
		var cl := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radii[i]
		sm.height = radii[i] * 1.38
		sm.radial_segments = 14
		sm.rings = 8
		cl.mesh = sm
		cl.material_override = foliage_mat
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cl.position = offsets[i]
		cl.scale = Vector3(1.12, 0.82, 1.05)
		cl.rotation.y = seed_v + float(i) * 1.1
		tree.add_child(cl)


static func _build_elven_spire(parent: Node3D, pos: Vector3, h: float, r: float, mat: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var body := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = r * 0.72
	bm.bottom_radius = r
	bm.height = h
	bm.radial_segments = 12
	body.mesh = bm
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.position = Vector3(0.0, h * 0.5, 0.0)
	root.add_child(body)

	# Anel de mirante no topo
	var crown := MeshInstance3D.new()
	var crm := CylinderMesh.new()
	crm.top_radius = r * 0.95
	crm.bottom_radius = r * 0.72
	crm.height = 0.8
	crm.radial_segments = 12
	crown.mesh = crm
	crown.material_override = mat
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.position = Vector3(0.0, h + 0.35, 0.0)
	root.add_child(crown)

	# Telhado pontudo élfico esguio
	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.04
	rm.bottom_radius = r * 1.05
	rm.height = h * 0.48
	rm.radial_segments = 12
	roof.mesh = rm
	roof.material_override = mat
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roof.position = Vector3(0.0, h + 0.70 + (h * 0.48) * 0.5, 0.0)
	root.add_child(roof)


static func _has_mesh(node: Node) -> bool:
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			return true
		for c in n.get_children():
			stack.append(c)
	return false


static func _add_placeholder_hero(hero: Node3D, quality: int) -> void:
	if hero.get_node_or_null("VisualPlaceholderHero") != null:
		return
	var root := Node3D.new()
	root.name = "VisualPlaceholderHero"
	hero.add_child(root)
	root.position = Vector3(0.0, 0.24, 0.0)

	var tunic_mat := StandardMaterial3D.new()
	tunic_mat.albedo_color = Color(0.24, 0.38, 0.66)
	var cape_mat := StandardMaterial3D.new()
	cape_mat.albedo_color = Color(0.56, 0.19, 0.20)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = VisualArtDirection.GOLD_TRIM
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.90, 0.74, 0.62)

	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.33
	capsule.height = 1.24
	body.mesh = capsule
	body.material_override = tunic_mat
	body.position = Vector3(0.0, 0.76, 0.0)
	root.add_child(body)

	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.23
	sphere.height = 0.46
	head.mesh = sphere
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.58, 0.0)
	root.add_child(head)

	var belt := MeshInstance3D.new()
	var belt_mesh := CylinderMesh.new()
	belt_mesh.top_radius = 0.35
	belt_mesh.bottom_radius = 0.35
	belt_mesh.height = 0.11
	belt.mesh = belt_mesh
	belt.material_override = trim_mat
	belt.position = Vector3(0.0, 0.70, 0.0)
	root.add_child(belt)

	# Ombreiras douradas
	for sx in [-0.36, 0.36]:
		var pauldron := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.16
		pm.height = 0.22
		pauldron.mesh = pm
		pauldron.material_override = trim_mat
		pauldron.position = Vector3(sx, 1.18, 0.0)
		root.add_child(pauldron)

	# Capa curta nas costas
	var cape := MeshInstance3D.new()
	var cpm := BoxMesh.new()
	cpm.size = Vector3(0.58, 0.88, 0.08)
	cape.mesh = cpm
	cape.material_override = cape_mat
	cape.position = Vector3(0.0, 0.82, -0.32)
	cape.rotation.x = 0.14
	root.add_child(cape)

	KayKitPainterlyApplier.apply_to_node(root, {"quality": quality})
	attach_contact_shadow(root, 0.65)


# ================================================================ COMBATE

static func build_combat_scenery(scene_root: Node, quality: int) -> Node3D:
	var existing: Node = scene_root.get_node_or_null("CombatVisualScenery")
	if existing is Node3D:
		return existing as Node3D

	var scenery := Node3D.new()
	scenery.name = "CombatVisualScenery"
	scenery.add_to_group("no_painterly")
	scene_root.add_child(scenery)

	# 1. Horizon skirt sem emenda ao redor do plano 50x50
	_build_combat_skirt(scene_root, scenery)

	# 2. Linha de árvores de outono distante em MultiMesh (2 draw calls no total!)
	_build_combat_treeline_multimesh(scenery, quality)

	# 3. Torres distantes da Cidadela Élfica recortadas sob a Fenda Dourada
	_build_combat_distant_citadel(scenery)

	# 4. Rochas musgosas e pilares em ruína nas bordas externas (MultiMesh)
	_build_combat_edge_props_multimesh(scenery, quality)

	# 4b. Tufos de grama 3D e flores de outono em MultiMesh (detalhe nítido perto da câmera)
	_build_combat_grass_tufts_multimesh(scenery, quality)

	# 4c. Montanhas/penhascos distantes ao fundo da cidadela
	_build_combat_distant_mountains(scenery)
	_build_combat_water_pools(scenery)
	_build_combat_kaykit_props(scenery, quality)

	# 5. Raios de luz suaves vindos da Fenda Dourada (desligados no LOW)
	_build_rift_god_rays(scenery, quality)

	return scenery


static func _build_combat_skirt(scene_root: Node, scenery: Node3D) -> void:
	var ground: Node = scene_root.get_node_or_null("Ground")
	var mat: Material = null
	if ground != null:
		if ground is MeshInstance3D:
			mat = (ground as MeshInstance3D).material_override
		if mat == null:
			for c in ground.get_children():
				if c is MeshInstance3D and (c as MeshInstance3D).material_override != null:
					mat = (c as MeshInstance3D).material_override
					break
	if mat == null and ResourceLoader.exists(GROUND_MAT_PATH):
		mat = load(GROUND_MAT_PATH) as Material
	if mat == null:
		return

	var skirt := MeshInstance3D.new()
	skirt.name = "CombatHorizonSkirt"
	var pm := PlaneMesh.new()
	pm.size = Vector2(460.0, 460.0)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	skirt.mesh = pm
	if mat is ShaderMaterial:
		var sm := (mat as ShaderMaterial).duplicate() as ShaderMaterial
		sm.set_shader_parameter("edge_darkening", 0.0)
		sm.set_shader_parameter("stone_everywhere", 0.0)
		sm.set_shader_parameter("horizon_haze_color", VisualArtDirection.SKY_HORIZON_COMBAT)
		sm.set_shader_parameter("horizon_haze_start", 24.0)
		sm.set_shader_parameter("horizon_haze_end", 92.0)
		sm.set_shader_parameter("horizon_haze_strength", 1.0)
		mat = sm
	skirt.material_override = mat
	skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skirt.position = Vector3(0.0, -0.06, 0.0)
	scenery.add_child(skirt)


static func _build_combat_treeline_multimesh(scenery: Node3D, quality: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4205

	var positions: Array[Vector3] = []
	var scales: Array[float] = []
	var count := 48
	for i in range(count):
		var ang: float = (float(i) / float(count)) * TAU + rng.randf_range(-0.05, 0.05)
		var dist: float = rng.randf_range(29.0, 50.0)
		var x: float = cos(ang) * dist
		var z: float = sin(ang) * dist
		# Deixa o caminho norte livre em direção à cidadela
		if absf(x) < 5.5 and z < 0.0:
			continue
		positions.append(Vector3(x, -0.1, z))
		scales.append(rng.randf_range(0.95, 1.55))

	if positions.is_empty():
		return

	var bark_mat: Material = make_painterly_mat(VisualArtDirection.TREE_BARK, quality)
	var foliage_mat: Material = null
	if ResourceLoader.exists(FOLIAGE_MAT_PATH):
		foliage_mat = load(FOLIAGE_MAT_PATH) as Material
	if foliage_mat == null:
		foliage_mat = make_painterly_mat(VisualArtDirection.AUTUMN_AMBER, quality)

	# MultiMesh de troncos
	var trunk_mmi := MultiMeshInstance3D.new()
	trunk_mmi.name = "DistantTreeTrunks"
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	var tm := CylinderMesh.new()
	tm.top_radius = 0.16
	tm.bottom_radius = 0.34
	tm.height = 3.2
	tm.radial_segments = 8
	trunk_mm.mesh = tm
	trunk_mm.instance_count = positions.size()
	for i in range(positions.size()):
		var sc: float = scales[i]
		var xf := Transform3D(Basis().scaled(Vector3(sc, sc, sc)), positions[i] + Vector3(0.0, 1.6 * sc, 0.0))
		trunk_mm.set_instance_transform(i, xf)
	trunk_mmi.multimesh = trunk_mm
	trunk_mmi.material_override = bark_mat
	trunk_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(trunk_mmi)
	KayKitPainterlyApplier.optimize_multimesh(trunk_mmi, quality, true)

	# MultiMesh de copas (3 cachos por árvore = silhueta orgânica com 1 draw call)
	var crown_mmi := MultiMeshInstance3D.new()
	crown_mmi.name = "DistantTreeCanopies"
	var crown_mm := MultiMesh.new()
	crown_mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 1.25
	sm.height = 1.75
	sm.radial_segments = 10
	sm.rings = 6
	crown_mm.mesh = sm
	var clusters_per_tree := 3
	crown_mm.instance_count = positions.size() * clusters_per_tree
	var cluster_offsets := [
		Vector3(0.0, 3.6, 0.0),
		Vector3(0.85, 3.1, 0.35),
		Vector3(-0.78, 3.15, -0.45),
	]
	var cluster_scales := [1.05, 0.85, 0.82]
	var idx := 0
	for i in range(positions.size()):
		var sc: float = scales[i]
		var yaw: float = rng.randf_range(0.0, TAU)
		var rot_b := Basis(Vector3.UP, yaw)
		for c in range(clusters_per_tree):
			var c_sc: float = sc * cluster_scales[c]
			var off: Vector3 = rot_b * (cluster_offsets[c] * sc)
			var xf := Transform3D(Basis().scaled(Vector3(c_sc * 1.1, c_sc * 0.82, c_sc)), positions[i] + off)
			crown_mm.set_instance_transform(idx, xf)
			idx += 1
	crown_mmi.multimesh = crown_mm
	crown_mmi.material_override = foliage_mat
	crown_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(crown_mmi)
	KayKitPainterlyApplier.optimize_multimesh(crown_mmi, quality, true)


static func _build_combat_distant_citadel(scenery: Node3D) -> void:
	var cit := Node3D.new()
	cit.name = "DistantCitadelSilhouettes"
	scenery.add_child(cit)

	var mat: Material = make_backdrop_mat(VisualArtDirection.SKY_HORIZON_COMBAT, 0.62, true)
	var specs := [
		{"pos": Vector3(-28.0, -1.5, -78.0), "h": 10.5, "r": 1.75},
		{"pos": Vector3(-13.0, -1.5, -86.0), "h": 14.5, "r": 2.05},
		{"pos": Vector3(5.0, -1.5, -90.0), "h": 17.5, "r": 2.35},
		{"pos": Vector3(21.0, -1.5, -84.0), "h": 13.0, "r": 1.95},
		{"pos": Vector3(35.0, -1.5, -76.0), "h": 9.8, "r": 1.65},
	]
	for sp in specs:
		_build_elven_spire(cit, sp["pos"], float(sp["h"]), float(sp["r"]), mat)
	# v15 + v19: Pontes élficas arqueadas em 2 níveis + torres internas esguias + muralha base + faróis dourados na Cidadela!
	var inner_specs := [
		{"pos": Vector3(-5.2, -1.5, -88.0), "h": 13.8, "r": 1.45},
		{"pos": Vector3(13.2, -1.5, -87.0), "h": 12.6, "r": 1.40},
	]
	for isp in inner_specs:
		_build_elven_spire(cit, isp["pos"], float(isp["h"]), float(isp["r"]), mat)
	for bi in range(1, 3):
		var pa: Vector3 = (specs[bi]["pos"] as Vector3) + Vector3(0.0, 5.4, 0.0)
		var pb: Vector3 = (specs[bi + 1]["pos"] as Vector3) + Vector3(0.0, 5.4, 0.0)
		_build_distant_arch_bridge(cit, pa, pb, mat)
	# Arco aéreo superior conectando as torres centrais
	_build_distant_arch_bridge(cit, Vector3(-5.2, 8.8, -88.0), Vector3(5.0, 9.8, -90.0), mat)
	_build_distant_arch_bridge(cit, Vector3(5.0, 9.8, -90.0), Vector3(13.2, 8.2, -87.0), mat)
	# Muralha silhueta baixa ancorando a base da Cidadela na névoa dourada
	var wall_m := MeshInstance3D.new()
	var wbm := BoxMesh.new()
	wbm.size = Vector3(58.0, 4.2, 2.2)
	wall_m.mesh = wbm; wall_m.material_override = mat
	wall_m.position = Vector3(4.0, 0.6, -86.0)
	wall_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cit.add_child(wall_m)
	# Faróis arcanos dourado-turquesa no topo das 3 torres principais
	var m_beacon := StandardMaterial3D.new()
	m_beacon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_beacon.albedo_color = Color(1.0, 0.86, 0.48)
	m_beacon.emission_enabled = true
	m_beacon.emission = Color(1.0, 0.82, 0.40)
	m_beacon.emission_energy_multiplier = 1.45
	for bpos in [Vector3(-13.0, 14.2, -86.0), Vector3(5.0, 17.5, -90.0), Vector3(21.0, 12.6, -84.0)]:
		var orb := MeshInstance3D.new()
		var om := SphereMesh.new(); om.radius = 0.68; om.height = 1.36; om.radial_segments = 10; om.rings = 6
		orb.mesh = om; orb.material_override = m_beacon
		orb.position = bpos
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cit.add_child(orb)


static func _build_combat_edge_props_multimesh(scenery: Node3D, quality: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var stone_mat: Material = make_painterly_mat(Color(0.56, 0.58, 0.52), quality)
	var pillar_mat: Material = make_painterly_mat(VisualArtDirection.STONE_IVORY.darkened(0.10), quality, {"fluting_strength": 0.06})

	# Rochas nas bordas do mapa (fora da área central de combate)
	var rock_mmi := MultiMeshInstance3D.new()
	rock_mmi.name = "EdgeRocksMultiMesh"
	var rock_mm := MultiMesh.new()
	rock_mm.transform_format = MultiMesh.TRANSFORM_3D
	var rm := SphereMesh.new()
	rm.radius = 0.78
	rm.height = 0.82
	rm.radial_segments = 14
	rm.rings = 8
	rock_mm.mesh = rm
	var rock_count := 24
	rock_mm.instance_count = rock_count
	for i in range(rock_count):
		var a: float = (float(i) / float(rock_count)) * TAU + rng.randf_range(-0.1, 0.1)
		var d: float = rng.randf_range(16.5, 24.0)
		var x: float = cos(a) * d
		var z: float = sin(a) * d
		if absf(x) < 4.5:
			x += 5.0 if x >= 0.0 else -5.0
		var sx: float = rng.randf_range(0.7, 1.45)
		var sy: float = rng.randf_range(0.45, 0.95)
		var sz: float = rng.randf_range(0.7, 1.4)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz))
		rock_mm.set_instance_transform(i, Transform3D(b, Vector3(x, sy * 0.25, z)))
	rock_mmi.multimesh = rock_mm
	rock_mmi.material_override = stone_mat
	rock_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(rock_mmi)
	KayKitPainterlyApplier.optimize_multimesh(rock_mmi, quality, false)

	# Pilares élficos quebrados nas extremidades
	var pil_mmi := MultiMeshInstance3D.new()
	pil_mmi.name = "EdgeRuinsMultiMesh"
	var pil_mm := MultiMesh.new()
	pil_mm.transform_format = MultiMesh.TRANSFORM_3D
	var pm := CylinderMesh.new()
	pm.top_radius = 0.28
	pm.bottom_radius = 0.36
	pm.height = 2.4
	pm.radial_segments = 12
	pil_mm.mesh = pm
	var pil_count := 8
	pil_mm.instance_count = pil_count
	for i in range(pil_count):
		var a: float = (float(i) / float(pil_count)) * TAU + 0.35
		var d: float = rng.randf_range(19.0, 23.5)
		var x: float = cos(a) * d
		var z: float = sin(a) * d
		if absf(x) < 5.0:
			x += 6.0 if x >= 0.0 else -6.0
		var h_sc: float = rng.randf_range(0.65, 1.35)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		b = b.rotated(Vector3.FORWARD, rng.randf_range(-0.08, 0.08))
		b = b.scaled(Vector3(1.0, h_sc, 1.0))
		pil_mm.set_instance_transform(i, Transform3D(b, Vector3(x, 1.15 * h_sc, z)))
	pil_mmi.multimesh = pil_mm
	pil_mmi.material_override = pillar_mat
	pil_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(pil_mmi)
	KayKitPainterlyApplier.optimize_multimesh(pil_mmi, quality, false)


static func _build_rift_god_rays(_scenery: Node3D, _quality: int) -> void:
	# v12: Removidas colunas/feixes verticais rosados de QuadMesh; a Fenda Dourada brilha limpa pelo shader do céu + partículas de brasas.
	return


static func _build_lobby_banners(stage: Node3D, col_positions: Array[Vector3]) -> void:
	if not ResourceLoader.exists(BANNER_MAT_PATH):
		return
	var mat := load(BANNER_MAT_PATH) as Material
	if mat == null:
		return
	var root := Node3D.new()
	root.name = "LobbyBanners"
	stage.add_child(root)
	for idx in [1, 3]:
		if idx >= col_positions.size():
			continue
		var cpos: Vector3 = col_positions[idx]
		var inward: Vector3 = (-cpos).normalized()
		var banner := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.68, 1.85)
		pm.subdivide_width = 2
		pm.subdivide_depth = 8
		pm.orientation = PlaneMesh.FACE_Z
		banner.mesh = pm
		banner.material_override = mat
		banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		banner.position = Vector3(cpos.x + inward.x * 0.44, 2.55, cpos.z + inward.z * 0.44)
		banner.rotation.y = atan2(inward.x, inward.z)
		root.add_child(banner)
		# v16: Haste transversal dourada com ponteiras no topo de cada estandarte real
		var rod_mat := make_painterly_mat(VisualArtDirection.GOLD_TRIM, 2, {"metallic_sheen": 0.85, "specular_strength": 0.45})
		var rod := MeshInstance3D.new()
		var rdm := CylinderMesh.new(); rdm.top_radius = 0.032; rdm.bottom_radius = 0.032; rdm.height = 0.88; rdm.radial_segments = 10
		rod.mesh = rdm
		rod.position = banner.position + Vector3(0.0, 0.94, 0.0)
		rod.rotation = Vector3(0.0, banner.rotation.y, PI * 0.5)
		rod.material_override = rod_mat
		rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rod)


static func _build_distant_arch_bridge(parent: Node3D, p1: Vector3, p2: Vector3, mat: Material) -> void:
	var yaw: float = -atan2(p2.z - p1.z, p2.x - p1.x)
	var steps := 5
	for s in range(steps):
		var t0: float = float(s) / float(steps)
		var t1: float = float(s + 1) / float(steps)
		var r0: float = sin(t0 * PI) * 2.1
		var r1: float = sin(t1 * PI) * 2.1
		var a := p1.lerp(p2, t0) + Vector3(0.0, r0, 0.0)
		var b := p1.lerp(p2, t1) + Vector3(0.0, r1, 0.0)
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(a.distance_to(b) + 0.35, 0.72, 0.85)
		seg.mesh = bm
		seg.material_override = mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.position = (a + b) * 0.5
		seg.rotation.y = yaw
		var dy: float = b.y - a.y
		var dxz: float = Vector2(b.x - a.x, b.z - a.z).length()
		seg.rotation.z = atan2(dy, maxf(dxz, 0.001))
		parent.add_child(seg)


static func _build_combat_grass_tufts_multimesh(scenery: Node3D, quality: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6612

	# Tufo orgânico com 5 lâminas finas pontiagudas em leque (zero aspecto de quadrado!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blade_specs := [
		{"ang": 0.0,   "lean": 0.16, "h": 0.34, "w": 0.042},
		{"ang": 72.0,  "lean": 0.19, "h": 0.28, "w": 0.038},
		{"ang": 144.0, "lean": 0.14, "h": 0.38, "w": 0.040},
		{"ang": 216.0, "lean": 0.20, "h": 0.26, "w": 0.036},
		{"ang": 288.0, "lean": 0.15, "h": 0.32, "w": 0.040},
	]
	for b in blade_specs:
		var a: float = deg_to_rad(float(b["ang"]))
		var dir := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-sin(a), 0.0, cos(a)) * float(b["w"])
		var lean: float = float(b["lean"])
		var h: float = float(b["h"])
		var base_c := dir * 0.03
		var v0 := base_c - side
		var v1 := base_c + side
		var v_mid_l := base_c + dir * (lean * 0.45) - side * 0.55 + Vector3(0.0, h * 0.55, 0.0)
		var v_mid_r := base_c + dir * (lean * 0.45) + side * 0.55 + Vector3(0.0, h * 0.55, 0.0)
		var v_tip := base_c + dir * lean + Vector3(0.0, h, 0.0)
		var n := Vector3(0.0, 1.0, 0.0)
		# Front + Back faces
		for flip in [false, true]:
			var fn := n if not flip else -n
			if not flip:
				st.set_normal(fn); st.add_vertex(v0)
				st.set_normal(fn); st.add_vertex(v1)
				st.set_normal(fn); st.add_vertex(v_mid_r)
				st.set_normal(fn); st.add_vertex(v0)
				st.set_normal(fn); st.add_vertex(v_mid_r)
				st.set_normal(fn); st.add_vertex(v_mid_l)
				st.set_normal(fn); st.add_vertex(v_mid_l)
				st.set_normal(fn); st.add_vertex(v_mid_r)
				st.set_normal(fn); st.add_vertex(v_tip)
			else:
				st.set_normal(fn); st.add_vertex(v0)
				st.set_normal(fn); st.add_vertex(v_mid_r)
				st.set_normal(fn); st.add_vertex(v1)
				st.set_normal(fn); st.add_vertex(v0)
				st.set_normal(fn); st.add_vertex(v_mid_l)
				st.set_normal(fn); st.add_vertex(v_mid_r)
				st.set_normal(fn); st.add_vertex(v_mid_l)
				st.set_normal(fn); st.add_vertex(v_tip)
				st.set_normal(fn); st.add_vertex(v_mid_r)
	var tuft_mesh: ArrayMesh = st.commit()

	var grass_mat: Material = make_painterly_mat(Color(0.42, 0.54, 0.24), quality, {
		"enable_wind": true,
		"wind_strength": 0.06,
		"wind_speed": 2.2,
		"height_ao_strength": 0.18,
		"rim_strength": 0.65,
	})
	if grass_mat is ShaderMaterial:
		(grass_mat as ShaderMaterial).next_pass = null

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CombatGrassTuftsMultiMesh"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tuft_mesh
	var total := 380
	var xforms: Array[Transform3D] = []
	for i in range(total * 2):
		if xforms.size() >= total:
			break
		var x: float = rng.randf_range(-22.0, 22.0)
		var z: float = rng.randf_range(-22.0, 22.0)
		if Vector2(x, z).length() < 5.5:
			continue
		if absf(x + sin(z * 0.10) * 1.9) < 2.5:
			continue
		var sc: float = rng.randf_range(0.85, 1.55)
		var bs := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.35), sc))
		xforms.append(Transform3D(bs, Vector3(x, -0.02, z)))
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	mmi.material_override = grass_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 34.0
	mmi.visibility_range_end_margin = 6.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mmi.visible = quality >= KayKitPainterlyApplier.QualityPreset.MEDIUM
	scenery.add_child(mmi)


static func _build_combat_distant_mountains(scenery: Node3D) -> void:
	var mt := Node3D.new()
	mt.name = "DistantMountains"
	scenery.add_child(mt)
	var mat_far: Material = make_backdrop_mat(VisualArtDirection.SKY_HORIZON_COMBAT, 0.80, false)
	var mat_mid: Material = make_backdrop_mat(VisualArtDirection.SKY_HORIZON_COMBAT, 0.62, false)
	var mat_near_hill: Material = make_backdrop_mat(Color(0.32, 0.28, 0.36), 0.44, false)
	# Cordilheira orgânica com sobreposição de cumes largos e achatados (sem aspecto de pirâmide)
	var ridges := [
		{"pos": Vector3(-86.0, -6.0, -112.0), "sx": 46.0, "sy": 18.0, "sz": 22.0, "far": true},
		{"pos": Vector3(-48.0, -6.0, -124.0), "sx": 54.0, "sy": 24.0, "sz": 24.0, "far": true},
		{"pos": Vector3(-6.0,  -6.0, -130.0), "sx": 60.0, "sy": 21.0, "sz": 24.0, "far": true},
		{"pos": Vector3(42.0,  -6.0, -122.0), "sx": 56.0, "sy": 26.0, "sz": 24.0, "far": true},
		{"pos": Vector3(88.0,  -6.0, -110.0), "sx": 48.0, "sy": 19.0, "sz": 22.0, "far": true},
		{"pos": Vector3(-62.0, -6.0, -96.0),  "sx": 36.0, "sy": 13.0, "sz": 18.0, "far": false},
		{"pos": Vector3(60.0,  -6.0, -98.0),  "sx": 38.0, "sy": 14.0, "sz": 18.0, "far": false},
		# Camada intermediária de colinas florestais para eliminar o horizonte plano/vazio
		{"pos": Vector3(-42.0, -5.0, -64.0),  "sx": 28.0, "sy": 8.5,  "sz": 14.0, "near": true},
		{"pos": Vector3(-16.0, -5.2, -68.0),  "sx": 24.0, "sy": 7.2,  "sz": 14.0, "near": true},
		{"pos": Vector3(18.0,  -5.2, -66.0),  "sx": 26.0, "sy": 7.8,  "sz": 14.0, "near": true},
		{"pos": Vector3(44.0,  -5.0, -62.0),  "sx": 30.0, "sy": 9.2,  "sz": 14.0, "near": true},
	]
	for rd in ridges:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 1.65
		sm.radial_segments = 12
		sm.rings = 6
		m.mesh = sm
		m.material_override = mat_near_hill if bool(rd.get("near", false)) else (mat_far if bool(rd.get("far", false)) else mat_mid)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = rd["pos"] as Vector3
		m.scale = Vector3(float(rd["sx"]), float(rd["sy"]), float(rd["sz"]))
		mt.add_child(m)

	# v12: Faixa de silhuetas florestais distantes integradas à névoa para profundidade em 4 planos
	var mat_sil: Material = make_backdrop_mat(VisualArtDirection.SKY_HORIZON_COMBAT, 0.72, false)
	var sil_rng := RandomNumberGenerator.new()
	sil_rng.seed = 12042
	for i in range(28):
		var sx_pos := lerpf(-68.0, 68.0, float(i) / 27.0) + sil_rng.randf_range(-1.6, 1.6)
		if absf(sx_pos) < 5.5:
			continue
		var sz_pos := sil_rng.randf_range(-56.0, -44.0)
		var dome := MeshInstance3D.new()
		var dsm := SphereMesh.new()
		dsm.radius = 1.0
		dsm.height = 1.5
		dsm.radial_segments = 8
		dsm.rings = 4
		dome.mesh = dsm
		dome.material_override = mat_sil
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rx := sil_rng.randf_range(3.2, 6.2)
		var ry := sil_rng.randf_range(2.6, 5.4)
		dome.position = Vector3(sx_pos, ry * 0.35 - 0.6, sz_pos)
		dome.scale = Vector3(rx, ry, rx * 0.7)
		mt.add_child(dome)

static func _build_combat_water_pools(scenery: Node3D) -> void:
	if not ResourceLoader.exists("res://shaders/stylized_water_pool.gdshader"):
		return
	var root := Node3D.new()
	root.name = "CombatWaterPools"
	scenery.add_child(root)
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://shaders/stylized_water_pool.gdshader") as Shader

	# v9: Posicionadas em ângulos visíveis pela câmera de Combate (sutis mas legíveis, sem dominar a cena)
	var pools := [
		{"pos": Vector3(-5.8, 0.03, -5.2), "sx": 5.6, "sz": 3.6, "rot": 0.32},
		{"pos": Vector3(6.4,  0.03, -6.4), "sx": 5.0, "sz": 3.2, "rot": -0.38},
	]
	for p in pools:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(float(p["sx"]), float(p["sz"]))
		m.mesh = pm
		m.material_override = wmat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = p["pos"] as Vector3
		m.rotation.y = float(p["rot"])
		root.add_child(m)
		# v16: Vitórias-régias, flores de lótus e juncos/taboas orgânicas nas margens de cada poça
		var pad_mat := make_painterly_mat(Color(0.24, 0.50, 0.24), 1)
		var lotus_mat := make_painterly_mat(Color(0.98, 0.78, 0.86), 1)
		var reed_mat := make_painterly_mat(Color(0.30, 0.46, 0.20), 1)
		var tip_mat := make_painterly_mat(Color(0.42, 0.24, 0.14), 1)
		var cpos: Vector3 = p["pos"] as Vector3
		var pad_offsets := [Vector3(-0.9, 0.04, -0.35), Vector3(0.7, 0.04, 0.25), Vector3(0.1, 0.04, -0.55), Vector3(-0.35, 0.04, 0.45)]
		for pi in range(pad_offsets.size()):
			var pad := MeshInstance3D.new()
			var pdm := CylinderMesh.new(); pdm.top_radius = 0.20 + float(pi % 2) * 0.06; pdm.bottom_radius = pdm.top_radius; pdm.height = 0.025; pdm.radial_segments = 10
			pad.mesh = pdm; pad.position = cpos + pad_offsets[pi]; pad.material_override = pad_mat
			pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(pad)
			if pi % 2 == 0:
				var fl := MeshInstance3D.new()
				var flm := SphereMesh.new(); flm.radius = 0.075; flm.height = 0.10; flm.radial_segments = 8
				fl.mesh = flm; fl.position = cpos + pad_offsets[pi] + Vector3(0.0, 0.05, 0.0); fl.material_override = lotus_mat
				fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(fl)
		var reed_offsets := [Vector3(-2.1, 0.0, -0.8), Vector3(-1.8, 0.0, -1.1), Vector3(1.9, 0.0, -0.6), Vector3(2.2, 0.0, -0.3)]
		for ri in range(reed_offsets.size()):
			var stalk := MeshInstance3D.new()
			var stm := CylinderMesh.new(); stm.top_radius = 0.018; stm.bottom_radius = 0.028; stm.height = 0.78 + float(ri % 2) * 0.22; stm.radial_segments = 6
			stalk.mesh = stm; stalk.position = cpos + reed_offsets[ri] + Vector3(0.0, stm.height * 0.45, 0.0)
			stalk.rotation = Vector3(0.12 * float(ri - 1), 0.0, -0.10 * float(ri % 2))
			stalk.material_override = reed_mat
			stalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(stalk)
			if ri % 2 == 0:
				var ctip := MeshInstance3D.new()
				var ctm := CylinderMesh.new(); ctm.top_radius = 0.036; ctm.bottom_radius = 0.038; ctm.height = 0.18; ctm.radial_segments = 6
				ctip.mesh = ctm; ctip.position = stalk.position + Vector3(0.0, stm.height * 0.34, 0.0); ctip.rotation = stalk.rotation
				ctip.material_override = tip_mat; ctip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(ctip)


static func _load_kaykit_prop(path: String, tint: Color, quality: int, autumn_col: Color = Color(-1, -1, -1), bark_override_on: bool = false, sat_boost: float = -1.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var ps := ResourceLoader.load(path) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return null
	var base := load("res://materials/mat_kaykit_painterly_base.tres") as ShaderMaterial if ResourceLoader.exists("res://materials/mat_kaykit_painterly_base.tres") else null
	for mi_n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if base == null or mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var orig := mi.get_active_material(s)
			var sm := base.duplicate() as ShaderMaterial
			if orig is BaseMaterial3D and (orig as BaseMaterial3D).albedo_texture != null:
				sm.set_shader_parameter("albedo_texture", (orig as BaseMaterial3D).albedo_texture)
				sm.set_shader_parameter("use_albedo_texture", true)
				sm.set_shader_parameter("albedo_color", (orig as BaseMaterial3D).albedo_color * tint)
			else:
				sm.set_shader_parameter("use_albedo_texture", false)
				var oc := (orig as BaseMaterial3D).albedo_color if orig is BaseMaterial3D else Color.WHITE
				sm.set_shader_parameter("albedo_color", oc * tint)
			sm.set_shader_parameter("rim_strength", 0.52)
			sm.set_shader_parameter("rim_power", 2.8)
			if autumn_col.r >= 0.0:
				sm.set_shader_parameter("autumn_shift", true)
				sm.set_shader_parameter("autumn_foliage_color", autumn_col)
			if bark_override_on:
				sm.set_shader_parameter("bark_override", true)
				sm.set_shader_parameter("bark_override_color", Color(0.24, 0.17, 0.12))
			if quality >= 1 and not bark_override_on:
				if "Tree_" in path:
					sm.set_shader_parameter("wind_sway_strength", 0.042)
					sm.set_shader_parameter("wind_sway_speed", 1.25)
				elif "Bush_" in path or "Grass_" in path:
					sm.set_shader_parameter("wind_sway_strength", 0.068)
					sm.set_shader_parameter("wind_sway_speed", 1.65)
			if sat_boost >= 0.0:
				sm.set_shader_parameter("saturation_boost", sat_boost)
			sm.next_pass = null
			mi.set_surface_override_material(s, sm)
	return inst


static func _add_ground_blended_prop(parent: Node3D, path: String, pos: Vector3, scale_v: Vector3, rot_y: float, tint: Color, quality: int, shadow_radius: float = 0.0, autumn_col: Color = Color(-1, -1, -1), bark_override_on: bool = false, sat_boost: float = -1.0) -> Node3D:
	var pr := _load_kaykit_prop(path, tint, quality, autumn_col, bark_override_on, sat_boost)
	if pr == null:
		return null
	pr.position = pos
	pr.rotation.y = rot_y
	pr.scale = scale_v
	parent.add_child(pr)
	if shadow_radius > 0.05 and quality >= 1:
		var anchor := Node3D.new()
		anchor.position = Vector3(pos.x, 0.0, pos.z)
		parent.add_child(anchor)
		attach_contact_shadow(anchor, shadow_radius)
	return pr


static func _build_lobby_kaykit_accents(stage: Node3D, quality: int) -> void:
	if not ResourceLoader.exists("res://assets/kaykit/forest/Tree_1_A_Color1.gltf"):
		return
	var root := Node3D.new()
	root.name = "LobbyKayKitProps"
	stage.add_child(root)

	# 1. Árvores reais KayKit com paleta orgânica equilibrada (oliva-dourado, ocre, âmbar, vinho suave)
	var lobby_trees := [
		{"p": "res://assets/kaykit/forest/Tree_1_A_Color1.gltf", "pos": Vector3(-7.6, -1.0, -5.8), "s": 1.38, "rot": 0.4,  "t": Color(0.80, 0.56, 0.22)},
		{"p": "res://assets/kaykit/forest/Tree_1_C_Color1.gltf", "pos": Vector3(7.6,  -1.0, -5.6), "s": 1.34, "rot": 2.1,  "t": Color(0.68, 0.34, 0.20)},
		{"p": "res://assets/kaykit/forest/Tree_1_B_Color1.gltf", "pos": Vector3(-4.4, -1.3, -9.0), "s": 1.56, "rot": 1.3,  "t": Color(0.50, 0.56, 0.26)},
		{"p": "res://assets/kaykit/forest/Tree_1_B_Color1.gltf", "pos": Vector3(4.6,  -1.3, -8.8), "s": 1.52, "rot": 4.2,  "t": Color(0.84, 0.52, 0.20)},
		{"p": "res://assets/kaykit/forest/Tree_1_A_Color1.gltf", "pos": Vector3(-9.4, -1.2, -3.2), "s": 1.18, "rot": 3.0,  "t": Color(0.46, 0.52, 0.24)},
	]
	for td in lobby_trees:
		var sc := float(td["s"])
		_add_ground_blended_prop(root, String(td["p"]), td["pos"] as Vector3, Vector3(sc, sc, sc), float(td["rot"]), Color(1.0, 0.96, 0.92), quality, 0.0, td["t"] as Color)

	# 2. Detalhes sutis de cidadela élfica (velas em dupla, tochas no fundo, baú ornamentado e arbustos nas bordas)
	for side in [-1.0, 1.0]:
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3(side * 1.88, 0.0, 1.02), Vector3(0.36, 0.36, 0.36), side * 0.4, Color(1.06, 0.98, 0.86), quality, 0.28)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3(side * 2.18, 0.0, 0.78), Vector3(0.24, 0.28, 0.24), side * 1.2, Color(1.06, 0.98, 0.86), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/torch_lit.glb",  Vector3(side * 3.15, 0.0, -3.65), Vector3(0.68, 0.68, 0.68), side * 0.2, Color(1.04, 0.96, 0.88), quality, 0.45)

	if quality >= 1:
		# Baú de expedição e arbustos sutis nas laterais externas do terraço
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/chest.glb", Vector3(-3.65, 0.0, -1.55), Vector3(0.56, 0.56, 0.56), 0.72, Color(0.86, 0.80, 0.72), quality, 0.65, Color(-1, -1, -1), false, 0.48)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/barrel_small.glb", Vector3(3.75, 0.0, -1.75), Vector3(0.54, 0.54, 0.54), -0.5, Color(0.84, 0.78, 0.70), quality, 0.52, Color(-1, -1, -1), false, 0.45)
		# v16: Props extras da guilda no terraço do Lobby (sacos de viagem, engradados e pilares ornamentados com velas)
		_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/sack.gltf", Vector3(-4.25, 0.0, -1.05), Vector3(1.85, 1.85, 1.85), 0.45, Color(0.92, 0.86, 0.76), quality, 0.38)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/crates_stacked.glb", Vector3(4.35, 0.0, -0.95), Vector3(0.46, 0.46, 0.46), -0.65, Color(0.86, 0.80, 0.72), quality, 0.48, Color(-1, -1, -1), false, 0.45)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3(-3.45, 0.0, -0.82), Vector3(0.28, 0.30, 0.28), 0.9, Color(1.06, 0.98, 0.86), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3(3.48, 0.0, -0.86), Vector3(0.26, 0.28, 0.26), -0.7, Color(1.06, 0.98, 0.86), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_2_A_Color1.gltf", Vector3(-4.2, -0.08, -2.5), Vector3(0.85, 0.75, 0.85), 0.8, Color(0.92, 0.96, 0.88), quality, 0.5, Color(0.46, 0.54, 0.24))
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", Vector3(4.3,  -0.08, -2.4), Vector3(0.82, 0.72, 0.82), 2.1, Color(0.92, 0.96, 0.88), quality, 0.5, Color(0.76, 0.54, 0.22))
		_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/weaponrack.gltf", Vector3(-3.3, 0.0, -2.65), Vector3(1.85, 1.85, 1.85), 0.55, Color(0.96, 0.92, 0.86), quality, 0.45)
		_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/sack.gltf", Vector3(3.35, 0.0, -1.95), Vector3(1.65, 1.65, 1.65), -0.8, Color(0.95, 0.89, 0.80), quality, 0.35)
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Grass_1_A_Color1.gltf", Vector3(-3.9, -0.02, -1.9), Vector3(0.75, 0.75, 0.75), 0.4, Color(0.86, 0.94, 0.80), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Grass_2_B_Color1.gltf", Vector3(4.0,  -0.02, -1.8), Vector3(0.75, 0.75, 0.75), 1.9, Color(0.86, 0.94, 0.80), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/keg.glb", Vector3(3.95, 0.0, -2.55), Vector3(0.46, 0.46, 0.46), 0.65, Color(0.84, 0.78, 0.70), quality, 0.42, Color(-1, -1, -1), false, 0.45)
		# v16: Par de braseiros reais de mármore e ouro flanqueando o herói no Lobby com chama quente e fagulhas suaves
		_build_lobby_royal_braziers(root, quality)
		# v17: Integração orgânica de props KayKit extras no Lobby (baú tesouro, velas acesas, estandartes reais, caixotes e arbustos outonais)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/chest.glb",               Vector3( 3.70, -0.02, -2.65), Vector3(0.68, 0.68, 0.68), -0.62, Color(0.94, 0.86, 0.72), quality, 0.34)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/barrel_small_stack.glb", Vector3(-3.80, -0.02, -2.75), Vector3(0.56, 0.56, 0.56),  0.48, Color(0.88, 0.82, 0.74), quality, 0.34)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/sword_shield_broken.glb",Vector3( 3.15, -0.02, -2.35), Vector3(0.66, 0.66, 0.66),  0.38, Color(0.86, 0.86, 0.88), quality, 0.24)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb",          Vector3(-3.45, -0.02, -2.25), Vector3(0.34, 0.34, 0.34),  0.30, Color(0.98, 0.92, 0.80), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb",          Vector3( 3.45, -0.02, -2.18), Vector3(0.32, 0.32, 0.32), -0.50, Color(0.98, 0.92, 0.80), quality, 0.0)
		# v19: Removidos os estandartes escuros pesados atrás da balaustrada; substituídos por flâmulas translúcidas azul-real/ouro esguias
		_build_lobby_airy_pennants_v19(root, quality)
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_4_C_Color1.gltf", Vector3(-4.85, -0.08, -1.65), Vector3(0.75, 0.56, 0.75), 0.90, Color(0.86, 0.92, 0.78), quality, 0.25, Color(0.78, 0.48, 0.18))
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_3_C_Color1.gltf", Vector3( 4.85, -0.08, -1.75), Vector3(0.76, 0.58, 0.76), -0.80, Color(0.88, 0.92, 0.80), quality, 0.25, Color(0.30, 0.54, 0.24))
		# v16: Guirlandas de hera escorrendo pela balaustrada curva de mármore do Lobby
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", Vector3(-4.85, 0.62, -1.65), Vector3(0.82, 0.46, 0.72), 0.5, Color(0.86, 0.94, 0.80), quality, 0.0, Color(0.28, 0.52, 0.22))
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", Vector3( 4.85, 0.62, -1.65), Vector3(0.82, 0.46, 0.72), -0.5, Color(0.86, 0.94, 0.80), quality, 0.0, Color(0.28, 0.52, 0.22))
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_1_A_Color1.gltf", Vector3(-2.35, 0.64, -4.55), Vector3(0.74, 0.42, 0.68), 1.2, Color(0.88, 0.94, 0.82), quality, 0.0, Color(0.36, 0.56, 0.24))
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_1_A_Color1.gltf", Vector3( 2.35, 0.64, -4.55), Vector3(0.74, 0.42, 0.68), -1.2, Color(0.88, 0.94, 0.82), quality, 0.0, Color(0.36, 0.56, 0.24))
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Rock_1_C_Color1.gltf", Vector3(-5.1, -0.15, -3.5), Vector3(0.95, 0.78, 0.95), 0.7, Color(0.80, 0.84, 0.76), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Rock_2_B_Color1.gltf", Vector3(5.2,  -0.15, -3.4), Vector3(0.92, 0.76, 0.92), -1.1, Color(0.80, 0.84, 0.76), quality, 0.0)
		_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/box_large.glb", Vector3(-4.25, -0.02, -3.35), Vector3(0.46, 0.44, 0.46), 0.35, Color(0.86, 0.80, 0.72), quality, 0.28)
		_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_1_F_Color1.gltf", Vector3(4.35, -0.06, -3.40), Vector3(0.66, 0.52, 0.66), -0.65, Color(0.90, 0.92, 0.80), quality, 0.18, Color(0.80, 0.50, 0.18))
		_build_lobby_grand_vista_v18(root, quality)
		_build_soft_light_shafts_v19(root, quality, true)

		# v12: Poeira dourada / vaga-lumes sutis flutuando no terraço do Lobby
		var motes := CPUParticles3D.new()
		motes.name = "LobbyFireflies"
		motes.amount = 14 if quality >= 2 else 8
		motes.lifetime = 5.0
		motes.preprocess = 2.5
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(4.2, 1.8, 3.6)
		motes.direction = Vector3(0.0, 1.0, 0.0)
		motes.spread = 35.0
		motes.gravity = Vector3(0.04, 0.06, 0.0)
		motes.initial_velocity_min = 0.08
		motes.initial_velocity_max = 0.22
		motes.scale_amount_min = 0.55
		motes.scale_amount_max = 1.15
		var mm_q := QuadMesh.new()
		mm_q.size = Vector2(0.14, 0.14)
		var mm_mat := StandardMaterial3D.new()
		mm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm_mat.albedo_color = Color(1.0, 0.90, 0.58, 0.80)
		mm_mat.albedo_texture = DuskRiftVFX._get_ember_texture()
		mm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mm_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mm_q.material = mm_mat
		motes.mesh = mm_q
		motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		motes.position = Vector3(0.0, 1.6, -0.5)
		root.add_child(motes)


static func _build_combat_kaykit_props(scenery: Node3D, quality: int) -> void:
	if not ResourceLoader.exists("res://assets/kaykit/forest/Tree_1_A_Color1.gltf"):
		return
	for old_name in ["DistantTreeTrunks", "DistantTreeCanopies", "EdgeRocksMultiMesh", "EdgeRuinsMultiMesh"]:
		var old_n := scenery.get_node_or_null(old_name)
		if old_n is Node3D:
			(old_n as Node3D).visible = false

	var root := Node3D.new()
	root.name = "CombatKayKitScenery"
	scenery.add_child(root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9909

	# 1. Bosques naturais de árvores KayKit Forest (paleta mista: verde-oliva, ocre, âmbar suave, ouro, vinho)
	# v18: Mix orgânico de copas arredondadas aveludadas (Tree_1_A/B/C) e coníferas outonais em camadas (Tree_4_A/B/C) — zero copas chatas ou cúbicas!
	var tree_paths := [
		"res://assets/kaykit/forest/Tree_1_A_Color1.gltf",
		"res://assets/kaykit/forest/Tree_1_B_Color1.gltf",
		"res://assets/kaykit/forest/Tree_1_C_Color1.gltf",
		"res://assets/kaykit/forest/Tree_4_A_Color1.gltf",
		"res://assets/kaykit/forest/Tree_4_B_Color1.gltf",
		"res://assets/kaykit/forest/Tree_4_C_Color1.gltf",
		"res://assets/kaykit/forest/Tree_1_A_Color1.gltf",
		"res://assets/kaykit/forest/Tree_4_B_Color1.gltf",
		"res://assets/kaykit/forest/Tree_Bare_2_A_Color1.gltf",
	]
	var bush_paths := [
		"res://assets/kaykit/forest/Bush_1_A_Color1.gltf",
		"res://assets/kaykit/forest/Bush_2_B_Color1.gltf",
		"res://assets/kaykit/forest/Bush_3_A_Color1.gltf",
		"res://assets/kaykit/forest/Bush_2_A_Color1.gltf",
		"res://assets/kaykit/forest/Bush_1_B_Color1.gltf",
	]
	var grass_paths := [
		"res://assets/kaykit/forest/Grass_1_A_Color1.gltf",
		"res://assets/kaykit/forest/Grass_2_B_Color1.gltf",
	]
	# Paleta natural sem saturação exagerada (mistura verde-oliva + outono variado)
	var canopy_palette := [
		Color(0.42, 0.50, 0.24), # verde-oliva florestal
		Color(0.76, 0.56, 0.22), # ocre dourado
		Color(0.78, 0.42, 0.18), # âmbar suave
		Color(0.52, 0.56, 0.26), # verde-musgo outonal
		Color(0.66, 0.26, 0.18), # vinho/carmesim contido
		Color(0.84, 0.64, 0.26), # ouro quente
	]

	var grove_count := 8 if quality == 0 else (12 if quality == 1 else 16)
	for g in range(grove_count):
		var base_ang := float(g) * TAU / float(grove_count) + rng.randf_range(-0.14, 0.14)
		var base_rad := rng.randf_range(16.8, 23.5)
		var members := 2 if quality == 0 else (2 + (g % 2))
		for m in range(members):
			var ang := base_ang + rng.randf_range(-0.13, 0.13)
			var rad := base_rad + rng.randf_range(-2.2, 2.4)
			var tx := cos(ang) * rad
			var tz := sin(ang) * rad
			if absf(tx) < 5.8 and tz < 2.0:
				continue
			var tn: Color = canopy_palette[(g + m * 2) % canopy_palette.size()]
			var tn2: Color = canopy_palette[(g + m * 2 + 2) % canopy_palette.size()]
			var sc := rng.randf_range(1.02, 1.58) * (1.0 if m == 0 else 0.78)
			_add_clustered_autumn_tree_v19(root, Vector3(tx, -0.14, tz), sc, rng, tn, tn2, quality, (g + m) % 4)
			# Arbusto/tufo na base do bosque para ancorar no terreno
			if m == 0 and quality >= 1:
				var bp: String = bush_paths[g % bush_paths.size()]
				var bsc := rng.randf_range(0.85, 1.35)
				_add_ground_blended_prop(root, bp, Vector3(tx + rng.randf_range(-1.4, 1.4), -0.10, tz + rng.randf_range(-1.4, 1.4)), Vector3(bsc, bsc * 0.85, bsc), rng.randf_range(0.0, TAU), Color(0.92, 0.96, 0.88), quality, bsc * 0.6, canopy_palette[(g + 3) % canopy_palette.size()])

	# 2. Pedras reais KayKit Forest parcialmente afundadas no solo + tufos de grama/arbusto na base
	if quality >= 1:
		var rock_paths := [
			"res://assets/kaykit/forest/Rock_1_A_Color1.gltf",
			"res://assets/kaykit/forest/Rock_1_B_Color1.gltf",
			"res://assets/kaykit/forest/Rock_1_C_Color1.gltf",
			"res://assets/kaykit/forest/Rock_3_B_Color1.gltf",
		]
		for i in range(10):
			var ang := rng.randf_range(0.0, TAU)
			var rad := rng.randf_range(10.5, 20.5)
			var rx := cos(ang) * rad
			var rz := sin(ang) * rad
			if absf(rx) < 6.8:
				continue
			var sc := rng.randf_range(1.3, 2.4)
			var rk := _add_ground_blended_prop(root, rock_paths[i % rock_paths.size()], Vector3(rx, -0.22, rz), Vector3(sc, sc * 0.82, sc), rng.randf_range(0.0, TAU), Color(0.88, 0.90, 0.88), quality, sc * 0.55)
			if rk != null and i % 2 == 0:
				var gp: String = grass_paths[i % grass_paths.size()]
				_add_ground_blended_prop(root, gp, Vector3(rx + 0.65, -0.04, rz + 0.55), Vector3(1.1, 1.1, 1.1), rng.randf_range(0.0, TAU), Color(0.86, 0.94, 0.78), quality, 0.0)

		# Pedras e arbustos abraçando as bordas das 2 poças d'água
		var pool_accents := [
			{"p": "res://assets/kaykit/forest/Rock_1_A_Color1.gltf", "pos": Vector3(-7.6, -0.22, -4.6), "s": 1.35, "rot": 0.6},
			{"p": "res://assets/kaykit/forest/Bush_1_A_Color1.gltf", "pos": Vector3(-7.1, -0.10, -6.2), "s": 0.95, "rot": 1.2},
			{"p": "res://assets/kaykit/forest/Rock_1_B_Color1.gltf", "pos": Vector3(8.1,  -0.22, -5.8), "s": 1.25, "rot": -0.8},
			{"p": "res://assets/kaykit/forest/Bush_2_B_Color1.gltf", "pos": Vector3(7.6,  -0.10, -7.4), "s": 0.90, "rot": 2.4},
		]
		for pa in pool_accents:
			var sc := float(pa["s"])
			var is_b := "Bush" in String(pa["p"])
			_add_ground_blended_prop(root, String(pa["p"]), pa["pos"] as Vector3, Vector3(sc, sc * 0.85, sc), float(pa["rot"]), Color(0.86, 0.92, 0.82), quality, sc * 0.45, Color(0.44, 0.52, 0.24) if is_b else Color(-1, -1, -1))

	# 3. v15: Acampamento consolidado (tenda de lona natural + fogueira), borda esquerda limpa e Santuário/Arco Élfico quebrado à direita
	var camp_props := [

		# ACAMPAMENTO COESO à esquerda da estrada — tenda de lona natural envelhecida (sat_boost=0.22, ZERO aspecto brinquedo laranja!)
		{"p": "res://assets/kaykit/medieval_hexagon/tent.gltf",               "pos": Vector3(-7.6,  -0.05, -10.8), "s": 4.10,"rot": 0.68,  "t": Color(0.86, 0.82, 0.74), "sh": 2.1, "sat": 0.14},
		{"p": "res://assets/kaykit/medieval_hexagon/weaponrack.gltf",         "pos": Vector3(-9.1,  -0.04, -10.2), "s": 2.25,"rot": 0.82,  "t": Color(0.90, 0.86, 0.78), "sh": 0.6},
		# Pilha consolidada de suprimentos ao lado da tenda e fogueira
		{"p": "res://assets/kaykit/dungeon/barrel_small_stack.glb",           "pos": Vector3(-8.7,  -0.04, -8.9),  "s": 0.56,"rot": 0.30,  "t": Color(0.82, 0.76, 0.68), "sh": 0.6, "sat": 0.44},
		{"p": "res://assets/kaykit/dungeon/chest.glb",                        "pos": Vector3(-8.0,  -0.04, -8.7),  "s": 0.50,"rot": 0.55,  "t": Color(0.84, 0.78, 0.70), "sh": 0.55, "sat": 0.48},
		{"p": "res://assets/kaykit/medieval_hexagon/sack.gltf",               "pos": Vector3(-7.4,  -0.04, -8.9),  "s": 2.40,"rot": -0.35, "t": Color(0.90, 0.84, 0.74), "sh": 0.45},
		{"p": "res://assets/kaykit/medieval_hexagon/resource_lumber.gltf",    "pos": Vector3(-5.7,  -0.05, -9.2),  "s": 1.85,"rot": 0.52,  "t": Color(0.88, 0.82, 0.74), "sh": 0.60},
		{"p": "res://assets/kaykit/dungeon/keg.glb",                          "pos": Vector3(-5.6,  -0.04, -10.3), "s": 0.54,"rot": -0.40, "t": Color(0.82, 0.76, 0.68), "sh": 0.45, "sat": 0.44},

		# v16: Removido blob verde e lajes soltas do primeiro plano + bloco isolado distante à direita — substituídos por bordas naturais limpas
		{"p": "res://assets/kaykit/forest/Rock_1_B_Color1.gltf",              "pos": Vector3(-4.2,  -0.28, -11.8), "s": 0.76,"sy": 0.54, "rot": 1.1,   "t": Color(0.82, 0.84, 0.76), "sh": 0.36},
		{"p": "res://assets/kaykit/forest/Rock_1_C_Color1.gltf",              "pos": Vector3(-5.8,  -0.28, -12.6), "s": 0.96,"sy": 0.68, "rot": 0.35,  "t": Color(0.82, 0.84, 0.76), "sh": 0.42},

		# Cluster consolidado de afloramento rochoso orgânico na borda esquerda (substituindo montes pontudos/caixas soltas)
		{"p": "res://assets/kaykit/forest/Rock_3_B_Color1.gltf",              "pos": Vector3(-10.6, -0.34, -2.9),  "s": 1.55,"sy": 1.05, "rot": 0.75, "t": Color(0.76, 0.80, 0.72), "sh": 0.85},
		{"p": "res://assets/kaykit/forest/Rock_1_C_Color1.gltf",              "pos": Vector3(-9.4,  -0.30, -3.6),  "s": 1.25,"sy": 0.90, "rot": 2.10, "t": Color(0.74, 0.79, 0.70), "sh": 0.65},
		{"p": "res://assets/kaykit/forest/Rock_1_B_Color1.gltf",              "pos": Vector3(-11.4, -0.28, -3.8),  "s": 1.15,"sy": 0.85, "rot": -0.6, "t": Color(0.76, 0.80, 0.72), "sh": 0.55},
	]
	for cp in camp_props:
		var sc_v := float(cp["s"])
		var sy_v := float(cp["sy"]) if cp.has("sy") else sc_v
		var sat_v := float(cp["sat"]) if cp.has("sat") else -1.0
		var cp_n := _add_ground_blended_prop(root, String(cp["p"]), cp["pos"] as Vector3, Vector3(sc_v, sy_v, sc_v), float(cp["rot"]), cp["t"] as Color, quality, float(cp["sh"]), Color(-1, -1, -1), false, sat_v)
		if cp_n != null:
			if cp.has("rx"):
				cp_n.rotation.x = float(cp["rx"])
			if cp.has("rz"):
				cp_n.rotation.z = float(cp["rz"])

	# v15: Santuário / Arco Élfico Quebrado à direita da estrada (ponto focal artístico com pedra marfim-musgosa, arco curvo quebrado, runa brilhante, hera e flores)
	_build_elven_ruin_shrine(root, Vector3(10.6, 0.0, -5.8), quality)
	# v16: Expansão do Acampamento (estandarte da expedição + barril grande)
	_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/crates_stacked.glb", Vector3(-6.3, -0.04, -11.2), Vector3(0.52, 0.52, 0.52), 0.48, Color(0.84, 0.78, 0.70), quality, 0.45, Color(-1, -1, -1), false, 0.42)
	_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/barrel_large.glb", Vector3(-9.3, -0.04, -9.6), Vector3(0.58, 0.58, 0.58), -0.35, Color(0.84, 0.78, 0.70), quality, 0.50, Color(-1, -1, -1), false, 0.45)
	# v16: Expansão do Santuário Élfico (escombros em mármore, pilar ornamentado quebrado, relíquia de espada/escudo e velas votivas)
	# v16: Blocos esculpidos de mármore marfim caídos (100% coesos com o arco, sem rocha cinza escura atrás do cristal)
	var mblk_mat := make_painterly_mat(Color(0.66, 0.64, 0.57), quality, {"height_ao_strength": 0.24, "ground_contact_ao": 0.28})
	for mbi in range(2):
		var mblk := MeshInstance3D.new()
		var mbm := BoxMesh.new(); mbm.size = Vector3(0.58 - float(mbi) * 0.14, 0.26, 0.36)
		mblk.mesh = mbm
		mblk.position = Vector3(11.8 + float(mbi) * 0.52, 0.11, -6.2 + float(mbi) * 0.48)
		mblk.rotation = Vector3(0.08, 0.45 + float(mbi) * 0.9, -0.10)
		mblk.material_override = mblk_mat
		root.add_child(mblk)
	# v16: Coluna élfica canelada caída em mármore marfim coeso ao lado do santuário (substituindo bloco escuro)
	var fallen_col := MeshInstance3D.new()
	var fcm := CylinderMesh.new(); fcm.top_radius = 0.28; fcm.bottom_radius = 0.30; fcm.height = 1.45; fcm.radial_segments = 16
	fallen_col.mesh = fcm
	fallen_col.position = Vector3(11.6, 0.24, -7.2)
	fallen_col.rotation = Vector3(0.16, 0.55, PI * 0.48)
	fallen_col.material_override = make_painterly_mat(Color(0.69, 0.66, 0.58), quality, {"fluting_strength": 0.14, "height_ao_strength": 0.24, "ground_contact_ao": 0.30})
	root.add_child(fallen_col)
	_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/sword_shield_broken.glb", Vector3(8.1, -0.03, -7.5), Vector3(0.66, 0.66, 0.66), -0.82, Color(0.86, 0.84, 0.80), quality, 0.35)
	_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3(8.5, 0.04, -8.3), Vector3(0.38, 0.40, 0.38), 0.3, Color(1.06, 0.98, 0.86), quality, 0.0)
	_add_ground_blended_prop(root, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3(10.2, 0.04, -8.5), Vector3(0.34, 0.36, 0.34), -0.6, Color(1.06, 0.98, 0.86), quality, 0.0)
	# v16: Postes de lanterna medievais e marcos de pedra guiando o olhar pela estrada até a Cidadela
	_build_combat_roadside_lanterns(root, quality)
	# v16: Vagalumes crepusculares suaves dançando sobre as poças e o Santuário Élfico (MEDIUM/HIGH)
	if quality >= 1:
		_build_combat_fireflies(root, quality)
	# v16: Placa de madeira medieval na beira da estrada apontando para a Cidadela e o Acampamento
	_build_combat_roadside_signpost(root, Vector3(-3.75, 0.0, -4.6), quality)
	# v17: Par de Pedras-Guia Élficas Esculpidas (obeliscos musgosos afilados com runa sutil e flores — zero aspecto cilindro/lixeira!)
	_build_combat_elven_waystones(root, quality)
	# v17: Torre de Vigia Élfica em Ruínas na colina média-esquerda (novo ponto focal arquitetônico painterly)
	_build_combat_elven_watchtower(root, Vector3(-10.6, 0.0, -21.2), quality)
	# v17: Estátua Guardiã Élfica junto ao Santuário + Riacho Murmurante + Tapetes de Folhas de Outono
	_build_elven_guardian_statue(root, Vector3(13.4, 0.0, -5.8), quality)
	_build_autumn_leaf_carpets(root, quality)
	_build_combat_whispering_stream(root, quality)
	# v17: Camada de profundidade em primeiro plano (moldura orgânica lateral) + silhueta distante do vale + névoa crepuscular e pólen dourado
	_build_combat_depth_layers_and_atmosphere(root, quality)
	_build_combat_kaykit_expansion_v18(root, quality)
	_build_combat_twilight_rays_and_road_markers_v18(root, quality)
	_build_combat_floating_arcane_monoliths_v19(root, quality)
	_build_combat_road_details_v19(root, quality)
	_build_combat_midground_kaykit_v19(root, quality)
	_build_soft_light_shafts_v19(root, quality, false)
	# v17: Integração orgânica de props KayKit ainda não utilizados (muretas de pedra, caixotes, barris, árvores variadas e arbustos extras)
	_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/fence_stone_straight.gltf", Vector3( 12.8, -0.18, -9.2), Vector3(2.8, 2.2, 2.8), -0.58, Color(0.68, 0.69, 0.62), quality, 0.50)
	_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/fence_stone_straight.gltf", Vector3(  8.8, -0.18, -11.4), Vector3(2.6, 2.1, 2.6),  0.12, Color(0.66, 0.68, 0.60), quality, 0.48)
	_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/fence_stone_straight.gltf", Vector3(-10.8, -0.18, -12.6), Vector3(2.8, 2.2, 2.8),  0.42, Color(0.68, 0.69, 0.62), quality, 0.48)
	_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/crate_A_small.gltf", Vector3(-7.0, -0.04, -10.0), Vector3(2.0, 2.0, 2.0), 0.35, Color(0.86, 0.80, 0.72), quality, 0.35)
	_add_ground_blended_prop(root, "res://assets/kaykit/medieval_hexagon/barrel.gltf", Vector3(-6.4, -0.04, -9.4), Vector3(2.1, 2.1, 2.1), -0.6, Color(0.84, 0.78, 0.70), quality, 0.38)
	_add_ground_blended_prop(root, "res://assets/kaykit/forest/Tree_Bare_2_B_Color1.gltf", Vector3(-17.8, -0.12, -14.2), Vector3(1.55, 1.55, 1.55), 0.9, Color(0.56, 0.48, 0.44), quality, 0.85)
	var rng_st := RandomNumberGenerator.new()
	rng_st.seed = 1919
	_add_clustered_autumn_tree_v19(root, Vector3( 15.8, -0.10, -13.6), 1.45, rng_st, Color(0.82, 0.48, 0.18), Color(0.90, 0.66, 0.24), quality, 0)
	_add_clustered_autumn_tree_v19(root, Vector3(-12.2, -0.10, -16.8), 1.38, rng_st, Color(0.72, 0.34, 0.18), Color(0.84, 0.58, 0.22), quality, 1)
	_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_4_C_Color1.gltf", Vector3(-5.8, -0.08, -3.2), Vector3(0.95, 0.72, 0.95), 0.7, Color(0.86, 0.94, 0.80), quality, 0.30, Color(0.32, 0.54, 0.24))
	_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_3_C_Color1.gltf", Vector3( 6.4, -0.08, -3.0), Vector3(0.92, 0.70, 0.92), -1.1, Color(0.88, 0.92, 0.80), quality, 0.30, Color(0.72, 0.52, 0.20))
	_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_4_D_Color1.gltf", Vector3(-11.8, -0.08, -1.2), Vector3(1.10, 0.78, 1.10), 1.8, Color(0.86, 0.92, 0.78), quality, 0.35, Color(0.34, 0.52, 0.22))
	_add_ground_blended_prop(root, "res://assets/kaykit/forest/Bush_4_E_Color1.gltf", Vector3( 11.8, -0.08, -1.5), Vector3(1.08, 0.76, 1.08), -0.6, Color(0.86, 0.92, 0.78), quality, 0.35, Color(0.78, 0.44, 0.18))
	# v16: Moldura orgânica de primeiro plano lateral (rochas musgosas, flores e cogumelos nas bordas externas)
	_add_ground_blended_prop(root, "res://assets/kaykit/forest/Rock_1_B_Color1.gltf", Vector3(-9.2, -0.26, 2.8), Vector3(1.15, 0.76, 1.15), 0.6, Color(0.76, 0.80, 0.70), quality, 0.45)
	_add_ground_blended_prop(root, "res://assets/kaykit/forest/Rock_1_C_Color1.gltf", Vector3( 9.2, -0.26, 2.6), Vector3(1.10, 0.72, 1.10), -0.9, Color(0.76, 0.80, 0.70), quality, 0.45)
	_build_mushroom_cluster(root, Vector3(-8.4, 0.0, 2.9), quality)
	_build_mushroom_cluster(root, Vector3( 8.5, 0.0, 2.7), quality)
	_build_wildflower_cluster(root, Vector3(-8.8, 0.0, 2.1), quality)
	_build_wildflower_cluster(root, Vector3( 8.7, 0.0, 2.0), quality)

	# 4. Troncos caídos em madeira envelhecida + hera/arbustos cobrindo a ruína + cogumelos e flores silvestres
	if quality >= 1:
		var fallen_logs := [
			{"pos": Vector3(-8.8, 0.08, -2.8), "s": 0.68, "rot_y": 0.55},
			{"pos": Vector3(8.6,  0.08, -1.8), "s": 0.64, "rot_y": -0.82},
		]
		for fl in fallen_logs:
			var fsc := float(fl["s"])
			var log_n := _add_ground_blended_prop(root, "res://assets/kaykit/forest/Tree_Bare_1_A_Color1.gltf", fl["pos"] as Vector3, Vector3(fsc, fsc, fsc), float(fl["rot_y"]), Color(1.0, 1.0, 1.0), quality, 0.7, Color(-1, -1, -1), true)
			if log_n != null:
				log_n.rotation.z = PI * 0.48

		var base_veg := [
			# Hera/musgo subindo e abraçando o arco e os escombros da ruína à direita
			{"p": "res://assets/kaykit/forest/Bush_1_A_Color1.gltf", "pos": Vector3(11.0, -0.06, -5.0), "s": 1.15, "rot": 0.5,  "c": Color(0.36, 0.54, 0.22)},
			{"p": "res://assets/kaykit/forest/Bush_3_A_Color1.gltf", "pos": Vector3(10.4, -0.08, -3.9), "s": 0.98, "rot": 1.4,  "c": Color(0.40, 0.56, 0.25)},
			{"p": "res://assets/kaykit/forest/Bush_2_B_Color1.gltf", "pos": Vector3(12.8, -0.10, -5.8), "s": 1.12, "rot": 1.8,  "c": Color(0.76, 0.52, 0.20)},
			{"p": "res://assets/kaykit/forest/Grass_1_A_Color1.gltf","pos": Vector3(9.5,  -0.04, -4.5), "s": 1.18, "rot": 0.2,  "c": Color(-1, -1, -1)},
			# Vegetação abraçando o acampamento e troncos caídos
			{"p": "res://assets/kaykit/forest/Grass_2_A_Color1.gltf","pos": Vector3(-6.4, -0.04, -8.2), "s": 1.15, "rot": 1.1,  "c": Color(-1, -1, -1)},
			{"p": "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", "pos": Vector3(-8.6, -0.08, -3.4), "s": 0.92, "rot": 2.4,  "c": Color(0.44, 0.56, 0.26)},
			{"p": "res://assets/kaykit/forest/Bush_2_A_Color1.gltf", "pos": Vector3(8.2,  -0.08, -2.5), "s": 0.84, "rot": 0.9,  "c": Color(0.76, 0.58, 0.22)},
		]
		for bv in base_veg:
			var sc := float(bv["s"])
			var sy := float(bv["sy"]) if bv.has("sy") else sc * 0.88
			_add_ground_blended_prop(root, String(bv["p"]), bv["pos"] as Vector3, Vector3(sc, sy, sc), float(bv["rot"]), Color(0.90, 0.96, 0.84), quality, sc * 0.4, bv["c"] as Color)

		# Cogumelos pintados e flores silvestres na base dos troncos e árvores
		_build_mushroom_cluster(root, Vector3(-8.2, 0.0, -2.4), quality)
		_build_mushroom_cluster(root, Vector3(8.1,  0.0, -1.6), quality)
		_build_mushroom_cluster(root, Vector3(9.3,  0.0, -4.9), quality)
		_build_wildflower_cluster(root, Vector3(-5.8, 0.0, -7.2), quality)
		_build_wildflower_cluster(root, Vector3(6.2,  0.0, -6.2), quality)
		_build_wildflower_cluster(root, Vector3(-6.4, 0.0, -2.6), quality)
		# v16: Flores silvestres extras emoldurando lanternas da estrada, margens das poças e o prado do Santuário
		_build_wildflower_cluster(root, Vector3(-4.4, 0.0, -5.2), quality)
		_build_wildflower_cluster(root, Vector3( 4.6, 0.0, -4.6), quality)
		_build_wildflower_cluster(root, Vector3(-4.1, 0.0, -9.2), quality)
		_build_wildflower_cluster(root, Vector3( 4.4, 0.0, -9.6), quality)
		_build_wildflower_cluster(root, Vector3( 8.2, 0.0, -4.8), quality)
		_build_wildflower_cluster(root, Vector3(-7.6, 0.0, -6.2), quality)
		_build_wildflower_cluster(root, Vector3(6.8,  0.0, -3.2), quality)
		_build_wildflower_cluster(root, Vector3(-4.6, 0.0, -4.6), quality)
		_build_wildflower_cluster(root, Vector3(5.2,  0.0, -5.6), quality)
		_build_mushroom_cluster(root, Vector3(-7.4, 0.0, -5.8), quality)

	# Fogueira aconchegante bem no centro do acampamento (visível livre do HUD!) + chama da tocha no pilar
	_build_camp_campfire(root, Vector3(-6.6, 0.0, -9.6), quality)

	# v13: Bruma rasteira sutil sobre o prado e as poças (somente MEDIUM/HIGH)
	if quality >= 1:
		var mist := CPUParticles3D.new()
		mist.name = "GroundMistWisps"
		mist.add_to_group("no_painterly")
		mist.amount = 16 if quality >= 2 else 8
		mist.lifetime = 8.5
		mist.preprocess = 4.0
		mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		mist.emission_box_extents = Vector3(13.0, 0.25, 11.0)
		mist.direction = Vector3(1.0, 0.04, 0.2)
		mist.spread = 18.0
		mist.gravity = Vector3.ZERO
		mist.initial_velocity_min = 0.14
		mist.initial_velocity_max = 0.32
		mist.scale_amount_min = 0.85
		mist.scale_amount_max = 1.55
		var mg := Gradient.new()
		mg.offsets = PackedFloat32Array([0.0, 0.30, 0.72, 1.0])
		mg.colors = PackedColorArray([
			Color(0.82, 0.76, 0.86, 0.0),
			Color(0.86, 0.78, 0.90, 0.08),
			Color(0.82, 0.74, 0.86, 0.06),
			Color(0.76, 0.70, 0.82, 0.0),
		])
		mist.color_ramp = mg
		var mq := QuadMesh.new()
		mq.size = Vector2(3.6, 1.4)
		var mmat := StandardMaterial3D.new()
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mmat.vertex_color_use_as_albedo = true
		mmat.albedo_texture = DuskRiftVFX._get_ember_texture()
		mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mq.material = mmat
		mist.mesh = mq
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mist.position = Vector3(0.0, 0.55, -7.5)
		root.add_child(mist)

		# v14: Silhuetas sutis de aves/morcegos crepusculares sobrevoando ao longe perto da Cidadela
		var birds := CPUParticles3D.new()
		birds.name = "DistantDuskBirds"
		birds.add_to_group("no_painterly")
		birds.amount = 10 if quality >= 2 else 5
		birds.lifetime = 14.0
		birds.preprocess = 6.0
		birds.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		birds.emission_box_extents = Vector3(14.0, 2.2, 4.0)
		birds.direction = Vector3(-1.0, 0.06, 0.08)
		birds.spread = 12.0
		birds.gravity = Vector3.ZERO
		birds.initial_velocity_min = 1.6
		birds.initial_velocity_max = 2.8
		birds.scale_amount_min = 0.7
		birds.scale_amount_max = 1.25
		var bimg := Image.create(32, 16, false, Image.FORMAT_RGBA8)
		bimg.fill(Color(0, 0, 0, 0))
		for bx in range(32):
			var u := (float(bx) / 31.0) * 2.0 - 1.0 # -1..1
			var wing_y := 0.25 + 0.55 * sin(absf(u) * PI * 0.82) - 0.18 * (1.0 - absf(u))
			var thick := lerpf(0.18, 0.06, absf(u))
			for by in range(16):
				var v := float(by) / 15.0
				var dy := absf(v - wing_y)
				if dy < thick:
					var a := clampf(1.0 - dy / thick, 0.0, 1.0) * (1.0 - pow(absf(u), 4.0))
					bimg.set_pixel(bx, by, Color(1.0, 1.0, 1.0, a))
		var btex := ImageTexture.create_from_image(bimg)
		var bq := QuadMesh.new()
		bq.size = Vector2(0.85, 0.42)
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.albedo_color = Color(0.22, 0.16, 0.28, 0.65)
		bmat.albedo_texture = btex
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		bq.material = bmat
		birds.mesh = bq
		birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		birds.position = Vector3(6.0, 12.5, -36.0)
		root.add_child(birds)


static func _build_camp_campfire(parent: Node3D, pos: Vector3, quality: int) -> void:
	var cf := Node3D.new()
	cf.name = "CampfireCluster"
	cf.position = pos
	parent.add_child(cf)
	var stone_mat := make_painterly_mat(Color(0.56, 0.54, 0.52), quality)
	var log_mat := make_painterly_mat(Color(0.32, 0.20, 0.12), quality)
	# v16: Fumaça orgânica subindo suavemente da fogueira do acampamento (capped: 10 MED / 16 HIGH)
	if quality >= 1:
		var smk_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for sy in range(16):
			for sx in range(16):
				var dx := (float(sx) / 15.0) * 2.0 - 1.0
				var dy := (float(sy) / 15.0) * 2.0 - 1.0
				var a := pow(clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0), 2.2) * 0.16
				smk_img.set_pixel(sx, sy, Color(0.86, 0.78, 0.84, a))
		var smk_tex := ImageTexture.create_from_image(smk_img)
		var smoke := CPUParticles3D.new()
		smoke.name = "CampfireSmoke"
		smoke.add_to_group("no_painterly")
		smoke.amount = 16 if quality >= 2 else 10
		smoke.lifetime = 3.8
		smoke.preprocess = 1.8
		smoke.position = Vector3(0.0, 0.65, 0.0)
		smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		smoke.emission_sphere_radius = 0.18
		smoke.direction = Vector3(0.18, 1.0, -0.06)
		smoke.spread = 18.0
		smoke.gravity = Vector3(0.04, 0.12, 0.0)
		smoke.initial_velocity_min = 0.55
		smoke.initial_velocity_max = 0.90
		smoke.scale_amount_min = 0.35
		smoke.scale_amount_max = 0.95
		var sqm := QuadMesh.new(); sqm.size = Vector2(0.42, 0.42)
		var smm := StandardMaterial3D.new()
		smm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		smm.albedo_texture = smk_tex
		smm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		sqm.material = smm
		smoke.mesh = sqm
		cf.add_child(smoke)
	# v16: Tripé de ferro com caldeirão de aventureiro sobre a fogueira + banco de tronco ao lado
	var iron_m := make_painterly_mat(Color(0.22, 0.24, 0.28), quality, {"metallic_sheen": 0.78})
	for ti in range(3):
		var tang := float(ti) * (TAU / 3.0) + 0.4
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new(); lm.top_radius = 0.022; lm.bottom_radius = 0.028; lm.height = 1.25; lm.radial_segments = 6
		leg.mesh = lm
		leg.position = Vector3(cos(tang) * 0.26, 0.56, sin(tang) * 0.26)
		leg.rotation = Vector3(sin(tang) * 0.24, 0.0, -cos(tang) * 0.24)
		leg.material_override = iron_m
		cf.add_child(leg)
	var pot := MeshInstance3D.new()
	var ptm := SphereMesh.new(); ptm.radius = 0.22; ptm.height = 0.34; ptm.radial_segments = 10; ptm.rings = 6
	pot.mesh = ptm
	pot.position = Vector3(0.0, 0.62, 0.0)
	pot.material_override = iron_m
	cf.add_child(pot)
	var bench := MeshInstance3D.new()
	var bnm := CylinderMesh.new(); bnm.top_radius = 0.16; bnm.bottom_radius = 0.18; bnm.height = 1.18; bnm.radial_segments = 10
	bench.mesh = bnm
	bench.position = Vector3(0.82, 0.15, 0.68)
	bench.rotation = Vector3(0.0, 0.68, PI * 0.5)
	bench.material_override = log_mat
	cf.add_child(bench)
	# Anel de pedras
	for i in range(7):
		var ang := float(i) * (TAU / 7.0)
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.16; sm.height = 0.20; sm.radial_segments = 6; sm.rings = 4
		st.mesh = sm
		st.position = Vector3(cos(ang) * 0.50, 0.04, sin(ang) * 0.50)
		st.scale = Vector3(1.15, 0.72, 0.95)
		st.material_override = stone_mat
		cf.add_child(st)
	# Toras cruzadas
	for i in range(3):
		var lg := MeshInstance3D.new()
		var lm := CylinderMesh.new(); lm.top_radius = 0.065; lm.bottom_radius = 0.075; lm.height = 0.78; lm.radial_segments = 6
		lg.mesh = lm
		lg.position = Vector3(0.0, 0.09, 0.0)
		lg.rotation = Vector3(PI * 0.46, float(i) * (PI / 3.0), 0.12)
		lg.material_override = log_mat
		cf.add_child(lg)
	# Brasas e chamas estilizadas em camadas
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.45, 0.12)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.42, 0.08)
	ember_mat.emission_energy_multiplier = 1.6
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ember := MeshInstance3D.new()
	var em := CylinderMesh.new(); em.top_radius = 0.30; em.bottom_radius = 0.34; em.height = 0.06; em.radial_segments = 10
	ember.mesh = em
	ember.position = Vector3(0.0, 0.04, 0.0)
	ember.material_override = ember_mat
	cf.add_child(ember)

	var flame_outer_mat := StandardMaterial3D.new()
	flame_outer_mat.albedo_color = Color(1.0, 0.58, 0.16, 0.90)
	flame_outer_mat.emission_enabled = true
	flame_outer_mat.emission = Color(1.0, 0.52, 0.12)
	flame_outer_mat.emission_energy_multiplier = 1.45
	flame_outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame_o := MeshInstance3D.new()
	var fom := CylinderMesh.new(); fom.top_radius = 0.0; fom.bottom_radius = 0.24; fom.height = 0.56; fom.radial_segments = 7
	flame_o.mesh = fom
	flame_o.position = Vector3(0.0, 0.34, 0.0)
	flame_o.material_override = flame_outer_mat
	cf.add_child(flame_o)

	var flame_inner_mat := StandardMaterial3D.new()
	flame_inner_mat.albedo_color = Color(1.0, 0.88, 0.42)
	flame_inner_mat.emission_enabled = true
	flame_inner_mat.emission = Color(1.0, 0.84, 0.36)
	flame_inner_mat.emission_energy_multiplier = 1.55
	flame_inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame_i := MeshInstance3D.new()
	var fim := CylinderMesh.new(); fim.top_radius = 0.0; fim.bottom_radius = 0.13; fim.height = 0.36; fim.radial_segments = 6
	flame_i.mesh = fim
	flame_i.position = Vector3(0.02, 0.26, 0.02)
	flame_i.material_override = flame_inner_mat
	cf.add_child(flame_i)

	if quality >= 1:
		var light := OmniLight3D.new()
		light.name = "CampfireLight"
		light.position = Vector3(0.0, 0.65, 0.0)
		light.light_color = Color(1.0, 0.64, 0.28)
		light.light_energy = 1.55
		light.omni_range = 6.2
		light.omni_attenuation = 1.6
		light.shadow_enabled = false
		cf.add_child(light)
		var tw := cf.create_tween().set_loops()
		tw.tween_property(light, "light_energy", 1.85, 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_property(light, "light_energy", 1.32, 0.28).set_trans(Tween.TRANS_SINE)
		tw.tween_property(light, "light_energy", 1.68, 0.19).set_trans(Tween.TRANS_SINE)
		var twf := cf.create_tween().set_loops()
		twf.tween_property(flame_o, "scale", Vector3(0.94, 1.12, 0.94), 0.24).set_trans(Tween.TRANS_SINE)
		twf.tween_property(flame_o, "scale", Vector3(1.06, 0.90, 1.06), 0.26).set_trans(Tween.TRANS_SINE)


static func _build_torch_glow(parent: Node3D, pos: Vector3, quality: int) -> void:
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.72, 0.24)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.62, 0.18)
	fmat.emission_energy_multiplier = 1.45
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.12; sm.height = 0.28; sm.radial_segments = 8
	orb.mesh = sm
	orb.position = pos
	orb.material_override = fmat
	parent.add_child(orb)
	if quality >= 2:
		var tl := OmniLight3D.new()
		tl.position = pos + Vector3(0.0, 0.18, 0.0)
		tl.light_color = Color(1.0, 0.68, 0.30)
		tl.light_energy = 1.15
		tl.omni_range = 4.6
		tl.shadow_enabled = false
		parent.add_child(tl)


static func _build_mushroom_cluster(parent: Node3D, pos: Vector3, quality: int) -> void:
	var mc := Node3D.new()
	mc.name = "MushroomCluster"
	mc.position = pos
	parent.add_child(mc)
	var stem_mat := make_painterly_mat(Color(0.90, 0.85, 0.74), quality)
	var cap_red := make_painterly_mat(Color(0.80, 0.24, 0.16), quality)
	var cap_gold := make_painterly_mat(Color(0.86, 0.56, 0.18), quality)
	var specs := [
		{"off": Vector3(0.0, 0.0, 0.0),   "s": 1.0,  "c": cap_red},
		{"off": Vector3(0.24, 0.0, 0.14), "s": 0.72, "c": cap_gold},
		{"off": Vector3(-0.18,0.0, 0.20), "s": 0.58, "c": cap_red},
	]
	for sp in specs:
		var s := float(sp["s"])
		var off := sp["off"] as Vector3
		var stem := MeshInstance3D.new()
		var sm := CylinderMesh.new(); sm.top_radius = 0.04 * s; sm.bottom_radius = 0.055 * s; sm.height = 0.18 * s; sm.radial_segments = 6
		stem.mesh = sm; stem.position = off + Vector3(0.0, 0.09 * s, 0.0)
		stem.material_override = stem_mat
		mc.add_child(stem)
		var cap := MeshInstance3D.new()
		var cm := SphereMesh.new(); cm.radius = 0.13 * s; cm.height = 0.14 * s; cm.radial_segments = 8; cm.rings = 4
		cap.mesh = cm; cap.position = off + Vector3(0.0, 0.19 * s, 0.0)
		cap.material_override = sp["c"] as Material
		mc.add_child(cap)


static func _build_wildflower_cluster(parent: Node3D, pos: Vector3, quality: int) -> void:
	var fc := Node3D.new()
	fc.name = "WildflowerCluster"
	fc.position = pos
	parent.add_child(fc)
	var stem_mat := make_painterly_mat(Color(0.32, 0.52, 0.22), quality)
	var cols := [
		make_painterly_mat(Color(0.96, 0.80, 0.26), quality),
		make_painterly_mat(Color(0.92, 0.52, 0.62), quality),
		make_painterly_mat(Color(0.96, 0.92, 0.82), quality),
	]
	var offsets := [Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.0, 0.12), Vector3(-0.22, 0.0, 0.22), Vector3(0.14, 0.0, -0.24)]
	for i in range(offsets.size()):
		var off: Vector3 = offsets[i] as Vector3
		var h := 0.22 + float(i % 2) * 0.08
		var st := MeshInstance3D.new()
		var sm := CylinderMesh.new(); sm.top_radius = 0.015; sm.bottom_radius = 0.02; sm.height = h; sm.radial_segments = 5
		st.mesh = sm; st.position = off + Vector3(0.0, h * 0.5, 0.0)
		st.material_override = stem_mat
		fc.add_child(st)
		var pet := MeshInstance3D.new()
		var pm := SphereMesh.new(); pm.radius = 0.07; pm.height = 0.07; pm.radial_segments = 6; pm.rings = 4
		pet.mesh = pm; pet.position = off + Vector3(0.0, h + 0.02, 0.0)
		pet.material_override = cols[i % cols.size()]
		fc.add_child(pet)


static func _build_elven_ruin_shrine(parent: Node3D, center: Vector3, quality: int) -> void:
	# v15 (iter 2): Arco Élfico Quebrado em pedra calcária envelhecida + Santuário Rúnico coeso e sem lacunas
	var shrine := Node3D.new()
	shrine.name = "ElvenRuinShrine"
	shrine.position = center
	shrine.rotation.y = -0.44
	parent.add_child(shrine)

	# v17: Paleta painterly de mármore envelhecido com variação tonal rica (marfim quente -> travertino -> cinza-pomba frio nas juntas + AO de fenda + musgo, zero branco estourado!)
	var antique_stone: Material = make_painterly_mat(Color(0.72, 0.68, 0.60), quality, {"fluting_strength": 0.14, "height_ao_strength": 0.26, "ground_contact_ao": 0.32, "specular_strength": 0.18})
	var weathered_stone: Material = make_painterly_mat(Color(0.60, 0.61, 0.58), quality, {"height_ao_strength": 0.30, "ground_contact_ao": 0.36, "specular_strength": 0.14})
	var arch_marble: Material = make_painterly_mat(Color(0.76, 0.71, 0.62), quality, {"height_ao_strength": 0.20, "ground_contact_ao": 0.16, "specular_strength": 0.20})
	var cool_crevice_stone: Material = make_painterly_mat(Color(0.63, 0.64, 0.62), quality, {"height_ao_strength": 0.26, "ground_contact_ao": 0.20, "specular_strength": 0.16})
	var dark_moss_stone: Material = make_painterly_mat(Color(0.52, 0.56, 0.46), quality, {"height_ao_strength": 0.28, "ground_contact_ao": 0.34, "specular_strength": 0.12})
	var gold_trim: Material = make_painterly_mat(Color(0.84, 0.67, 0.28), quality, {"metallic_sheen": 0.80, "specular_strength": 0.42})

	# 1. Plataforma circular baixa de pedra musgosa (afundada nas bordas para fundir no gramado sem degrau artificial)
	var dais := MeshInstance3D.new()
	var dm := CylinderMesh.new(); dm.top_radius = 2.05; dm.bottom_radius = 2.55; dm.height = 0.22; dm.radial_segments = 18
	dais.mesh = dm
	dais.position = Vector3(0.0, 0.04, 0.0)
	dais.material_override = dark_moss_stone
	shrine.add_child(dais)

	# 2. Dois pilares élficos canelados (esquerdo = 2.55m sustentando o arco; direito = 1.62m quebrado)
	var pier_specs := [
		{"x": -1.42, "h": 2.55, "rz":  0.02},
		{"x":  1.42, "h": 1.62, "rz": -0.04},
	]
	for ps in pier_specs:
		var px := float(ps["x"])
		var ph := float(ps["h"])
		var plinth := MeshInstance3D.new()
		var plm := CylinderMesh.new(); plm.top_radius = 0.39; plm.bottom_radius = 0.48; plm.height = 0.34; plm.radial_segments = 14
		plinth.mesh = plm
		plinth.position = Vector3(px, 0.24, 0.0)
		plinth.material_override = weathered_stone
		shrine.add_child(plinth)

		var shaft := MeshInstance3D.new()
		var shm := CylinderMesh.new(); shm.top_radius = 0.27; shm.bottom_radius = 0.32; shm.height = ph; shm.radial_segments = 16
		shaft.mesh = shm
		shaft.position = Vector3(px, 0.38 + ph * 0.5, 0.0)
		shaft.rotation.z = float(ps["rz"])
		shaft.material_override = antique_stone
		shrine.add_child(shaft)

		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.37; cm.bottom_radius = 0.28; cm.height = 0.20; cm.radial_segments = 14
		cap.mesh = cm
		cap.position = Vector3(px, 0.38 + ph + 0.08, 0.0)
		cap.material_override = weathered_stone
		shrine.add_child(cap)

		var band := MeshInstance3D.new()
		var bm := TorusMesh.new(); bm.inner_radius = 0.25; bm.outer_radius = 0.34; bm.rings = 16; bm.ring_segments = 8
		band.mesh = bm
		band.position = Vector3(px, 0.38 + ph * 0.90, 0.0)
		band.material_override = gold_trim
		shrine.add_child(band)

	# 3. Arco Élfico Curvo SÓLIDO e Contínuo (15 aduelas sobrepostas a cada 8.5° sem nenhuma lacuna + fecho dourado + fratura natural)
	var arch_r := 1.42
	var arch_cy := 2.94
	var seg_count := 15
	for i in range(seg_count):
		var deg := 179.0 - float(i) * 8.4 # 179° -> ~61° (quebra orgânica após o topo)
		var rad := deg_to_rad(deg)
		var is_key := (i == 9)
		var is_tip := (i == seg_count - 1)
		var vblock := MeshInstance3D.new()
		var vm := BoxMesh.new()
		var bw := 0.34 if is_key else (0.28 if is_tip else 0.32)
		var bh := 0.50 if is_key else (0.34 if is_tip else 0.42)
		var bd := 0.54 if is_key else 0.48
		vm.size = Vector3(bw, bh, bd)
		vblock.mesh = vm
		vblock.position = Vector3(cos(rad) * arch_r, arch_cy + sin(rad) * arch_r * 0.84, 0.0)
		vblock.rotation.z = rad - PI * 0.5 + (0.14 if is_tip else 0.0)
		vblock.material_override = arch_marble if is_key else (cool_crevice_stone if i % 3 == 1 else (weathered_stone if i <= 2 else antique_stone))
		shrine.add_child(vblock)
		if is_key:
			var gkey := MeshInstance3D.new()
			var gkm := BoxMesh.new(); gkm.size = Vector3(0.14, 0.54, 0.58)
			gkey.mesh = gkm
			gkey.position = vblock.position
			gkey.rotation = vblock.rotation
			gkey.material_override = gold_trim
			shrine.add_child(gkey)

	# 4. Fragmento caído do arco + pedra quebrada repousando no gramado à direita
	var fallen := MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(0.92, 0.38, 0.48)
	fallen.mesh = fm
	fallen.position = Vector3(1.55, 0.14, 0.98)
	fallen.rotation = Vector3(0.18, 0.62, -0.24)
	fallen.material_override = antique_stone
	shrine.add_child(fallen)

	# 5. Altar central esculpido com cristal rúnico élfico brilhante (contraste frio turquesa-dourado equilibrando a fogueira quente à esquerda)
	var altar := MeshInstance3D.new()
	var alm := CylinderMesh.new(); alm.top_radius = 0.40; alm.bottom_radius = 0.54; alm.height = 0.70; alm.radial_segments = 8
	altar.mesh = alm
	altar.position = Vector3(0.0, 0.44, 0.0)
	altar.material_override = antique_stone
	shrine.add_child(altar)

	var altar_ring := MeshInstance3D.new()
	var arm := TorusMesh.new(); arm.inner_radius = 0.36; arm.outer_radius = 0.44; arm.rings = 16; arm.ring_segments = 6
	altar_ring.mesh = arm
	altar_ring.position = Vector3(0.0, 0.78, 0.0)
	altar_ring.material_override = gold_trim
	shrine.add_child(altar_ring)

	var crystal := MeshInstance3D.new()
	crystal.name = "ShrineRuneCrystal"
	crystal.add_to_group("no_painterly")
	var crm := PrismMesh.new(); crm.size = Vector3(0.30, 0.64, 0.30)
	crystal.mesh = crm
	crystal.position = Vector3(0.0, 1.24, 0.0)
	crystal.rotation.y = 0.5
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(0.56, 0.94, 1.0, 0.94)
	cmat.emission_enabled = true
	cmat.emission = Color(0.32, 0.86, 1.0)
	cmat.emission_energy_multiplier = 2.0
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crystal.material_override = cmat
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shrine.add_child(crystal)

	var glow_orb := MeshInstance3D.new()
	glow_orb.add_to_group("no_painterly")
	var gom := SphereMesh.new(); gom.radius = 0.46; gom.height = 0.92; gom.radial_segments = 12; gom.rings = 8
	glow_orb.mesh = gom
	glow_orb.position = Vector3(0.0, 1.20, 0.0)
	var gomat := StandardMaterial3D.new()
	gomat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gomat.albedo_color = Color(0.42, 0.88, 1.0, 0.20)
	gomat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gomat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gomat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow_orb.material_override = gomat
	glow_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shrine.add_child(glow_orb)

	if quality >= 1:
		var sl := OmniLight3D.new()
		sl.name = "ShrineRuneLight"
		sl.light_color = Color(0.42, 0.86, 1.0)
		sl.light_energy = 1.65 if quality >= 2 else 1.15
		sl.omni_range = 7.4
		sl.omni_attenuation = 1.5
		sl.shadow_enabled = false
		sl.position = Vector3(0.0, 1.45, 0.2)
		shrine.add_child(sl)

		var rp := CPUParticles3D.new()
		rp.name = "ShrineRuneWisps"
		rp.add_to_group("no_painterly")
		rp.amount = 14 if quality >= 2 else 6
		rp.lifetime = 3.2
		rp.preprocess = 1.5
		rp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		rp.emission_sphere_radius = 0.65
		rp.direction = Vector3(0.0, 1.0, 0.0)
		rp.spread = 22.0
		rp.gravity = Vector3(0.0, 0.12, 0.0)
		rp.initial_velocity_min = 0.25
		rp.initial_velocity_max = 0.55
		rp.scale_amount_min = 0.45
		rp.scale_amount_max = 0.95
		var rg := Gradient.new()
		rg.offsets = PackedFloat32Array([0.0, 0.25, 0.78, 1.0])
		rg.colors = PackedColorArray([
			Color(0.65, 0.98, 1.0, 0.0),
			Color(0.55, 0.94, 1.0, 0.78),
			Color(0.96, 0.88, 0.52, 0.55),
			Color(0.96, 0.84, 0.44, 0.0),
		])
		rp.color_ramp = rg
		var rq := QuadMesh.new(); rq.size = Vector2(0.18, 0.18)
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.vertex_color_use_as_albedo = true
		rmat.albedo_texture = DuskRiftVFX._get_ember_texture()
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		rq.material = rmat
		rp.mesh = rq
		rp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rp.position = Vector3(0.0, 1.15, 0.0)
		shrine.add_child(rp)

	# 6. Props KayKit orgânicos abraçando o santuário: velas, relíquia caída, rochas musgosas, hera escorrendo no arco e flores!
	_add_ground_blended_prop(shrine, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3(-0.68, 0.14, 0.55), Vector3(0.42, 0.42, 0.42), 0.3, Color(1.06, 0.98, 0.86), quality, 0.0)
	_add_ground_blended_prop(shrine, "res://assets/kaykit/dungeon/candle_lit.glb", Vector3( 0.65, 0.14, 0.48), Vector3(0.36, 0.36, 0.36), -0.5, Color(1.06, 0.98, 0.86), quality, 0.0)
	_add_ground_blended_prop(shrine, "res://assets/kaykit/dungeon/sword_shield_broken.glb", Vector3(-1.05, 0.02, 1.38), Vector3(0.84, 0.84, 0.84), 0.72, Color(0.82, 0.80, 0.76), quality, 0.42)
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Rock_3_B_Color1.gltf", Vector3( 2.15, -0.28, -0.45), Vector3(1.35, 0.90, 1.35), 0.5, Color(0.68, 0.74, 0.64), quality, 0.75)
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Rock_1_C_Color1.gltf", Vector3(-2.10, -0.26, -0.60), Vector3(1.25, 0.84, 1.25), -0.8, Color(0.68, 0.74, 0.64), quality, 0.65)
	# Hera densa cobrindo o ombro esquerdo, o topo do arco e o pilar direito quebrado
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", Vector3(-1.32, 3.05, 0.08), Vector3(1.12, 0.58, 0.88), 0.4, Color(0.86, 0.94, 0.80), quality, 0.0, Color(0.28, 0.52, 0.22))
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", Vector3(-1.05, 3.55, 0.10), Vector3(0.88, 0.44, 0.72), 1.7, Color(0.86, 0.94, 0.80), quality, 0.0, Color(0.34, 0.56, 0.24))
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Bush_1_A_Color1.gltf", Vector3(-0.75, 3.85, 0.05), Vector3(0.76, 0.42, 0.68), 1.1, Color(0.88, 0.94, 0.82), quality, 0.0, Color(0.34, 0.54, 0.24))
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", Vector3( 1.44, 1.98, 0.05), Vector3(0.76, 0.44, 0.72), 1.4, Color(0.88, 0.94, 0.82), quality, 0.0, Color(0.34, 0.54, 0.24))
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Bush_2_B_Color1.gltf", Vector3( 1.95, -0.08, 0.65), Vector3(0.95, 0.74, 0.95), 2.0, Color(0.88, 0.94, 0.82), quality, 0.45, Color(0.76, 0.52, 0.20))
	_add_ground_blended_prop(shrine, "res://assets/kaykit/forest/Bush_1_A_Color1.gltf", Vector3(-1.85, -0.08, 0.35), Vector3(0.92, 0.68, 0.92), 0.9, Color(0.88, 0.94, 0.82), quality, 0.45, Color(0.36, 0.54, 0.24))
	_build_wildflower_cluster(shrine, Vector3(-1.65, 0.0, 1.25), quality)
	_build_wildflower_cluster(shrine, Vector3( 1.35, 0.0, 1.55), quality)
	_build_mushroom_cluster(shrine, Vector3(-1.90, 0.0, 0.45), quality)


static func _build_lobby_god_rays(stage: Node3D, quality: int) -> void:
	# v15: Feixes dourados diagonais ultra-sutis entrando no terraço do Lobby (MEDIUM/HIGH)
	var rays := Node3D.new()
	rays.name = "LobbyGodRays"
	rays.add_to_group("no_painterly")
	stage.add_child(rays)

	var rimg := Image.create(32, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var v := float(y) / 63.0
		var v_fade := sin(v * PI) * (1.0 - v * 0.35)
		for x in range(32):
			var u := absf((float(x) / 31.0) * 2.0 - 1.0)
			var h_fade := pow(clampf(1.0 - u, 0.0, 1.0), 2.2)
			var a := v_fade * h_fade
			rimg.set_pixel(x, y, Color(1.0, 0.90, 0.64, a))
	var rtex := ImageTexture.create_from_image(rimg)

	var specs := [
		{"pos": Vector3(-2.6, 4.2, -3.2), "size": Vector2(2.4, 8.8), "rz": -0.34, "alpha": 0.11 if quality >= 2 else 0.08},
		{"pos": Vector3( 1.8, 4.5, -3.6), "size": Vector2(2.8, 9.2), "rz": -0.30, "alpha": 0.10 if quality >= 2 else 0.07},
		{"pos": Vector3( 4.6, 3.9, -2.4), "size": Vector2(2.0, 8.0), "rz": -0.36, "alpha": 0.08 if quality >= 2 else 0.05},
	]
	for sp in specs:
		var mi := MeshInstance3D.new()
		mi.add_to_group("no_painterly")
		var qm := QuadMesh.new()
		qm.size = sp["size"] as Vector2
		mi.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = rtex
		mat.albedo_color = Color(1.0, 0.88, 0.56, float(sp["alpha"]))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = mat
		mi.position = sp["pos"] as Vector3
		mi.rotation = Vector3(0.08, 0.12, float(sp["rz"]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rays.add_child(mi)
	# v16: Poeira dourada iluminada flutuando suavemente pelos feixes de luz do Lobby (capped: 14 MED / 24 HIGH)
	var motes := CPUParticles3D.new()
	motes.name = "LobbyGoldenMotes"
	motes.add_to_group("no_painterly")
	motes.amount = 24 if quality >= 2 else 14
	motes.lifetime = 5.5
	motes.preprocess = 2.5
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(4.5, 2.2, 3.5)
	motes.position = Vector3(0.0, 2.2, -0.8)
	motes.gravity = Vector3(0.0, 0.06, 0.0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.16
	motes.direction = Vector3(0.15, 1.0, 0.0)
	motes.spread = 55.0
	motes.scale_amount_min = 0.035
	motes.scale_amount_max = 0.075
	var mimg := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for my in range(16):
		for mx in range(16):
			var dx := (float(mx) / 15.0) * 2.0 - 1.0
			var dy := (float(my) / 15.0) * 2.0 - 1.0
			var d := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.4)
			mimg.set_pixel(mx, my, Color(1.0, 0.92, 0.66, a))
	var mtex := ImageTexture.create_from_image(mimg)
	var mq := QuadMesh.new(); mq.size = Vector2(0.09, 0.09)
	motes.scale_amount_min = 0.65
	motes.scale_amount_max = 1.35
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.albedo_texture = mtex
	mm.albedo_color = Color(1.0, 0.92, 0.66, 0.72)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mq.material = mm
	motes.mesh = mq
	rays.add_child(motes)


static func _build_combat_roadside_lanterns(parent: Node3D, quality: int) -> void:
	# v16: 4 postes de lanterna medievais de madeira + marcos de pedra musgosos ladeando a estrada
	var grp := Node3D.new()
	grp.name = "RoadsideLanternsAndMilestones"
	parent.add_child(grp)
	var wood_mat := make_painterly_mat(Color(0.36, 0.24, 0.14), quality)
	var iron_mat := make_painterly_mat(Color(0.24, 0.26, 0.30), quality, {"metallic_sheen": 0.72, "specular_strength": 0.38})
	var stone_mat := make_painterly_mat(Color(0.64, 0.65, 0.57), quality, {"height_ao_strength": 0.22})
	var gold_mat := make_painterly_mat(Color(0.92, 0.74, 0.30), quality, {"metallic_sheen": 0.84})
	var glass_mat := StandardMaterial3D.new()
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass_mat.albedo_color = Color(1.0, 0.86, 0.48, 0.95)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(1.0, 0.72, 0.28)
	glass_mat.emission_energy_multiplier = 2.2

	var post_specs := [
		{"pos": Vector3(-3.9, 0.0, -5.8),  "rot":  0.32, "lit": true},
		{"pos": Vector3( 4.1, 0.0, -5.2),  "rot": -0.38, "lit": true},
		{"pos": Vector3(-3.6, 0.0, -14.4), "rot":  0.22, "lit": quality >= 2},
		{"pos": Vector3( 3.7, 0.0, -13.8), "rot": -0.26, "lit": quality >= 2},
	]
	for sp in post_specs:
		var p := Node3D.new()
		p.position = sp["pos"] as Vector3
		p.rotation.y = float(sp["rot"])
		grp.add_child(p)
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new(); bm.top_radius = 0.22; bm.bottom_radius = 0.30; bm.height = 0.32; bm.radial_segments = 8
		base.mesh = bm; base.position.y = 0.14; base.material_override = stone_mat
		p.add_child(base)
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new(); pm.top_radius = 0.075; pm.bottom_radius = 0.105; pm.height = 2.25; pm.radial_segments = 8
		pole.mesh = pm; pole.position.y = 1.24; pole.material_override = wood_mat
		p.add_child(pole)
		# v16: Base de pedra musgosa ancorando organicamente o poste de lanterna na grama
		var lbase := MeshInstance3D.new()
		var lbm := CylinderMesh.new(); lbm.top_radius = 0.16; lbm.bottom_radius = 0.24; lbm.height = 0.18; lbm.radial_segments = 8
		lbase.mesh = lbm; lbase.position = Vector3(0.0, 0.08, 0.0); lbase.material_override = stone_mat
		p.add_child(lbase)
		var dir_x := 1.0 if p.position.x < 0.0 else -1.0
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new(); am.size = Vector3(0.68, 0.09, 0.09)
		arm.mesh = am; arm.position = Vector3(dir_x * 0.28, 2.22, 0.0); arm.material_override = wood_mat
		p.add_child(arm)
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.02; cm.bottom_radius = 0.18; cm.height = 0.14; cm.radial_segments = 6
		cap.mesh = cm; cap.position = Vector3(dir_x * 0.52, 2.08, 0.0); cap.material_override = iron_mat
		p.add_child(cap)
		var lantern := MeshInstance3D.new()
		lantern.add_to_group("no_painterly")
		var lm := CylinderMesh.new(); lm.top_radius = 0.11; lm.bottom_radius = 0.09; lm.height = 0.26; lm.radial_segments = 6
		lantern.mesh = lm; lantern.position = Vector3(dir_x * 0.52, 1.90, 0.0); lantern.material_override = glass_mat
		lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(lantern)
		if quality >= 1 and bool(sp["lit"]):
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.76, 0.36)
			light.light_energy = 1.35 if quality >= 2 else 0.95
			light.omni_range = 5.6
			light.omni_attenuation = 1.65
			light.shadow_enabled = false
			light.position = Vector3(dir_x * 0.52, 1.88, 0.0)
			p.add_child(light)
		attach_contact_shadow(p, 0.52)

	var stone_pts := [
		Vector3(-3.3, 0.0, -9.8),
		Vector3( 3.5, 0.0, -9.4),
		Vector3(-3.1, 0.0, -18.5),
		Vector3( 3.2, 0.0, -18.2),
	]
	for spt in stone_pts:
		var ms := MeshInstance3D.new()
		var msm := CylinderMesh.new(); msm.top_radius = 0.16; msm.bottom_radius = 0.22; msm.height = 0.62; msm.radial_segments = 8
		ms.mesh = msm; ms.position = spt + Vector3(0.0, 0.26, 0.0); ms.material_override = stone_mat
		grp.add_child(ms)
		var ring := MeshInstance3D.new()
		var rtm := TorusMesh.new(); rtm.inner_radius = 0.15; rtm.outer_radius = 0.19; rtm.rings = 12; rtm.ring_segments = 6
		ring.mesh = rtm; ring.position = spt + Vector3(0.0, 0.44, 0.0); ring.material_override = gold_mat
		grp.add_child(ring)


static func _build_combat_fireflies(parent: Node3D, quality: int) -> void:
	# v16: Vagalumes dourado-esmeralda dançando sobre as duas poças e o Santuário Élfico (capped: 14 MED / 24 HIGH)
	var fimg := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for fy in range(16):
		for fx in range(16):
			var dx := (float(fx) / 15.0) * 2.0 - 1.0
			var dy := (float(fy) / 15.0) * 2.0 - 1.0
			var a := pow(clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0), 2.3)
			fimg.set_pixel(fx, fy, Color(0.92, 1.0, 0.56, a))
	var ftex := ImageTexture.create_from_image(fimg)
	var fq := QuadMesh.new(); fq.size = Vector2(0.11, 0.11)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.albedo_texture = ftex
	fm.albedo_color = Color(0.94, 1.0, 0.58, 0.88)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fq.material = fm

	var zones := [
		{"pos": Vector3(-5.8, 0.65, -7.0), "ext": Vector3(2.4, 0.65, 2.0), "cnt": 10 if quality >= 2 else 6},
		{"pos": Vector3( 7.6, 0.85, -8.2), "ext": Vector3(3.0, 0.90, 2.6), "cnt": 14 if quality >= 2 else 8},
	]
	for z in zones:
		var ff := CPUParticles3D.new()
		ff.name = "TwilightFireflies"
		ff.add_to_group("no_painterly")
		ff.amount = int(z["cnt"])
		ff.lifetime = 4.6
		ff.preprocess = 2.2
		ff.position = z["pos"] as Vector3
		ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ff.emission_box_extents = z["ext"] as Vector3
		ff.direction = Vector3(0.0, 1.0, 0.0)
		ff.spread = 180.0
		ff.gravity = Vector3(0.0, 0.03, 0.0)
		ff.initial_velocity_min = 0.08
		ff.initial_velocity_max = 0.24
		ff.scale_amount_min = 0.65
		ff.scale_amount_max = 1.35
		ff.mesh = fq
		parent.add_child(ff)


static func _build_combat_roadside_signpost(parent: Node3D, pos: Vector3, quality: int) -> void:
	# v16: Placa direcional medieval em madeira rústica apontando para a Cidadela e o Acampamento
	var sp := Node3D.new()
	sp.name = "CombatRoadsideSignpost"
	sp.position = pos
	sp.rotation.y = 0.24
	parent.add_child(sp)
	var wood_dark := make_painterly_mat(Color(0.32, 0.21, 0.13), quality)
	var wood_board := make_painterly_mat(Color(0.48, 0.34, 0.20), quality)
	var iron_mat := make_painterly_mat(Color(0.28, 0.30, 0.34), quality, {"metallic_sheen": 0.75})
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.058; pm.bottom_radius = 0.074; pm.height = 1.65; pm.radial_segments = 8
	post.mesh = pm; post.position = Vector3(0.0, 0.80, 0.0); post.material_override = wood_dark
	sp.add_child(post)
	var cap := MeshInstance3D.new()
	var cm := PrismMesh.new(); cm.size = Vector3(0.15, 0.12, 0.15)
	cap.mesh = cm; cap.position = Vector3(0.0, 1.66, 0.0); cap.material_override = iron_mat
	sp.add_child(cap)
	# Duas tábuas direcionais (uma para a Cidadela ao fundo, outra para o Acampamento à esquerda)
	var boards := [
		{"y": 1.38, "ry":  0.32, "rz":  0.04, "x":  0.22},
		{"y": 1.12, "ry": -0.45, "rz": -0.05, "x": -0.20},
	]
	for b in boards:
		var brd := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.66, 0.17, 0.042)
		brd.mesh = bm
		brd.position = Vector3(float(b["x"]), float(b["y"]), 0.06)
		brd.rotation = Vector3(0.0, float(b["ry"]), float(b["rz"]))
		brd.material_override = wood_board
		sp.add_child(brd)
	_build_wildflower_cluster(sp, Vector3(0.25, 0.0, 0.22), quality)


static func _build_lobby_royal_braziers(parent: Node3D, quality: int) -> void:
	# v16: Braseiros reais em mármore e bronze-ouro no terraço do Lobby com chama suave e faíscas (capped)
	var marble_m := make_painterly_mat(Color(0.86, 0.82, 0.74), quality, {"fluting_strength": 0.08})
	var gold_m := make_painterly_mat(VisualArtDirection.GOLD_TRIM, quality, {"metallic_sheen": 0.88, "specular_strength": 0.48})
	var ember_m := StandardMaterial3D.new()
	ember_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_m.albedo_color = Color(1.0, 0.68, 0.22, 0.96)
	ember_m.emission_enabled = true
	ember_m.emission = Color(1.0, 0.56, 0.14)
	ember_m.emission_energy_multiplier = 2.4
	var flame_m := StandardMaterial3D.new()
	flame_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_m.albedo_color = Color(1.0, 0.84, 0.36, 0.86)
	flame_m.emission_enabled = true
	flame_m.emission = Color(1.0, 0.72, 0.24)
	flame_m.emission_energy_multiplier = 2.8
	flame_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	var spark_tex: ImageTexture = null
	if quality >= 1:
		var simg := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for sy in range(16):
			for sx in range(16):
				var dx := (float(sx) / 15.0) * 2.0 - 1.0
				var dy := (float(sy) / 15.0) * 2.0 - 1.0
				var a := pow(clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0), 2.4)
				simg.set_pixel(sx, sy, Color(1.0, 0.82, 0.38, a))
		spark_tex = ImageTexture.create_from_image(simg)

	for sgn in [-1.0, 1.0]:
		var bz := Node3D.new()
		bz.name = "LobbyBrazier_%s" % ("L" if sgn < 0.0 else "R")
		bz.position = Vector3(sgn * 3.55, 0.0, 0.35)
		parent.add_child(bz)
		var base := MeshInstance3D.new()
		var bsm := CylinderMesh.new(); bsm.top_radius = 0.20; bsm.bottom_radius = 0.32; bsm.height = 0.76; bsm.radial_segments = 12
		base.mesh = bsm; base.position = Vector3(0.0, 0.38, 0.0); base.material_override = marble_m
		bz.add_child(base)
		var bowl := MeshInstance3D.new()
		var bwm := CylinderMesh.new(); bwm.top_radius = 0.40; bwm.bottom_radius = 0.20; bwm.height = 0.24; bwm.radial_segments = 14
		bowl.mesh = bwm; bowl.position = Vector3(0.0, 0.86, 0.0); bowl.material_override = gold_m
		bz.add_child(bowl)
		var coals := MeshInstance3D.new()
		coals.add_to_group("no_painterly")
		var clm := SphereMesh.new(); clm.radius = 0.26; clm.height = 0.22; clm.radial_segments = 10
		coals.mesh = clm; coals.position = Vector3(0.0, 0.96, 0.0); coals.material_override = ember_m
		coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bz.add_child(coals)
		# v16: Chama esculpida orgânica em 2 camadas (âmbar externo + núcleo dourado quente, sem estouro branco)
		var outer_fl_m := StandardMaterial3D.new()
		outer_fl_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outer_fl_m.albedo_color = Color(1.0, 0.56, 0.14, 0.84)
		outer_fl_m.emission_enabled = true
		outer_fl_m.emission = Color(1.0, 0.46, 0.10)
		outer_fl_m.emission_energy_multiplier = 1.65
		outer_fl_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var fl_outer := MeshInstance3D.new()
		fl_outer.name = "BrazierFlameOuter"
		fl_outer.add_to_group("no_painterly")
		var fom := CylinderMesh.new(); fom.top_radius = 0.02; fom.bottom_radius = 0.20; fom.height = 0.42; fom.radial_segments = 10
		fl_outer.mesh = fom; fl_outer.position = Vector3(0.0, 1.16, 0.0); fl_outer.material_override = outer_fl_m
		fl_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bz.add_child(fl_outer)
		var inner_fl_m := StandardMaterial3D.new()
		inner_fl_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		inner_fl_m.albedo_color = Color(1.0, 0.84, 0.36, 0.92)
		inner_fl_m.emission_enabled = true
		inner_fl_m.emission = Color(1.0, 0.78, 0.28)
		inner_fl_m.emission_energy_multiplier = 1.85
		inner_fl_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var fl_inner := MeshInstance3D.new()
		fl_inner.add_to_group("no_painterly")
		var fim := CylinderMesh.new(); fim.top_radius = 0.01; fim.bottom_radius = 0.11; fim.height = 0.28; fim.radial_segments = 8
		fl_inner.mesh = fim; fl_inner.position = Vector3(0.0, 1.11, 0.0); fl_inner.material_override = inner_fl_m
		fl_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bz.add_child(fl_inner)
		if quality >= 1 and spark_tex != null:
			var spk := CPUParticles3D.new()
			spk.add_to_group("no_painterly")
			spk.amount = 10 if quality >= 2 else 6
			spk.lifetime = 2.4
			spk.preprocess = 1.2
			spk.position = Vector3(0.0, 1.12, 0.0)
			spk.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			spk.emission_sphere_radius = 0.16
			spk.direction = Vector3(0.0, 1.0, 0.0)
			spk.spread = 24.0
			spk.gravity = Vector3(0.0, 0.18, 0.0)
			spk.initial_velocity_min = 0.35
			spk.initial_velocity_max = 0.72
			spk.scale_amount_min = 0.55
			spk.scale_amount_max = 1.15
			var sqm := QuadMesh.new(); sqm.size = Vector2(0.08, 0.08)
			var smm := StandardMaterial3D.new()
			smm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			smm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			smm.albedo_texture = spark_tex
			smm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			smm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			sqm.material = smm
			spk.mesh = sqm
			bz.add_child(spk)


static func _build_combat_elven_waystones(parent: Node3D, quality: int) -> void:
	# v17: Pedras-Guia Élficas esculpidas (obeliscos afilados em pedra calcária musgosa com runa turquesa sutil, base de pedra e vegetação orgânica)
	var grp := Node3D.new()
	grp.name = "CombatElvenWaystones"
	parent.add_child(grp)
	var base_stone := make_painterly_mat(Color(0.50, 0.54, 0.46), quality, {"height_ao_strength": 0.30, "ground_contact_ao": 0.36})
	var body_stone := make_painterly_mat(Color(0.62, 0.63, 0.57), quality, {"height_ao_strength": 0.24, "ground_contact_ao": 0.28})
	var cap_stone := make_painterly_mat(Color(0.68, 0.66, 0.59), quality, {"height_ao_strength": 0.18})
	var rune_mat := StandardMaterial3D.new()
	rune_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rune_mat.albedo_color = Color(0.52, 0.90, 0.96, 0.90)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.32, 0.80, 0.92)
	rune_mat.emission_energy_multiplier = 1.45

	for sgn in [-1.0, 1.0]:
		var ws := Node3D.new()
		ws.position = Vector3(sgn * 5.25, 0.0, 1.85)
		ws.rotation = Vector3(0.04, -sgn * 0.28, sgn * 0.05)
		grp.add_child(ws)
		# Plinto octogonal musgoso enterrado na grama
		var plinth := MeshInstance3D.new()
		var plm := CylinderMesh.new(); plm.top_radius = 0.28; plm.bottom_radius = 0.38; plm.height = 0.22; plm.radial_segments = 6
		plinth.mesh = plm; plinth.position = Vector3(0.0, 0.07, 0.0); plinth.material_override = base_stone
		ws.add_child(plinth)
		# Corpo afilado de estela élfica (hexagonal/esculpido, zero cilindro!)
		var shaft := MeshInstance3D.new()
		var shm := CylinderMesh.new(); shm.top_radius = 0.13; shm.bottom_radius = 0.24; shm.height = 0.78; shm.radial_segments = 6
		shaft.mesh = shm; shaft.position = Vector3(0.0, 0.54, 0.0); shaft.scale = Vector3(1.12, 1.0, 0.72); shaft.material_override = body_stone
		ws.add_child(shaft)
		# Ponta piramidal esculpida
		var tip := MeshInstance3D.new()
		var tm := PrismMesh.new(); tm.size = Vector3(0.28, 0.24, 0.20)
		tip.mesh = tm; tip.position = Vector3(0.0, 1.04, 0.0); tip.material_override = cap_stone
		ws.add_child(tip)
		# Runa élfica vertical incrustada voltada para a estrada
		var rune := MeshInstance3D.new()
		rune.add_to_group("no_painterly")
		var rm := PrismMesh.new(); rm.size = Vector3(0.055, 0.26, 0.03)
		rune.mesh = rm; rune.position = Vector3(-sgn * 0.02, 0.62, 0.14); rune.material_override = rune_mat
		rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ws.add_child(rune)
		# Musgo e flores silvestres abraçando a base da pedra-guia
		_add_ground_blended_prop(ws, "res://assets/kaykit/forest/Bush_1_B_Color1.gltf", Vector3(sgn * 0.28, -0.06, -0.10), Vector3(0.56, 0.34, 0.52), sgn * 0.8, Color(0.84, 0.92, 0.78), quality, 0.0, Color(0.30, 0.52, 0.22))
		_build_wildflower_cluster(ws, Vector3(-sgn * 0.32, 0.0, 0.24), quality)


static func _build_combat_elven_watchtower(parent: Node3D, pos: Vector3, quality: int) -> void:
	# v17: Torre de Vigia Élfica em Ruínas na colina média-esquerda — silhueta de fantasia medieval-élfica harmonizada com a Cidadela e o Santuário
	var tw := Node3D.new()
	tw.name = "CombatElvenWatchtower"
	tw.position = pos
	tw.rotation.y = 0.48
	parent.add_child(tw)

	var base_m := make_painterly_mat(Color(0.54, 0.56, 0.50), quality, {"height_ao_strength": 0.32, "ground_contact_ao": 0.36})
	var wall_m := make_painterly_mat(Color(0.66, 0.64, 0.58), quality, {"fluting_strength": 0.10, "height_ao_strength": 0.24, "ground_contact_ao": 0.26})
	var trim_m := make_painterly_mat(Color(0.74, 0.70, 0.62), quality, {"height_ao_strength": 0.18})
	var roof_m := make_painterly_mat(Color(0.24, 0.30, 0.46), quality, {"specular_strength": 0.26, "height_ao_strength": 0.22})
	var gold_m := make_painterly_mat(Color(0.84, 0.67, 0.28), quality, {"metallic_sheen": 0.80})

	# Base rochosa + plinto escalonado
	var plinth := MeshInstance3D.new()
	var plm := CylinderMesh.new(); plm.top_radius = 1.65; plm.bottom_radius = 2.05; plm.height = 1.10; plm.radial_segments = 10
	plinth.mesh = plm; plinth.position = Vector3(0.0, 0.48, 0.0); plinth.material_override = base_m
	tw.add_child(plinth)

	# Corpo principal afilado da torre
	var shaft := MeshInstance3D.new()
	var shm := CylinderMesh.new(); shm.top_radius = 1.24; shm.bottom_radius = 1.56; shm.height = 4.65; shm.radial_segments = 12
	shaft.mesh = shm; shaft.position = Vector3(0.0, 3.25, 0.0); shaft.material_override = wall_m
	tw.add_child(shaft)

	# Anel de pedra + faixa dourada de transição da galeria superior
	var collar := MeshInstance3D.new()
	var clm := CylinderMesh.new(); clm.top_radius = 1.52; clm.bottom_radius = 1.32; clm.height = 0.42; clm.radial_segments = 12
	collar.mesh = clm; collar.position = Vector3(0.0, 5.65, 0.0); collar.material_override = trim_m
	tw.add_child(collar)
	var gband := MeshInstance3D.new()
	var gbm := TorusMesh.new(); gbm.inner_radius = 1.32; gbm.outer_radius = 1.44; gbm.rings = 18; gbm.ring_segments = 6
	gband.mesh = gbm; gband.position = Vector3(0.0, 5.45, 0.0); gband.material_override = gold_m
	tw.add_child(gband)

	# 5 pilares finos do mirante superior + janela iluminada por braseiro de vigia
	for pi in range(5):
		var pang := float(pi) * (TAU / 5.0) + 0.3
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.12; cm.bottom_radius = 0.14; cm.height = 1.35; cm.radial_segments = 8
		col.mesh = cm
		col.position = Vector3(cos(pang) * 1.18, 6.45, sin(pang) * 1.18)
		col.material_override = trim_m
		tw.add_child(col)

	# Telhado cônico azul-ardósia inclinado/parcialmente avariado + pináculo dourado
	var roof := MeshInstance3D.new()
	var rfm := CylinderMesh.new(); rfm.top_radius = 0.06; rfm.bottom_radius = 1.68; rfm.height = 2.65; rfm.radial_segments = 12
	roof.mesh = rfm; roof.position = Vector3(0.08, 8.25, -0.05); roof.rotation = Vector3(0.05, 0.0, -0.08); roof.material_override = roof_m
	tw.add_child(roof)
	var spire := MeshInstance3D.new()
	var spm := CylinderMesh.new(); spm.top_radius = 0.01; spm.bottom_radius = 0.07; spm.height = 0.95; spm.radial_segments = 6
	spire.mesh = spm; spire.position = Vector3(0.18, 9.85, -0.08); spire.rotation.z = -0.08; spire.material_override = gold_m
	tw.add_child(spire)

	# Farol de vigia âmbar quente brilhando suavemente no mirante superior
	var beacon := MeshInstance3D.new()
	beacon.add_to_group("no_painterly")
	var bcm := SphereMesh.new(); bcm.radius = 0.34; bcm.height = 0.56; bcm.radial_segments = 10
	beacon.mesh = bcm; beacon.position = Vector3(0.0, 6.30, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.80, 0.36, 0.92)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.64, 0.18)
	bmat.emission_energy_multiplier = 2.4
	beacon.material_override = bmat
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tw.add_child(beacon)

	# Rochas musgosas, hera escalando e ruína medieval abraçando a base da torre
	_add_ground_blended_prop(tw, "res://assets/kaykit/medieval_hexagon/building_destroyed.gltf", Vector3(2.2, -0.10, 0.9), Vector3(2.6, 2.4, 2.6), -0.7, Color(0.68, 0.66, 0.60), quality, 0.60)
	_add_ground_blended_prop(tw, "res://assets/kaykit/forest/Rock_3_E_Color1.gltf", Vector3(-1.9, -0.30, 1.3), Vector3(1.6, 1.15, 1.6), 0.5, Color(0.62, 0.66, 0.58), quality, 0.65)
	_add_ground_blended_prop(tw, "res://assets/kaykit/forest/Bush_1_E_Color1.gltf", Vector3(1.1, 2.8, 1.1), Vector3(1.1, 0.85, 0.9), 0.4, Color(0.84, 0.92, 0.78), quality, 0.0, Color(0.28, 0.52, 0.22))
	_add_ground_blended_prop(tw, "res://assets/kaykit/forest/Bush_2_D_Color1.gltf", Vector3(-1.3, -0.08, 1.8), Vector3(1.2, 0.90, 1.2), 1.3, Color(0.88, 0.92, 0.80), quality, 0.35, Color(0.78, 0.50, 0.18))


static func _build_elven_guardian_statue(parent: Node3D, pos: Vector3, quality: int) -> void:
	# v19: Santuário da Sentinela Astral Élfica — obelisco-manto elegante em mármore canelado + busto encapuzado esculpido + astrolábio dourado flutuante
	var grp := Node3D.new()
	grp.name = "ElvenGuardianStatue"
	grp.position = pos
	grp.rotation.y = -0.68
	parent.add_child(grp)

	var m_marble := StandardMaterial3D.new()
	m_marble.albedo_color = Color(0.86, 0.83, 0.77)
	m_marble.roughness = 0.66
	m_marble.metallic = 0.06
	var m_marble_dark := StandardMaterial3D.new()
	m_marble_dark.albedo_color = Color(0.68, 0.66, 0.64)
	m_marble_dark.roughness = 0.74
	var m_cloak := StandardMaterial3D.new()
	m_cloak.albedo_color = Color(0.20, 0.26, 0.34)
	m_cloak.roughness = 0.58
	m_cloak.metallic = 0.16
	var m_gold := StandardMaterial3D.new()
	m_gold.albedo_color = Color(0.90, 0.74, 0.36)
	m_gold.roughness = 0.28
	m_gold.metallic = 0.78
	var m_void_face := StandardMaterial3D.new()
	m_void_face.albedo_color = Color(0.08, 0.10, 0.16)
	m_void_face.roughness = 0.90
	var m_jade := StandardMaterial3D.new()
	m_jade.albedo_color = Color(0.46, 0.94, 0.88)
	m_jade.emission_enabled = true
	m_jade.emission = Color(0.32, 0.88, 0.84)
	m_jade.emission_energy_multiplier = 1.95
	m_jade.roughness = 0.20

	# 1. Pedestal octogonal escalonado com friso dourado
	var p1 := MeshInstance3D.new()
	var p1m := CylinderMesh.new()
	p1m.top_radius = 0.96; p1m.bottom_radius = 1.16; p1m.height = 0.34; p1m.radial_segments = 8
	p1.mesh = p1m; p1.material_override = m_marble_dark; p1.position = Vector3(0.0, 0.17, 0.0)
	grp.add_child(p1)

	var p2 := MeshInstance3D.new()
	var p2m := CylinderMesh.new()
	p2m.top_radius = 0.74; p2m.bottom_radius = 0.88; p2m.height = 0.44; p2m.radial_segments = 8
	p2.mesh = p2m; p2.material_override = m_marble; p2.position = Vector3(0.0, 0.56, 0.0)
	grp.add_child(p2)

	var trim := MeshInstance3D.new()
	var trm := TorusMesh.new()
	trm.inner_radius = 0.72; trm.outer_radius = 0.80; trm.rings = 16; trm.ring_segments = 10
	trim.mesh = trm; trim.material_override = m_gold; trim.position = Vector3(0.0, 0.78, 0.0)
	grp.add_child(trim)

	# 2. Coluna-manto élfica afunilada em mármore e ardósia azul-real (silhueta esguia e nobre, zero braços primitivos!)
	var robe := MeshInstance3D.new()
	var rbm := CylinderMesh.new()
	rbm.top_radius = 0.34; rbm.bottom_radius = 0.62; rbm.height = 1.85; rbm.radial_segments = 14
	robe.mesh = rbm; robe.material_override = m_cloak; robe.position = Vector3(0.0, 1.70, 0.0)
	grp.add_child(robe)

	# 4 nervuras douradas verticais descendo pelo manto como filigrana élfica
	for k in range(4):
		var ang := float(k) * PI * 0.5 + PI * 0.25
		var rib := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.032; rm.bottom_radius = 0.055; rm.height = 1.76; rm.radial_segments = 6
		rib.mesh = rm; rib.material_override = m_gold
		rib.position = Vector3(cos(ang) * 0.44, 1.66, sin(ang) * 0.44)
		rib.rotation.z = cos(ang) * 0.13
		rib.rotation.x = -sin(ang) * 0.13
		grp.add_child(rib)

	# Colar / manto de ombros em mármore marfim esculpido
	var mantle := MeshInstance3D.new()
	var mnm := SphereMesh.new()
	mnm.radius = 0.52; mnm.height = 0.46; mnm.radial_segments = 16; mnm.rings = 10
	mantle.mesh = mnm; mantle.material_override = m_marble
	mantle.scale = Vector3(1.18, 0.72, 0.92)
	mantle.position = Vector3(0.0, 2.58, 0.0)
	grp.add_child(mantle)

	var collar := MeshInstance3D.new()
	var clm := TorusMesh.new()
	clm.inner_radius = 0.36; clm.outer_radius = 0.44; clm.rings = 16; clm.ring_segments = 10
	collar.mesh = clm; collar.material_override = m_gold; collar.position = Vector3(0.0, 2.72, 0.0)
	grp.add_child(collar)

	# 3. Busto encapuzado elegante (capuz oval fluido + face sombreada + fenda/diadema turquesa)
	var hood := MeshInstance3D.new()
	var hdm := SphereMesh.new()
	hdm.radius = 0.34; hdm.height = 0.78; hdm.radial_segments = 16; hdm.rings = 12
	hood.mesh = hdm; hood.material_override = m_marble
	hood.scale = Vector3(0.95, 1.08, 1.08)
	hood.position = Vector3(0.0, 3.04, -0.04)
	grp.add_child(hood)

	var face := MeshInstance3D.new()
	var fcm := SphereMesh.new()
	fcm.radius = 0.21; fcm.height = 0.42; fcm.radial_segments = 12; fcm.rings = 8
	face.mesh = fcm; face.material_override = m_void_face
	face.position = Vector3(0.0, 3.00, 0.14)
	grp.add_child(face)

	var visor := MeshInstance3D.new()
	var vsm := TorusMesh.new()
	vsm.inner_radius = 0.12; vsm.outer_radius = 0.155; vsm.rings = 12; vsm.ring_segments = 8
	visor.mesh = vsm; visor.material_override = m_jade
	visor.position = Vector3(0.0, 3.06, 0.24)
	visor.rotation.x = PI * 0.5
	visor.scale = Vector3(1.15, 0.32, 0.65)
	grp.add_child(visor)

	# 4. Astrolábio dourado flutuante em 2 anéis + cristal astral luminoso (animado por VisualSceneBootstrap!)
	var astro := Node3D.new()
	astro.name = "FloatingGuardianOrb"
	astro.position = Vector3(0.0, 3.92, 0.0)
	grp.add_child(astro)

	var ring_a := MeshInstance3D.new()
	var ram := TorusMesh.new()
	ram.inner_radius = 0.42; ram.outer_radius = 0.47; ram.rings = 20; ram.ring_segments = 10
	ring_a.mesh = ram; ring_a.material_override = m_gold
	ring_a.rotation = Vector3(0.55, 0.0, 0.38)
	astro.add_child(ring_a)

	var ring_b := MeshInstance3D.new()
	var rbm2 := TorusMesh.new()
	rbm2.inner_radius = 0.30; rbm2.outer_radius = 0.34; rbm2.rings = 18; rbm2.ring_segments = 8
	ring_b.mesh = rbm2; ring_b.material_override = m_gold
	ring_b.rotation = Vector3(-0.72, 0.45, -0.52)
	astro.add_child(ring_b)

	var crystal := MeshInstance3D.new()
	var crm := SphereMesh.new()
	crm.radius = 0.16; crm.height = 0.44; crm.radial_segments = 6; crm.rings = 4
	crystal.mesh = crm; crystal.material_override = m_jade
	astro.add_child(crystal)

	if quality >= 1:
		var gl := OmniLight3D.new()
		gl.light_color = Color(0.42, 0.92, 0.88)
		gl.light_energy = 1.15 if quality >= 2 else 0.72
		gl.omni_range = 5.4
		gl.shadow_enabled = false
		gl.position = Vector3(0.0, 3.92, 0.35)
		grp.add_child(gl)

static func _build_autumn_leaf_carpets(parent: Node3D, quality: int) -> void:
	# v17: Tapetes orgânicos de folhas caídas de outono (âmbar, dourado, carmesim) sob as árvores e margens da estrada
	var grp := Node3D.new()
	grp.name = "AutumnLeafCarpets"
	parent.add_child(grp)
	var leaf_colors := [
		Color(0.70, 0.36, 0.14),
		Color(0.78, 0.56, 0.18),
		Color(0.64, 0.24, 0.15),
		Color(0.74, 0.46, 0.16),
	]
	var leaf_mats: Array[ShaderMaterial] = []
	for lc in leaf_colors:
		leaf_mats.append(make_painterly_mat(lc, quality, {"height_ao_strength": 0.05, "specular_strength": 0.08}))

	var clusters := [
		Vector3(-6.2, 0.0,  0.6), Vector3( 6.4, 0.0,  0.4),
		Vector3(-8.8, 0.0, -3.2), Vector3( 9.2, 0.0, -3.6),
		Vector3(-4.2, 0.0, -6.5), Vector3( 4.6, 0.0, -7.2),
		Vector3(-12.0, 0.0, -7.5), Vector3(12.6, 0.0, -8.8),
		Vector3(-5.0, 0.0,  3.2), Vector3( 5.2, 0.0,  3.0),
	]
	var count := 6 if quality <= 0 else clusters.size()
	for ci in range(count):
		var center: Vector3 = clusters[ci]
		var per_c := 5 if quality <= 0 else 9
		for li in range(per_c):
			var ang := float(li) * 2.399 + float(ci) * 0.7
			var rad := 0.35 + fmod(float(li * 17 + ci * 13), 10.0) * 0.16
			var leaf := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.055 + fmod(float(li + ci), 3.0) * 0.022
			lm.bottom_radius = lm.top_radius * 1.15
			lm.height = 0.012
			lm.radial_segments = 5
			leaf.mesh = lm
			leaf.position = Vector3(center.x + cos(ang) * rad, 0.012, center.z + sin(ang) * rad)
			leaf.rotation.y = ang
			leaf.scale = Vector3(1.35, 1.0, 0.72)
			leaf.material_override = leaf_mats[(ci + li) % leaf_mats.size()]
			leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grp.add_child(leaf)


static func _build_combat_whispering_stream(parent: Node3D, quality: int) -> void:
	# v17: Riacho murmurante serpenteando do lago do acampamento até a borda oeste, com pedras de travessia e juncos
	var st := Node3D.new()
	st.name = "CombatWhisperingStream"
	parent.add_child(st)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/stylized_water_pool.gdshader")
	var stone_m := make_painterly_mat(Color(0.56, 0.59, 0.53), quality, {"height_ao_strength": 0.28})

	var segs := [
		[Vector3(-9.8, 0.025, -5.2), Vector3(1.5, 1.0, 2.4),  0.45],
		[Vector3(-11.4, 0.025, -3.6), Vector3(1.3, 1.0, 2.5),  0.62],
		[Vector3(-13.2, 0.025, -1.9), Vector3(1.4, 1.0, 2.6),  0.48],
	]
	for s in segs:
		var w := MeshInstance3D.new()
		w.add_to_group("no_painterly")
		var pm := CylinderMesh.new(); pm.top_radius = 0.95; pm.bottom_radius = 0.95; pm.height = 0.02; pm.radial_segments = 14
		w.mesh = pm
		w.position = s[0]
		w.scale = s[1]
		w.rotation.y = s[2]
		w.material_override = water_mat
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.add_child(w)

	# Pedras de travessia musgosas e juncos de margem
	var stones := [Vector3(-10.1, 0.02, -4.6), Vector3(-11.2, 0.02, -3.8), Vector3(-12.3, 0.02, -2.7)]
	for idx in range(stones.size()):
		var r := MeshInstance3D.new()
		var rm := CylinderMesh.new(); rm.top_radius = 0.30; rm.bottom_radius = 0.36; rm.height = 0.12; rm.radial_segments = 7
		r.mesh = rm; r.position = stones[idx]; r.scale = Vector3(1.2, 1.0, 0.85); r.rotation.y = float(idx) * 1.1
		r.material_override = stone_m
		st.add_child(r)

	_add_ground_blended_prop(st, "res://assets/kaykit/forest/Grass_2_B_Color1.gltf", Vector3(-10.6, -0.04, -5.8), Vector3(1.2, 1.3, 1.2), 0.5, Color(0.76, 0.92, 0.68), quality, 0.0)
	_add_ground_blended_prop(st, "res://assets/kaykit/forest/Grass_2_C_Color1.gltf", Vector3(-12.6, -0.04, -3.2), Vector3(1.25, 1.35, 1.25), -0.8, Color(0.78, 0.92, 0.68), quality, 0.0)


static func _build_combat_depth_layers_and_atmosphere(parent: Node3D, quality: int) -> void:
	var grp := Node3D.new()
	grp.name = "CombatDepthLayersV17"
	parent.add_child(grp)

	# 1) Primeiro plano (bordas externas inferiores — moldura natural sem bloquear jogabilidade)
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_2_E_Color1.gltf", Vector3(-8.4, -0.08, 4.8), Vector3(1.15, 0.82, 1.15),  0.7, Color(0.84, 0.90, 0.76), quality, 0.25, Color(0.30, 0.52, 0.22))
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_2_F_Color1.gltf", Vector3( 8.6, -0.08, 4.6), Vector3(1.12, 0.80, 1.12), -0.9, Color(0.86, 0.90, 0.78), quality, 0.25, Color(0.76, 0.44, 0.16))
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Rock_3_C_Color1.gltf", Vector3(-7.6, -0.24, 5.3), Vector3(0.95, 0.65, 0.95),  1.1, Color(0.60, 0.64, 0.56), quality, 0.30)
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Rock_3_D_Color1.gltf", Vector3( 7.8, -0.24, 5.2), Vector3(0.92, 0.62, 0.92), -0.6, Color(0.62, 0.64, 0.58), quality, 0.30)

	# 2) Silhuetas de ciprestes/pinheiros em perspectiva atmosférica lavanda ao fundo (transição vale -> colinas da Cidadela)
	var haze_m := StandardMaterial3D.new()
	haze_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze_m.albedo_color = Color(0.36, 0.30, 0.40, 0.82)
	haze_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var far_trees := [
		[Vector3(-24.0, 0.0, -32.0), 1.35],
		[Vector3(-18.5, 0.0, -34.5), 1.15],
		[Vector3(-13.0, 0.0, -36.0), 1.25],
		[Vector3( 14.0, 0.0, -35.5), 1.30],
		[Vector3( 19.5, 0.0, -33.5), 1.18],
		[Vector3( 25.0, 0.0, -31.5), 1.40],
	]
	# v19: Substituídos os cones pontudos por silhuetas arredondadas de bosques crepusculares em névoa lavanda
	for ft in far_trees:
		var p: Vector3 = ft[0]
		var sc_t: float = ft[1]
		for sub in [Vector3(0.0, 1.8, 0.0), Vector3(-1.3, 1.2, 0.4), Vector3(1.4, 1.3, -0.3)]:
			var dome := MeshInstance3D.new()
			dome.add_to_group("no_painterly")
			var sm := SphereMesh.new()
			sm.radius = 2.15 * sc_t
			sm.height = 3.6 * sc_t
			sm.radial_segments = 12
			sm.rings = 8
			dome.mesh = sm
			dome.position = p + sub * sc_t
			dome.material_override = haze_m
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grp.add_child(dome)

	# 3) Névoa dourada-lavanda suave no vale distante + pólen crepuscular flutuante (capped: 18 HIGH / 10 MED / 0 LOW)
	if quality >= 1:
		var mimg := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		for my in range(24):
			for mx in range(24):
				var dx := (float(mx) / 23.0) * 2.0 - 1.0
				var dy := (float(my) / 23.0) * 2.0 - 1.0
				var ma := pow(clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0), 2.0)
				mimg.set_pixel(mx, my, Color(1.0, 0.88, 0.68, ma * 0.85))
		var mtex := ImageTexture.create_from_image(mimg)

		var pollen := CPUParticles3D.new()
		pollen.name = "CombatGoldenPollen"
		pollen.add_to_group("no_painterly")
		pollen.amount = 18 if quality >= 2 else 10
		pollen.lifetime = 5.5
		pollen.preprocess = 2.5
		pollen.position = Vector3(0.0, 2.2, -6.5)
		pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		pollen.emission_box_extents = Vector3(13.0, 2.2, 10.0)
		pollen.direction = Vector3(0.35, 0.25, 0.1)
		pollen.spread = 45.0
		pollen.gravity = Vector3(0.08, 0.02, 0.0)
		pollen.initial_velocity_min = 0.15
		pollen.initial_velocity_max = 0.42
		pollen.scale_amount_min = 0.55
		pollen.scale_amount_max = 1.15
		var pqm := QuadMesh.new(); pqm.size = Vector2(0.14, 0.14)
		var pmm := StandardMaterial3D.new()
		pmm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pmm.albedo_texture = mtex
		pmm.albedo_color = Color(1.0, 0.88, 0.54, 0.72)
		pmm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pmm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pqm.material = pmm
		pollen.mesh = pqm
		pollen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(pollen)

		# 3 véus sutis de névoa crepuscular rasante no vale ao fundo
		var mist_mat := StandardMaterial3D.new()
		mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mist_mat.albedo_texture = mtex
		mist_mat.albedo_color = Color(0.86, 0.72, 0.78, 0.16)
		mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		for mi in range(3):
			var veil := MeshInstance3D.new()
			veil.add_to_group("no_painterly")
			var vqm := QuadMesh.new(); vqm.size = Vector2(18.0, 4.2)
			veil.mesh = vqm
			veil.position = Vector3(float(mi - 1) * 12.5, 1.8, -26.5 - float(mi % 2) * 3.0)
			veil.material_override = mist_mat
			veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grp.add_child(veil)


static func _build_lobby_grand_vista_v18(parent: Node3D, quality: int) -> void:
	# v18: Profundidade monumental do Lobby além da balaustrada — viaduto élfico em arcos suaves no vale, colinas crepusculares, lanternas suspensas nos arcos, urnas florais de mármore e vegetação KayKit
	var grp := Node3D.new()
	grp.name = "LobbyGrandVistaV18"
	parent.add_child(grp)

	var haze_stone := make_painterly_mat(Color(0.58, 0.50, 0.64), quality, {"height_ao_strength": 0.14, "specular_strength": 0.10})
	var marble_m := make_painterly_mat(Color(0.86, 0.82, 0.76), quality, {"height_ao_strength": 0.24, "ground_contact_ao": 0.30})
	var gold_m := make_painterly_mat(Color(0.86, 0.68, 0.28), quality, {"metallic_sheen": 0.86, "specular_strength": 0.45})
	var glow_m := StandardMaterial3D.new()
	glow_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_m.albedo_color = Color(1.0, 0.84, 0.46, 0.95)
	glow_m.emission_enabled = true
	glow_m.emission = Color(1.0, 0.74, 0.30)
	glow_m.emission_energy_multiplier = 2.0

	# 1. Colinas suaves de fundo (KayKit medieval_hexagon mountain_A_grass) em névoa violeta-dourada
	if ResourceLoader.exists("res://assets/kaykit/medieval_hexagon/mountain_A_grass.gltf"):
		_add_ground_blended_prop(grp, "res://assets/kaykit/medieval_hexagon/mountain_A_grass.gltf", Vector3(-13.5, -3.2, -23.0), Vector3(7.5, 4.2, 6.2), 0.35, Color(0.54, 0.48, 0.62), quality, 0.0, Color(0.52, 0.46, 0.60))
		_add_ground_blended_prop(grp, "res://assets/kaykit/medieval_hexagon/mountain_A_grass.gltf", Vector3( 14.0, -3.4, -24.0), Vector3(8.2, 4.6, 6.8), -0.45, Color(0.56, 0.48, 0.60), quality, 0.0, Color(0.54, 0.46, 0.58))

	# 2. Viaduto élfico em arcos baixos no vale (abaixo da linha dos ombros do herói — céu dourado livre atrás da crista!)
	for pi in range(-3, 4):
		var px := float(pi) * 3.6
		var pier := MeshInstance3D.new()
		var pm := CylinderMesh.new(); pm.top_radius = 0.28; pm.bottom_radius = 0.46; pm.height = 4.2; pm.radial_segments = 8
		pier.mesh = pm; pier.position = Vector3(px, -1.6, -20.5); pier.material_override = haze_stone
		pier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(pier)
		if pi < 3:
			var arch := MeshInstance3D.new()
			var am := TorusMesh.new(); am.inner_radius = 1.48; am.outer_radius = 1.78; am.rings = 20; am.ring_segments = 6
			arch.mesh = am; arch.position = Vector3(px + 1.8, -0.45, -20.5); arch.rotation.x = PI * 0.5
			arch.scale = Vector3(1.0, 0.55, 0.78); arch.material_override = haze_stone
			arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grp.add_child(arch)
		if abs(pi) % 2 == 1:
			var win := MeshInstance3D.new()
			win.add_to_group("no_painterly")
			var wm := BoxMesh.new(); wm.size = Vector3(0.16, 0.36, 0.14)
			win.mesh = wm; win.position = Vector3(px, 0.12, -20.0); win.material_override = glow_m
			win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grp.add_child(win)

	# 3. Urnas esculpidas de mármore com samambaias/flores douradas + tufos KayKit inéditos na balaustrada
	for sgn in [-1.0, 1.0]:
		var urn := Node3D.new()
		urn.position = Vector3(sgn * 3.15, 0.0, -4.15)
		grp.add_child(urn)
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new(); bm.top_radius = 0.24; bm.bottom_radius = 0.32; bm.height = 0.32; bm.radial_segments = 10
		base.mesh = bm; base.position.y = 0.16; base.material_override = marble_m
		urn.add_child(base)
		var bowl := MeshInstance3D.new()
		var bwm := CylinderMesh.new(); bwm.top_radius = 0.40; bwm.bottom_radius = 0.20; bwm.height = 0.46; bwm.radial_segments = 10
		bowl.mesh = bwm; bowl.position.y = 0.52; bowl.material_override = marble_m
		urn.add_child(bowl)
		var lip := MeshInstance3D.new()
		var lpm := TorusMesh.new(); lpm.inner_radius = 0.35; lpm.outer_radius = 0.43; lpm.rings = 16; lpm.ring_segments = 6
		lip.mesh = lpm; lip.position.y = 0.74; lip.material_override = gold_m
		urn.add_child(lip)
		_add_ground_blended_prop(urn, "res://assets/kaykit/forest/Bush_1_C_Color1.gltf", Vector3(0.0, 0.66, 0.0), Vector3(0.46, 0.38, 0.46), sgn * 0.8, Color(0.92, 0.90, 0.78), quality, 0.0, Color(0.84, 0.54, 0.20))
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Grass_1_B_Color1.gltf", Vector3(sgn * 3.75, -0.02, -3.95), Vector3(0.75, 0.68, 0.75), sgn * 0.4, Color(0.84, 0.92, 0.76), quality, 0.0, Color(0.36, 0.56, 0.26))

	# 4. Lanternas douradas suspensas sob os arcos superiores do santuário
	for lx in [-1.55, 1.55]:
		var hang := Node3D.new()
		hang.position = Vector3(lx, 4.18, -3.75)
		grp.add_child(hang)
		var chain := MeshInstance3D.new()
		var chm := CylinderMesh.new(); chm.top_radius = 0.022; chm.bottom_radius = 0.022; chm.height = 0.68; chm.radial_segments = 6
		chain.mesh = chm; chain.position.y = 0.34; chain.material_override = gold_m
		hang.add_child(chain)
		var cap := MeshInstance3D.new()
		var cpm := CylinderMesh.new(); cpm.top_radius = 0.04; cpm.bottom_radius = 0.22; cpm.height = 0.16; cpm.radial_segments = 8
		cap.mesh = cpm; cap.position.y = 0.02; cap.material_override = gold_m
		hang.add_child(cap)
		var bulb := MeshInstance3D.new()
		bulb.add_to_group("no_painterly")
		var blm := SphereMesh.new(); blm.radius = 0.13; blm.height = 0.26; blm.radial_segments = 10; blm.rings = 6
		bulb.mesh = blm; bulb.position.y = -0.14; bulb.material_override = glow_m
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hang.add_child(bulb)

	# 4b. Árvore outonal carmesim-ouro no horizonte médio-esquerdo para equilibrar a moldura do santuário
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Tree_1_C_Color1.gltf", Vector3(-11.8, -1.6, -13.5), Vector3(1.55, 1.55, 1.55), 1.4, Color(0.92, 0.88, 0.80), quality, 0.0, Color(0.76, 0.34, 0.20))

	# 4c. Partículas suaves de pétalas/fagulhas douradas subindo suavemente perto dos braseiros (MEDIUM/HIGH, cap=10)
	if quality >= 1:
		var motes := CPUParticles3D.new()
		motes.name = "LobbyBrazierMotesV18"
		motes.amount = 6 if quality == 1 else 10
		motes.lifetime = 3.6
		motes.preprocess = 1.8
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(4.2, 0.4, 2.2)
		motes.direction = Vector3(0.0, 1.0, 0.0)
		motes.spread = 22.0
		motes.gravity = Vector3(0.0, 0.12, 0.0)
		motes.initial_velocity_min = 0.22
		motes.initial_velocity_max = 0.48
		motes.scale_amount_min = 0.04
		motes.scale_amount_max = 0.08
		var sm_m := SphereMesh.new(); sm_m.radius = 0.032; sm_m.height = 0.064; sm_m.radial_segments = 6; sm_m.rings = 4
		var pm_m := StandardMaterial3D.new()
		pm_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pm_m.albedo_color = Color(1.0, 0.84, 0.42, 0.72)
		sm_m.material = pm_m
		motes.mesh = sm_m
		motes.position = Vector3(0.0, 0.65, -0.4)
		grp.add_child(motes)

	# 5. Véu de névoa dourada crepuscular no vale (MEDIUM/HIGH)
	if quality >= 1:
		var mist_m := StandardMaterial3D.new()
		mist_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist_m.albedo_color = Color(0.95, 0.78, 0.60, 0.13)
		mist_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var mist := MeshInstance3D.new()
		mist.add_to_group("no_painterly")
		var qm := QuadMesh.new(); qm.size = Vector2(28.0, 4.6)
		mist.mesh = qm; mist.position = Vector3(0.0, 0.6, -14.5); mist.material_override = mist_m
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(mist)


static func _build_combat_kaykit_expansion_v18(parent: Node3D, quality: int) -> void:
	# v18: Expansão orgânica de props KayKit inéditos no Combate (dungeon + forest + medieval_hexagon) — arco em ruínas, posto de suprimentos, afloramentos rochosos, samambaias e colinas distantes
	var grp := Node3D.new()
	grp.name = "CombatKayKitExpansionV18"
	parent.add_child(grp)

	# 1. Ruína em arco élfico semi-enterrada na encosta esquerda (wall_arched + wall_broken + pillar_decorated + arbustos)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/wall_arched.glb",      Vector3(-13.2, -0.26, -13.6), Vector3(0.86, 0.86, 0.86),  0.48, Color(0.96, 0.90, 0.80), quality, 0.45)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/wall_broken.glb",      Vector3(-15.4, -0.28, -11.6), Vector3(0.84, 0.78, 0.84),  0.76, Color(0.94, 0.88, 0.78), quality, 0.42)
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_4_B_Color1.gltf",  Vector3(-13.0, -0.06, -12.4), Vector3(1.10, 0.88, 1.10),  0.30, Color(0.92, 0.92, 0.82), quality, 0.0, Color(0.80, 0.44, 0.18))
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_1_C_Color1.gltf",  Vector3(-13.1,  1.22, -13.4), Vector3(1.15, 0.62, 1.05),  0.55, Color(0.90, 0.94, 0.80), quality, 0.0, Color(0.36, 0.56, 0.24))
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_4_A_Color1.gltf",  Vector3(-14.8,  0.96, -11.7), Vector3(0.95, 0.58, 0.92), -0.45, Color(0.92, 0.90, 0.80), quality, 0.0, Color(0.82, 0.52, 0.20))
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/pillar_decorated.glb", Vector3(-10.4, -0.10, -14.6), Vector3(0.84, 0.92, 0.84),  0.22, Color(0.88, 0.84, 0.76), quality, 0.38)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/rubble_large.glb",     Vector3(-13.8, -0.18, -11.8), Vector3(0.78, 0.64, 0.78), -0.60, Color(0.76, 0.76, 0.70), quality, 0.35)

	# 2. Posto de suprimentos ampliado perto da tenda (crate_A_big + box_small + torch_mounted)
	_add_ground_blended_prop(grp, "res://assets/kaykit/medieval_hexagon/crate_A_big.gltf", Vector3(-7.9, -0.06, -9.8), Vector3(0.82, 0.82, 0.82),  0.42, Color(0.86, 0.76, 0.62), quality, 0.32)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/box_small.glb",             Vector3(-6.8, -0.04, -9.2), Vector3(0.68, 0.68, 0.68), -0.35, Color(0.84, 0.74, 0.60), quality, 0.24)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/torch.glb",                 Vector3(-6.1,  0.00, -8.5), Vector3(0.85, 0.95, 0.85),  0.15, Color(0.86, 0.78, 0.66), quality, 0.20)

	# 3. Afloramentos rochosos naturais e vegetação rasteira inédita nas margens do riacho e estrada
	var rocks := [
		["res://assets/kaykit/medieval_hexagon/rock_single_A.gltf", Vector3(-9.8, -0.14, -4.6), Vector3(1.15, 0.85, 1.05),  0.4, Color(0.74, 0.78, 0.72)],
		["res://assets/kaykit/medieval_hexagon/rock_single_C.gltf", Vector3(15.2, -0.18, -9.8), Vector3(1.18, 0.86, 1.10), -0.7, Color(0.78, 0.80, 0.72)],
		["res://assets/kaykit/forest/Rock_1_D_Color1.gltf",         Vector3(-7.4, -0.12, -1.8), Vector3(0.88, 0.68, 0.86),  1.1, Color(0.78, 0.80, 0.72)],
		["res://assets/kaykit/forest/Rock_1_E_Color1.gltf",         Vector3( 8.2, -0.12, -2.4), Vector3(0.92, 0.72, 0.88), -0.9, Color(0.78, 0.80, 0.72)],
		["res://assets/kaykit/forest/Rock_1_G_Color1.gltf",         Vector3(13.8, -0.14, -8.4), Vector3(1.08, 0.82, 1.02),  0.6, Color(0.76, 0.78, 0.70)],
	]
	for r in rocks:
		_add_ground_blended_prop(grp, r[0], r[1], r[2], r[3], r[4], quality, 0.25)

	# 4. Arbustos e gramíneas inéditas (Bush_1_C/D, Bush_4_A/B, Grass_1_B/C, Grass_2_C) — zero visual caixote!
	var flora := [
		["res://assets/kaykit/forest/Bush_1_C_Color1.gltf", Vector3(-11.4, -0.06, -12.4), Vector3(0.95, 0.72, 0.95),  0.5, Color(0.82, 0.46, 0.18)],
		["res://assets/kaykit/forest/Bush_1_D_Color1.gltf", Vector3( 12.2, -0.06, -10.8), Vector3(0.98, 0.76, 0.94), -0.8, Color(0.78, 0.56, 0.20)],
		["res://assets/kaykit/forest/Bush_4_A_Color1.gltf", Vector3(-8.6,  -0.06,  -6.4), Vector3(0.88, 0.68, 0.88),  1.3, Color(0.38, 0.54, 0.24)],
		["res://assets/kaykit/forest/Bush_4_B_Color1.gltf", Vector3( 9.4,  -0.06,  -6.8), Vector3(0.90, 0.70, 0.90), -1.1, Color(0.72, 0.30, 0.18)],
		["res://assets/kaykit/forest/Grass_1_B_Color1.gltf", Vector3(-5.6, -0.02,  -3.2), Vector3(0.90, 0.78, 0.90),  0.3, Color(0.46, 0.62, 0.26)],
		["res://assets/kaykit/forest/Grass_1_C_Color1.gltf", Vector3( 5.8, -0.02,  -4.6), Vector3(0.92, 0.80, 0.92), -0.6, Color(0.56, 0.64, 0.24)],
		["res://assets/kaykit/forest/Grass_2_C_Color1.gltf", Vector3(-6.2, -0.02,  -7.4), Vector3(0.88, 0.74, 0.88),  0.9, Color(0.68, 0.56, 0.22)],
		["res://assets/kaykit/forest/Grass_2_C_Color1.gltf", Vector3( 7.6, -0.02,  -8.2), Vector3(0.86, 0.72, 0.86), -0.4, Color(0.52, 0.60, 0.26)],
	]
	for fl in flora:
		_add_ground_blended_prop(grp, fl[0], fl[1], fl[2], fl[3], Color(0.90, 0.92, 0.82), quality, 0.0, fl[4])

	# 5. Colinas distantes suaves flanqueando o horizonte da cidadela (parallax de profundidade)
	if quality >= 1 and ResourceLoader.exists("res://assets/kaykit/medieval_hexagon/mountain_A_grass.gltf"):
		_add_ground_blended_prop(grp, "res://assets/kaykit/medieval_hexagon/mountain_A_grass.gltf", Vector3(-28.0, -2.6, -42.0), Vector3(13.5, 6.4, 10.5),  0.25, Color(0.50, 0.44, 0.56), quality, 0.0, Color(0.48, 0.42, 0.54))
		_add_ground_blended_prop(grp, "res://assets/kaykit/medieval_hexagon/mountain_A_grass.gltf", Vector3( 29.0, -2.8, -44.0), Vector3(14.0, 6.8, 11.0), -0.35, Color(0.52, 0.44, 0.56), quality, 0.0, Color(0.50, 0.42, 0.54))


static func _build_combat_twilight_rays_and_road_markers_v18(parent: Node3D, quality: int) -> void:
	# v18: Marcos luminosos distantes ao longo da estrada até a cidadela + vaga-lumes esféricos suaves no riacho e estátua
	var grp := Node3D.new()
	grp.name = "CombatAtmosphereV18"
	parent.add_child(grp)

	var stone_m := make_painterly_mat(Color(0.70, 0.66, 0.60), quality, {"height_ao_strength": 0.24})
	var glow_m := StandardMaterial3D.new()
	glow_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_m.albedo_color = Color(1.0, 0.84, 0.42, 0.96)
	glow_m.emission_enabled = true
	glow_m.emission = Color(1.0, 0.72, 0.26)
	glow_m.emission_energy_multiplier = 2.0

	# 1. Marcos de pedra com lanterna âmbar guiando o olhar pela estrada sinuosa até a Cidadela
	var markers := [
		Vector3(-2.6, 0.0, -17.5),
		Vector3( 2.8, 0.0, -22.8),
		Vector3(-2.2, 0.0, -28.5),
	]
	for mp in markers:
		var post := Node3D.new()
		post.position = mp
		grp.add_child(post)
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.14; cm.bottom_radius = 0.22; cm.height = 1.15; cm.radial_segments = 6
		col.mesh = cm; col.position.y = 0.56; col.material_override = stone_m
		post.add_child(col)
		var orb := MeshInstance3D.new()
		orb.add_to_group("no_painterly")
		var om := SphereMesh.new(); om.radius = 0.11; om.height = 0.22; om.radial_segments = 8; om.rings = 4
		orb.mesh = om; orb.position.y = 1.24; orb.material_override = glow_m
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		post.add_child(orb)

	# 2. Vaga-lumes esféricos crepusculares sobre o Riacho Sussurrante e a Estátua Guardiã (MEDIUM/HIGH, cap=12, zero quads!)
	if quality >= 1:
		var ff := CPUParticles3D.new()
		ff.name = "StreamFirefliesV18"
		ff.amount = 8 if quality == 1 else 12
		ff.lifetime = 4.2
		ff.preprocess = 2.0
		ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ff.emission_box_extents = Vector3(9.5, 1.0, 5.5)
		ff.direction = Vector3(0.0, 1.0, 0.0)
		ff.spread = 80.0
		ff.gravity = Vector3(0.0, 0.04, 0.0)
		ff.initial_velocity_min = 0.08
		ff.initial_velocity_max = 0.20
		ff.scale_amount_min = 0.85
		ff.scale_amount_max = 1.35
		var fs := SphereMesh.new(); fs.radius = 0.036; fs.height = 0.072; fs.radial_segments = 6; fs.rings = 4
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.albedo_color = Color(0.78, 0.98, 0.72, 0.76)
		fs.material = fm
		ff.mesh = fs
		ff.position = Vector3(0.0, 1.1, -6.5)
		grp.add_child(ff)


static func _build_lobby_airy_pennants_v19(parent: Node3D, _quality: int) -> void:
	var grp := Node3D.new()
	grp.name = "LobbyAiryPennantsV19"
	parent.add_child(grp)
	var m_gold := StandardMaterial3D.new()
	m_gold.albedo_color = Color(0.88, 0.72, 0.36)
	m_gold.metallic = 0.72
	m_gold.roughness = 0.28
	var m_silk := StandardMaterial3D.new()
	m_silk.albedo_color = Color(0.22, 0.34, 0.62, 0.58)
	m_silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_silk.roughness = 0.65
	m_silk.emission_enabled = true
	m_silk.emission = Color(0.32, 0.46, 0.78)
	m_silk.emission_energy_multiplier = 0.22
	var m_orb := StandardMaterial3D.new()
	m_orb.albedo_color = Color(1.0, 0.88, 0.54)
	m_orb.emission_enabled = true
	m_orb.emission = Color(1.0, 0.82, 0.42)
	m_orb.emission_energy_multiplier = 1.15
	for sx in [-1.0, 1.0]:
		var base_pos := Vector3(sx * 4.95, 0.0, -4.25)
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.022
		pm.bottom_radius = 0.036
		pm.height = 2.65
		pm.radial_segments = 8
		pole.mesh = pm
		pole.material_override = m_gold
		pole.position = base_pos + Vector3(0.0, 1.32, 0.0)
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(pole)
		var finial := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.075
		fm.height = 0.16
		finial.mesh = fm
		finial.material_override = m_orb
		finial.position = base_pos + Vector3(0.0, 2.70, 0.0)
		finial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(finial)
		var silk := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.36, 1.18)
		silk.mesh = qm
		silk.material_override = m_silk
		silk.position = base_pos + Vector3(-sx * 0.18, 1.98, 0.06)
		silk.rotation.y = sx * -0.28
		silk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(silk)


static func _add_clustered_autumn_tree_v19(parent: Node3D, pos: Vector3, scale_f: float, rng: RandomNumberGenerator, main_tint: Color, accent_tint: Color, quality: int, style_idx: int) -> void:
	# v19: Árvore outonal de copa volumosa em cachos sobrepostos (elimina copas achatadas "cogumelo" e cones "pagode"!)
	var grp := Node3D.new()
	grp.name = "ClusteredAutumnTreeV19"
	grp.position = pos
	grp.rotation.y = rng.randf_range(0.0, TAU)
	grp.rotation.x = rng.randf_range(-0.032, 0.032)
	grp.rotation.z = rng.randf_range(-0.032, 0.032)
	parent.add_child(grp)

	var trunk_pool := [
		"res://assets/kaykit/forest/Tree_Bare_1_A_Color1.gltf",
		"res://assets/kaykit/forest/Tree_Bare_2_A_Color1.gltf",
		"res://assets/kaykit/forest/Tree_Bare_2_B_Color1.gltf",
		"res://assets/kaykit/forest/Tree_1_B_Color1.gltf",
	]
	var puff_pool := [
		"res://assets/kaykit/forest/Bush_1_C_Color1.gltf",
		"res://assets/kaykit/forest/Bush_4_A_Color1.gltf",
		"res://assets/kaykit/forest/Bush_4_B_Color1.gltf",
		"res://assets/kaykit/forest/Bush_1_D_Color1.gltf",
		"res://assets/kaykit/forest/Bush_3_C_Color1.gltf",
	]

	var trunk_path: String = trunk_pool[style_idx % trunk_pool.size()]
	var h_mult := rng.randf_range(0.95, 1.18)
	var is_bare := "Bare" in trunk_path
	_add_ground_blended_prop(grp, trunk_path, Vector3.ZERO, Vector3(scale_f, scale_f * h_mult, scale_f), 0.0, Color(0.96, 0.93, 0.88), quality, scale_f * 0.90, Color(-1, -1, -1) if is_bare else main_tint, is_bare)

	# 3 a 5 cachos volumosos irregulares formando uma copa arredondada e orgânica de floresta outonal
	var puff_count := 3 if quality == 0 else (4 if quality == 1 else 5)
	var base_y := (2.25 if is_bare else 2.55) * scale_f * h_mult
	var offsets := [
		Vector3( 0.00,  0.58,  0.00),
		Vector3( 0.82,  0.08,  0.42),
		Vector3(-0.78,  0.14,  0.36),
		Vector3( 0.16,  0.18, -0.80),
		Vector3(-0.34,  0.66, -0.32),
	]
	for i in range(puff_count):
		var off: Vector3 = offsets[i] * scale_f
		var p_sc := scale_f * rng.randf_range(1.18, 1.56) * (1.12 if i == 0 else 0.94)
		var p_tint := main_tint if (i % 2 == 0) else main_tint.lerp(accent_tint, 0.55)
		if i == 0 or i == 4:
			p_tint = p_tint.lerp(Color(0.95, 0.72, 0.26), 0.24)
		var pp: String = puff_pool[(style_idx + i) % puff_pool.size()]
		var puff := _add_ground_blended_prop(grp, pp, Vector3(off.x, base_y + off.y - 0.16 * scale_f, off.z), Vector3(p_sc * 0.94, p_sc * rng.randf_range(1.14, 1.44), p_sc * 0.94), rng.randf_range(0.0, TAU), Color(0.98, 0.95, 0.90), quality, 0.0, p_tint)
		if puff != null:
			puff.rotation.x = rng.randf_range(-0.22, 0.22)
			puff.rotation.z = rng.randf_range(-0.22, 0.22)


static func _build_combat_floating_arcane_monoliths_v19(parent: Node3D, quality: int) -> void:
	# v19: Ilhotas/monólitos arcanos flutuando no horizonte sob a Fenda Dimensional
	var grp := Node3D.new()
	grp.name = "FloatingArcaneMonolithsV19"
	parent.add_child(grp)

	var m_stone := StandardMaterial3D.new()
	m_stone.albedo_color = Color(0.32, 0.27, 0.44)
	m_stone.roughness = 0.88
	m_stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var m_gold_rune := StandardMaterial3D.new()
	m_gold_rune.albedo_color = Color(0.96, 0.78, 0.36)
	m_gold_rune.emission_enabled = true
	m_gold_rune.emission = Color(0.96, 0.74, 0.30)
	m_gold_rune.emission_energy_multiplier = 1.25
	m_gold_rune.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var specs := [
		{"pos": Vector3( 11.5, 13.8, -56.0), "r": 1.45, "h": 4.2, "rot": 0.25},
		{"pos": Vector3( 17.8, 16.4, -62.0), "r": 0.95, "h": 3.0, "rot": -0.32},
		{"pos": Vector3(  6.2, 17.2, -66.0), "r": 0.72, "h": 2.4, "rot": 0.44},
		{"pos": Vector3(-16.5, 14.5, -60.0), "r": 1.05, "h": 3.1, "rot": -0.22},
	]
	var max_m := 2 if quality == 0 else specs.size()
	for i in range(max_m):
		var sp: Dictionary = specs[i]
		var shard := Node3D.new()
		shard.name = "FloatingArcaneShard_" + str(i)
		shard.position = sp["pos"] as Vector3
		grp.add_child(shard)

		var bot := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = float(sp["r"]); bm.bottom_radius = 0.08; bm.height = float(sp["h"]); bm.radial_segments = 6
		bot.mesh = bm; bot.material_override = m_stone
		bot.rotation.z = float(sp["rot"]) * 0.25
		bot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.add_child(bot)

		var top := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.05; tm.bottom_radius = float(sp["r"]) * 0.88; tm.height = float(sp["h"]) * 0.55; tm.radial_segments = 6
		top.mesh = tm; top.material_override = m_stone
		top.position = Vector3(0.0, float(sp["h"]) * 0.72, 0.0)
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.add_child(top)

		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = float(sp["r"]) * 1.15; rm.outer_radius = float(sp["r"]) * 1.28; rm.rings = 14; rm.ring_segments = 6
		ring.mesh = rm; ring.material_override = m_gold_rune
		ring.position = Vector3(0.0, float(sp["h"]) * 0.42, 0.0)
		ring.rotation = Vector3(0.32, 0.0, float(sp["rot"]))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.add_child(ring)

static func _build_combat_road_details_v19(parent: Node3D, quality: int) -> void:
	# v19: Meios-fios antigos de mármore desgastado + acúmulos de folhas outonais ao longo da estrada curva
	var grp := Node3D.new()
	grp.name = "CombatRoadDetailsV19"
	parent.add_child(grp)

	var m_curb_a := StandardMaterial3D.new()
	m_curb_a.albedo_color = Color(0.74, 0.71, 0.65)
	m_curb_a.roughness = 0.82
	var m_curb_b := StandardMaterial3D.new()
	m_curb_b.albedo_color = Color(0.62, 0.64, 0.56)
	m_curb_b.roughness = 0.86

	var rng := RandomNumberGenerator.new()
	rng.seed = 1940
	var step_z := 3.2 if quality == 0 else 2.2
	var z := -5.4
	while z >= -26.0:
		var cx := -sin(z * 0.10) * 1.9
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.22:
				continue
			var curb := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(rng.randf_range(0.32, 0.52), rng.randf_range(0.14, 0.22), rng.randf_range(0.68, 1.05))
			curb.mesh = bm
			curb.material_override = m_curb_a if rng.randf() > 0.38 else m_curb_b
			curb.position = Vector3(cx + side * rng.randf_range(1.65, 2.02), rng.randf_range(0.01, 0.045), z + rng.randf_range(-0.35, 0.35))
			curb.rotation = Vector3(rng.randf_range(-0.08, 0.08), -cos(z * 0.10) * 0.18 + rng.randf_range(-0.18, 0.18), rng.randf_range(-0.08, 0.08))
			curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grp.add_child(curb)
		z -= step_z

	# Acúmulos de folhas outonais douradas/carmesins encostados nos meios-fios (MEDIUM/HIGH)
	if quality >= 1:
		var leaf_cols := [Color(0.86, 0.62, 0.20), Color(0.76, 0.34, 0.16), Color(0.92, 0.74, 0.28)]
		var leaf_mats: Array[StandardMaterial3D] = []
		for lc in leaf_cols:
			var lm := StandardMaterial3D.new()
			lm.albedo_color = lc
			lm.roughness = 0.78
			lm.cull_mode = BaseMaterial3D.CULL_DISABLED
			leaf_mats.append(lm)
		var drift_cnt := 22 if quality == 1 else 36
		for i in range(drift_cnt):
			var lz := rng.randf_range(-22.0, 5.2)
			var lcx := -sin(lz * 0.10) * 1.9
			var lside := -1.0 if (i % 2 == 0) else 1.0
			var dist_off := rng.randf_range(1.45, 2.55) if lz < -4.2 else rng.randf_range(3.6, 5.2)
			var lf := MeshInstance3D.new()
			var qm := QuadMesh.new()
			var sz := rng.randf_range(0.14, 0.28)
			qm.size = Vector2(sz, sz * 0.68)
			lf.mesh = qm
			lf.material_override = leaf_mats[i % leaf_mats.size()]
			lf.position = Vector3(lcx + lside * dist_off, 0.024, lz)
			lf.rotation = Vector3(-PI * 0.5, rng.randf_range(0.0, TAU), 0.0)
			lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			grp.add_child(lf)


static func _build_combat_midground_kaykit_v19(parent: Node3D, quality: int) -> void:
	# v19: Integração orgânica de 20+ props KayKit inéditos (muros rachados, colunas, pilares, escombros, tochas, caixas, rochas e flora outonal)
	var grp := Node3D.new()
	grp.name = "CombatMidgroundKayKitV19"
	parent.add_child(grp)

	# 1) Pórtico / Parapeito Élfico em Ruínas no midground direito (atrás do Santuário, emoldurando a estrada)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/wall_cracked.glb",    Vector3( 11.8, -0.24, -17.5), Vector3(0.82, 0.78, 0.82), -0.52, Color(0.92, 0.88, 0.80), quality, 0.42)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/wall_pillar.glb",     Vector3(  9.4, -0.22, -16.8), Vector3(0.82, 0.86, 0.82), -0.45, Color(0.94, 0.90, 0.82), quality, 0.38)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/column.glb",          Vector3( 13.6, -0.18, -15.2), Vector3(0.85, 0.92, 0.85),  0.22, Color(0.93, 0.90, 0.82), quality, 0.36)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/rubble_half.glb",     Vector3( 10.6, -0.16, -16.0), Vector3(0.90, 0.78, 0.90),  0.85, Color(0.86, 0.84, 0.76), quality, 0.30)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/torch_mounted.glb",   Vector3(  9.4,  1.45, -16.4), Vector3(0.72, 0.72, 0.72), -0.45, Color(0.96, 0.88, 0.76), quality, 0.0)
	# Flora outonal envolvendo a ruína direita para leitura 100% orgânica
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_1_F_Color1.gltf", Vector3( 11.4,  1.05, -17.3), Vector3(1.10, 0.65, 1.02),  0.40, Color(0.90, 0.94, 0.80), quality, 0.0, Color(0.38, 0.56, 0.24))
	_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_4_F_Color1.gltf", Vector3( 10.2, -0.06, -15.4), Vector3(1.05, 0.82, 1.05), -0.60, Color(0.92, 0.90, 0.80), quality, 0.25, Color(0.82, 0.46, 0.18))

	# 2) Fortificação baixa & suprimentos extras à esquerda (perto do acampamento)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/wall_half.glb",            Vector3(-10.8, -0.20, -15.6), Vector3(0.78, 0.72, 0.78),  0.38, Color(0.90, 0.86, 0.78), quality, 0.36)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/wall_endcap.glb",          Vector3( -8.6, -0.20, -16.4), Vector3(0.78, 0.76, 0.78),  0.38, Color(0.92, 0.88, 0.80), quality, 0.34)
	_add_ground_blended_prop(grp, "res://assets/kaykit/dungeon/box_large.glb",            Vector3( -8.8, -0.04,  -8.4), Vector3(0.56, 0.56, 0.56),  0.52, Color(0.88, 0.82, 0.74), quality, 0.30)
	_add_ground_blended_prop(grp, "res://assets/kaykit/medieval_hexagon/wall_straight.gltf", Vector3(-16.2, -0.35, -18.8), Vector3(1.25, 1.15, 1.25), 0.32, Color(0.86, 0.82, 0.78), quality, 0.40)

	# 3) Rochas, arbustos e gramíneas inéditas enriquecendo as margens e o plano médio
	if quality >= 1:
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Rock_2_C_Color1.gltf",   Vector3( -9.8, -0.22,  -4.2), Vector3(1.15, 0.82, 1.15),  0.70, Color(0.84, 0.86, 0.80), quality, 0.34)
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Rock_2_D_Color1.gltf",   Vector3( 10.2, -0.24,  -2.8), Vector3(1.10, 0.78, 1.10), -0.90, Color(0.84, 0.86, 0.80), quality, 0.34)
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Rock_3_F_Color1.gltf",   Vector3( -6.8, -0.18, -14.2), Vector3(0.95, 0.74, 0.95),  1.40, Color(0.80, 0.82, 0.78), quality, 0.28)
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Rock_3_G_Color1.gltf",   Vector3(  7.2, -0.18, -13.8), Vector3(0.98, 0.72, 0.98), -1.20, Color(0.80, 0.82, 0.78), quality, 0.28)
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_1_G_Color1.gltf",   Vector3( -7.4, -0.06, -12.6), Vector3(0.95, 0.76, 0.95),  0.55, Color(0.92, 0.94, 0.82), quality, 0.22, Color(0.76, 0.42, 0.18))
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_2_C_Color1.gltf",   Vector3(  8.2, -0.06, -12.4), Vector3(0.92, 0.74, 0.92), -0.45, Color(0.90, 0.94, 0.82), quality, 0.22, Color(0.42, 0.56, 0.24))
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Bush_3_B_Color1.gltf",   Vector3( 15.2, -0.08,  -3.6), Vector3(1.12, 0.86, 1.12),  1.15, Color(0.92, 0.92, 0.80), quality, 0.28, Color(0.84, 0.56, 0.20))
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Grass_1_D_Color1.gltf",  Vector3( -5.4, -0.02,  -7.8), Vector3(1.15, 1.05, 1.15),  0.30, Color(0.88, 0.94, 0.78), quality, 0.0)
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Grass_2_D_Color1.gltf",  Vector3(  5.6, -0.02,  -8.6), Vector3(1.15, 1.05, 1.15), -0.60, Color(0.88, 0.94, 0.78), quality, 0.0)
		_add_ground_blended_prop(grp, "res://assets/kaykit/forest/Tree_Bare_1_B_Color1.gltf", Vector3( 17.8, -0.14, -18.5), Vector3(1.35, 1.35, 1.35), 1.10, Color(0.56, 0.48, 0.44), quality, 0.70, Color(-1, -1, -1), true)


static func _build_soft_light_shafts_v19(parent: Node3D, quality: int, is_lobby: bool) -> void:
	# v19: Feixes de luz crepusculares volumétricos suaves (shader gaussiano sem borda dura; apenas HIGH)
	if quality < 2:
		return
	if not ResourceLoader.exists("res://shaders/soft_light_shaft.gdshader"):
		return
	var grp := Node3D.new()
	grp.name = "SoftLightShaftsV19"
	grp.add_to_group("no_painterly")
	parent.add_child(grp)

	var sh := load("res://shaders/soft_light_shaft.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("shaft_color", Color(1.0, 0.80, 0.44) if not is_lobby else Color(1.0, 0.86, 0.58))
	mat.set_shader_parameter("shaft_opacity", 0.115 if not is_lobby else 0.085)

	var specs := []
	if is_lobby:
		specs = [
			{"pos": Vector3(-2.4, 3.2, -1.8), "sz": Vector2(2.6, 7.2), "rot": Vector3(0.0,  0.18, -0.34)},
			{"pos": Vector3( 2.4, 3.2, -1.8), "sz": Vector2(2.6, 7.2), "rot": Vector3(0.0, -0.18,  0.34)},
		]
	else:
		specs = [
			{"pos": Vector3( 6.5, 6.2, -12.5), "sz": Vector2(5.2, 14.5), "rot": Vector3(0.0, -0.12, -0.38)},
			{"pos": Vector3(-2.0, 6.8, -18.0), "sz": Vector2(6.0, 15.5), "rot": Vector3(0.0,  0.05, -0.36)},
			{"pos": Vector3(11.5, 5.4,  -6.5), "sz": Vector2(4.2, 12.0), "rot": Vector3(0.0, -0.22, -0.40)},
		]
	for sp in specs:
		var m := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = sp["sz"] as Vector2
		m.mesh = qm
		m.material_override = mat
		m.position = sp["pos"] as Vector3
		m.rotation = sp["rot"] as Vector3
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grp.add_child(m)
