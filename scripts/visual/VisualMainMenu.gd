class_name VisualMainMenu
extends Node

# ============================================================================
# Último Refúgio 3D — Menu Principal Cinematográfico Painterly (v21)
# - Composição 3D completa: mirante de pedra, estrada dourada para a Cidadela,
#   colinas, árvores outonais, arbustos, lanternas luminosas, névoa e Fenda Dourada.
# - Continuar / Novo Jogo (com confirmação), Opções em 3 abas (Gráficos, Áudio,
#   Controles), Créditos com rolagem animada e Sair.
# ============================================================================

const _UITheme := preload("res://scripts/visual/VisualUITheme.gd")
const _Scenery := preload("res://scripts/visual/VisualSceneryBuilder.gd")
const _Ornaments := preload("res://scripts/visual/VisualUIOrnaments.gd")
const _Sfx := preload("res://scripts/visual/VisualUISound.gd")

var _cam: Camera3D = null
var _cam_time: float = 0.0
var _modal_root: Control = null
var _options_panel: PanelContainer = null
var _credits_panel: PanelContainer = null
var _confirm_new_panel: PanelContainer = null
var _credits_scroll: ScrollContainer = null
var _credits_scrolling: bool = false
var _options_tab: String = "graficos"
var _options_tab_btns: Dictionary = {}
var _options_tab_bodies: Dictionary = {}
var _quality_btns: Array[Button] = []


static func attach_to(menu_scene: Node) -> Node:
	if menu_scene == null or menu_scene.has_node("VisualMainMenuController"):
		return null
	var sc: Script = load("res://scripts/visual/VisualMainMenu.gd") as Script
	var ctrl: Node = sc.new()
	ctrl.name = "VisualMainMenuController"
	menu_scene.add_child(ctrl)
	ctrl.call_deferred("_build", menu_scene)
	return ctrl


func _build(menu_scene: Node) -> void:
	if not is_instance_valid(menu_scene):
		return

	# Oculta o layout cru original sem destruir nós de gameplay
	for ch in menu_scene.get_children():
		if ch == self:
			continue
		if ch is CanvasItem:
			(ch as CanvasItem).visible = false

	var layer := CanvasLayer.new()
	layer.name = "VisualMainMenuLayer"
	layer.layer = 10
	menu_scene.add_child(layer)

	var root := Control.new()
	root.name = "MainMenuRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = _UITheme.get_or_build_theme()
	layer.add_child(root)

	# 1. Fundo 3D Painterly completo (SubViewport com mirante, estrada, colinas, lanternas, Cidadela e Fenda Dourada)
	var svc := SubViewportContainer.new()
	svc.name = "MenuBackdropContainer"
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(svc)

	var sv := SubViewport.new()
	sv.name = "MenuBackdropViewport"
	sv.size = Vector2i(1280, 720)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)
	_build_3d_backdrop(sv)

	# 2. Vinheta suave crepuscular + brilho sutil inferior para leitura dos botões
	var vig := ColorRect.new()
	vig.name = "MenuAtmosphericScrim"
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.color = Color(0.05, 0.03, 0.11, 0.16)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vig)

	# 3. Interface Principal
	var ui := Control.new()
	ui.name = "MenuUI"
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ui)

	var ver := Label.new()
	ver.text = "Beta Estrutural v21 • Último Refúgio 3D"
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -300.0
	ver.offset_top = -32.0
	ver.offset_right = -18.0
	ver.offset_bottom = -10.0
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72, 0.86))
	ui.add_child(ver)

	var center := VBoxContainer.new()
	center.name = "MenuCenterStack"
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -340.0
	center.offset_top = -286.0
	center.offset_right = 340.0
	center.offset_bottom = 290.0
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 16)
	ui.add_child(center)

	# Cabeçalho: Brasão Heráldico Alado + Título + Subtítulo + Pílula do Herói
	var title_vbox := VBoxContainer.new()
	title_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vbox.add_theme_constant_override("separation", 5)
	center.add_child(title_vbox)

	var crest_wrap := CenterContainer.new()
	crest_wrap.add_child(_Ornaments.HeraldicCrestControl.new())
	title_vbox.add_child(crest_wrap)

	var title_lbl := Label.new()
	title_lbl.name = "GameTitleLabel"
	title_lbl.text = "ÚLTIMO REFÚGIO"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 54)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.91, 0.62, 1.0))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.14, 0.96))
	title_lbl.add_theme_constant_override("outline_size", 8)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.06, 0.88))
	title_lbl.add_theme_constant_override("shadow_offset_y", 5)
	title_vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "CRÔNICAS DA CIDADELA CREPUSCULAR"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 15)
	sub_lbl.add_theme_color_override("font_color", Color(0.96, 0.86, 0.68, 0.96))
	sub_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.12, 0.94))
	sub_lbl.add_theme_constant_override("outline_size", 4)
	title_vbox.add_child(sub_lbl)

	var div_wrap := CenterContainer.new()
	var div_line := ColorRect.new()
	div_line.custom_minimum_size = Vector2(330, 2)
	div_line.color = Color(0.98, 0.82, 0.40, 0.90)
	div_wrap.add_child(div_line)
	title_vbox.add_child(div_wrap)

	var has_save := _has_existing_save()
	var h_cls := "Guerreiro"
	var h_lvl := 1
	var h_stage := 1
	if has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
		h_lvl = int(sd.get("nivel", 1))
		h_stage = int(sd.get("fase_atual", 1))
		var ck := String(sd.get("classe", "warrior")).to_lower()
		var cm := {"warrior": "Guerreiro", "archer": "Arqueiro", "ninja": "Ninja", "taoist": "Taoísta", "trojan": "Troiano"}
		h_cls = String(cm.get(ck, ck.capitalize()))

	var hero_pill := Label.new()
	hero_pill.text = "✦ Herói Atual: %s • Nível %d • Fase %d ✦" % [h_cls, h_lvl, h_stage]
	hero_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_pill.add_theme_font_size_override("font_size", 13)
	hero_pill.add_theme_color_override("font_color", Color(1.0, 0.93, 0.66))
	var hp_wrap := CenterContainer.new()
	var hp_card := PanelContainer.new()
	var hp_sb := StyleBoxFlat.new()
	hp_sb.bg_color = Color(0.06, 0.05, 0.15, 0.82)
	hp_sb.border_color = Color(0.92, 0.76, 0.36, 0.78)
	hp_sb.set_border_width_all(1)
	hp_sb.set_corner_radius_all(12)
	hp_sb.content_margin_left = 14.0; hp_sb.content_margin_right = 14.0
	hp_sb.content_margin_top = 4.0; hp_sb.content_margin_bottom = 4.0
	hp_card.add_theme_stylebox_override("panel", hp_sb)
	hp_card.add_child(hero_pill)
	hp_wrap.add_child(hp_card)
	title_vbox.add_child(hp_wrap)

	# Painel dos botões principais (Continuar / Novo Jogo / Opções / Créditos / Sair)
	var btn_panel_wrap := CenterContainer.new()
	center.add_child(btn_panel_wrap)

	var btn_panel := PanelContainer.new()
	btn_panel.name = "MenuButtonsPanel"
	btn_panel.custom_minimum_size = Vector2(316, 0)
	btn_panel.add_theme_stylebox_override("panel", _make_menu_panel_style())
	btn_panel.add_child(_Ornaments.CornerFiligreeControl.new(Color(0.98, 0.84, 0.42, 0.92), 14.0))
	btn_panel_wrap.add_child(btn_panel)

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 10)
	btn_panel.add_child(btn_box)

	var btn_play := _make_menu_button("▶  CONTINUAR" if has_save else "▶  JOGAR", true)
	btn_play.name = "BtnJogar"
	btn_play.pressed.connect(_on_play_pressed)
	btn_box.add_child(btn_play)

	if has_save:
		var btn_new := _make_menu_button("✦  NOVO JOGO", false)
		btn_new.name = "BtnNovoJogo"
		btn_new.pressed.connect(_open_confirm_new_game)
		btn_box.add_child(btn_new)

	var btn_opts := _make_menu_button("OPÇÕES", false)
	btn_opts.name = "BtnOpcoes"
	btn_opts.pressed.connect(_open_options)
	btn_box.add_child(btn_opts)

	var btn_cred := _make_menu_button("CRÉDITOS", false)
	btn_cred.name = "BtnCreditos"
	btn_cred.pressed.connect(_open_credits)
	btn_box.add_child(btn_cred)

	var btn_quit := _make_menu_button("SAIR", false)
	btn_quit.name = "BtnSair"
	btn_quit.pressed.connect(_on_quit_pressed)
	btn_box.add_child(btn_quit)

	# 4. Modais flutuantes (Opções em 3 abas, Créditos animados e Confirmação Novo Jogo)
	_build_modals(ui)

	ui.modulate.a = 0.0
	var tw := ui.create_tween()
	tw.tween_property(ui, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _has_existing_save() -> bool:
	if has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
		return int(sd.get("nivel", 1)) > 1 or int(sd.get("ouro", 0)) > 0 or (sd.get("inv", []) as Array).size() > 0
	return false


func _build_3d_backdrop(sv: SubViewport) -> void:
	var world := Node3D.new()
	world.name = "MenuWorld3D"
	sv.add_child(world)

	# Céu crepuscular com Fenda Dourada luminosa
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	if ResourceLoader.exists("res://materials/mat_dusk_rift_sky.tres"):
		var smat := (load("res://materials/mat_dusk_rift_sky.tres") as Material).duplicate()
		if smat is ShaderMaterial:
			(smat as ShaderMaterial).set_shader_parameter("rift_intensity", 3.1)
		sky.sky_material = smat
	elif ResourceLoader.exists("res://shaders/dusk_rift_sky.gdshader"):
		var sh_m := ShaderMaterial.new()
		sh_m.shader = load("res://shaders/dusk_rift_sky.gdshader")
		sh_m.set_shader_parameter("rift_intensity", 4.2)
		sky.sky_material = sh_m
	env.sky = sky
	env.background_energy_multiplier = 1.12
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.44, 0.66)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.46, 0.56)
	env.fog_density = 0.0042
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.09
	env.adjustment_saturation = 1.18

	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.82, 0.52)
	sun.light_energy = 1.65
	sun.rotation_degrees = Vector3(-22.0, 32.0, 0.0)
	world.add_child(sun)

	# Câmera cinematográfica olhando pela estrada iluminada do mirante até a Cidadela Élfica e Fenda Dourada
	_cam = Camera3D.new()
	_cam.fov = 54.0
	_cam.current = true
	world.add_child(_cam)
	_cam.look_at_from_position(Vector3(0.0, 3.6, 10.8), Vector3(0.0, 7.6, -56.0), Vector3.UP)

	# Cidadela Élfica Distante + Monólitos Arcanos + Feixes Volumétricos
	_Scenery._build_combat_distant_citadel(world)
	_Scenery._build_combat_floating_arcane_monoliths_v19(world, 2)
	_Scenery._build_soft_light_shafts_v19(world, 2, false)

	# 1) Terreno de campina crepuscular (usa shader estilizado do jogo se disponível!)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(220.0, 220.0)
	ground.mesh = pm
	if ResourceLoader.exists("res://materials/mat_stylized_ground.tres"):
		ground.material_override = load("res://materials/mat_stylized_ground.tres") as Material
	else:
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.24, 0.30, 0.16)
		gm.roughness = 0.88
		ground.material_override = gm
	ground.position = Vector3(0.0, -0.5, -42.0)
	world.add_child(ground)

	# 2) Colinas distantes sutis (deixam as árvores outonais e a Cidadela respirarem!)
	var far_hill_mat := StandardMaterial3D.new()
	far_hill_mat.albedo_color = Color(0.30, 0.22, 0.36)
	far_hill_mat.roughness = 0.95
	var hills := [
		[Vector3(-32.0, -5.2, -48.0), Vector3(30.0, 8.2, 22.0), far_hill_mat],
		[Vector3( 34.0, -5.2, -50.0), Vector3(32.0, 8.6, 22.0), far_hill_mat],
		[Vector3(  0.0, -6.2, -72.0), Vector3(48.0, 7.6, 18.0), far_hill_mat],
	]
	for h in hills:
		var hi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 20; sm.rings = 10
		hi.mesh = sm
		hi.material_override = h[2] as Material
		hi.position = h[0] as Vector3
		hi.scale = h[1] as Vector3
		world.add_child(hi)

	# 3) Estrada de lajes suaves em mármore quente conduzindo até a Cidadela
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.72, 0.62, 0.50)
	stone_mat.roughness = 0.84
	for si in range(14):
		var z := 4.5 - float(si) * 3.4
		var x := sin(float(si) * 0.35) * 0.75
		var slab := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 1.85 - float(si) * 0.04
		bm.bottom_radius = 2.05 - float(si) * 0.04
		bm.height = 0.08
		bm.radial_segments = 8
		slab.mesh = bm
		slab.material_override = stone_mat
		slab.position = Vector3(x, -0.46, z)
		slab.rotation.y = float(si) * 0.45
		world.add_child(slab)

	# 4) Lanternas élficas com chapéu dourado flanqueando a estrada
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.64, 0.58, 0.58)
	post_mat.roughness = 0.74
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.92, 0.72, 0.28)
	cap_mat.metallic = 0.45; cap_mat.roughness = 0.38
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = Color(1.0, 0.88, 0.48)
	var lanterns := [
		Vector3(-4.6, -0.45,  1.8), Vector3( 4.6, -0.45,  1.8),
		Vector3(-5.4, -0.45, -8.5), Vector3( 5.4, -0.45, -8.5),
		Vector3(-6.2, -0.45, -20.0), Vector3( 6.2, -0.45, -20.0),
	]
	for lp in lanterns:
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.11; cm.bottom_radius = 0.22; cm.height = 2.05; cm.radial_segments = 8
		post.mesh = cm
		post.material_override = post_mat
		post.position = lp + Vector3(0.0, 1.02, 0.0)
		world.add_child(post)

		var orb := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.20; om.height = 0.40
		orb.mesh = om
		orb.material_override = glow_mat
		orb.position = lp + Vector3(0.0, 2.22, 0.0)
		world.add_child(orb)

		var cap := MeshInstance3D.new()
		var capm := CylinderMesh.new()
		capm.top_radius = 0.02; capm.bottom_radius = 0.42; capm.height = 0.30; capm.radial_segments = 6
		cap.mesh = capm
		cap.material_override = cap_mat
		cap.position = lp + Vector3(0.0, 2.52, 0.0)
		world.add_child(cap)

		if lp.z > -10.0:
			var lgt := OmniLight3D.new()
			lgt.light_color = Color(1.0, 0.78, 0.36)
			lgt.light_energy = 2.6
			lgt.omni_range = 10.5
			lgt.position = lp + Vector3(0.0, 2.30, 0.0)
			world.add_child(lgt)

	# 5) Bosques outonais bem visíveis emoldurando esquerda e direita da estrada
	var rng := RandomNumberGenerator.new()
	rng.seed = 2021
	var frame_trees := [
		{"pos": Vector3(-10.5, -0.5, -10.0), "sc": 0.78, "c1": Color(0.86, 0.44, 0.16), "c2": Color(0.96, 0.72, 0.26)},
		{"pos": Vector3( 10.8, -0.5, -10.5), "sc": 0.76, "c1": Color(0.80, 0.36, 0.18), "c2": Color(0.92, 0.64, 0.24)},
		{"pos": Vector3(-14.5, -0.5, -19.5), "sc": 0.96, "c1": Color(0.48, 0.58, 0.24), "c2": Color(0.84, 0.56, 0.22)},
		{"pos": Vector3( 14.8, -0.5, -20.0), "sc": 0.94, "c1": Color(0.82, 0.46, 0.18), "c2": Color(0.94, 0.68, 0.26)},
		{"pos": Vector3(-19.5, -0.5, -31.0), "sc": 1.12, "c1": Color(0.76, 0.34, 0.20), "c2": Color(0.90, 0.60, 0.22)},
		{"pos": Vector3( 20.0, -0.5, -32.0), "sc": 1.10, "c1": Color(0.52, 0.60, 0.26), "c2": Color(0.86, 0.64, 0.24)},
	]
	var has_kaykit_forest := ResourceLoader.exists("res://assets/kaykit/forest/Bush_4_A_Color1.gltf")
	for idx in range(frame_trees.size()):
		var ft: Dictionary = frame_trees[idx]
		if has_kaykit_forest:
			_Scenery._add_clustered_autumn_tree_v19(world, ft["pos"] as Vector3, float(ft["sc"]), rng, ft["c1"] as Color, ft["c2"] as Color, 2, idx)
		else:
			_add_procedural_autumn_tree(world, ft["pos"] as Vector3, float(ft["sc"]), ft["c1"] as Color, ft["c2"] as Color, idx)

	# Arcos / colunas élficas em ruínas emoldurando a vista da Cidadela (sempre presentes!)
	var col_mat := StandardMaterial3D.new()
	col_mat.albedo_color = Color(0.84, 0.78, 0.74)
	col_mat.roughness = 0.68
	var col_gold := StandardMaterial3D.new()
	col_gold.albedo_color = Color(0.92, 0.74, 0.30)
	col_gold.metallic = 0.45; col_gold.roughness = 0.35
	var pillars := [
		[Vector3(-9.5, -0.5, -15.5), 5.6],
		[Vector3( 9.5, -0.5, -15.5), 6.2],
		[Vector3(-13.8, -0.5, -28.0), 7.4],
		[Vector3( 13.8, -0.5, -28.0), 6.8],
	]
	for pl in pillars:
		var ppos: Vector3 = pl[0]
		var ph: float = float(pl[1])
		var sh := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.48; cm.bottom_radius = 0.62; cm.height = ph; cm.radial_segments = 12
		sh.mesh = cm; sh.material_override = col_mat
		sh.position = ppos + Vector3(0.0, ph * 0.5, 0.0)
		world.add_child(sh)
		var ring := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.68; rm.bottom_radius = 0.64; rm.height = 0.35; rm.radial_segments = 12
		ring.mesh = rm; ring.material_override = col_gold
		ring.position = ppos + Vector3(0.0, ph - 0.15, 0.0)
		world.add_child(ring)

	var props := [
		["res://assets/kaykit/forest/Rock_3_B_Color1.gltf", Vector3(-6.8, -0.6,  0.5), Vector3(1.4, 1.0, 1.4), 0.6],
		["res://assets/kaykit/forest/Rock_1_C_Color1.gltf", Vector3( 7.0, -0.6,  0.2), Vector3(1.3, 1.0, 1.3), -0.8],
		["res://assets/kaykit/forest/Bush_4_A_Color1.gltf", Vector3(-7.0, -0.5,  1.2), Vector3(1.05, 0.88, 1.05), 0.4],
		["res://assets/kaykit/forest/Bush_4_A_Color1.gltf", Vector3( 7.0, -0.5,  1.2), Vector3(1.05, 0.88, 1.05), -0.5],
		["res://assets/kaykit/forest/Bush_4_A_Color1.gltf", Vector3(-9.8, -0.5, -7.0), Vector3(0.95, 0.80, 0.95), 1.1],
		["res://assets/kaykit/forest/Bush_3_B_Color1.gltf", Vector3( 8.4, -0.5, -4.4), Vector3(1.7, 1.4, 1.7), -1.2],
	]
	for pr in props:
		_Scenery._add_ground_blended_prop(world, String(pr[0]), pr[1] as Vector3, pr[2] as Vector3, float(pr[3]), Color(0.84, 0.78, 0.76), 2, 0.0)

	# 6) Névoa dourada-violeta baixa sobre o vale diante da Cidadela
	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.albedo_color = Color(0.88, 0.64, 0.56, 0.16)
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in range(3):
		var mist := MeshInstance3D.new()
		var mq := PlaneMesh.new()
		mq.size = Vector2(72.0, 26.0)
		mist.mesh = mq
		mist.material_override = mist_mat
		mist.position = Vector3(0.0, 0.2 + float(mi) * 0.45, -24.0 - float(mi) * 14.0)
		world.add_child(mist)

	# 7) Partículas douradas crepusculares subindo suavemente
	var motes := CPUParticles3D.new()
	motes.name = "MenuGoldenMotes"
	motes.amount = 34
	motes.lifetime = 6.5
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(15.0, 5.5, 9.0)
	motes.direction = Vector3(0.10, 1.0, 0.0)
	motes.spread = 24.0
	motes.gravity = Vector3(0.0, 0.04, 0.0)
	motes.initial_velocity_min = 0.22
	motes.initial_velocity_max = 0.56
	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1.0, 0.88, 0.50, 0.86)
	qm.material = mm
	motes.mesh = qm
	motes.position = Vector3(0.0, 3.2, -7.0)
	world.add_child(motes)


func _make_menu_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.14, 0.82)
	sb.border_color = Color(0.92, 0.76, 0.36, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 22.0; sb.content_margin_right = 22.0
	sb.content_margin_top = 18.0; sb.content_margin_bottom = 18.0
	sb.shadow_color = Color(0.02, 0.01, 0.06, 0.68)
	sb.shadow_size = 18
	return sb


func _make_menu_button(label_text: String, is_primary: bool) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(268, 48 if is_primary else 40)
	b.add_theme_font_size_override("font_size", 19 if is_primary else 15)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80) if is_primary else Color(0.92, 0.88, 0.80))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.78))

	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.38, 0.25, 0.10, 0.95) if is_primary else Color(0.10, 0.10, 0.22, 0.92)
	sb_n.border_color = Color(1.0, 0.85, 0.42, 0.98) if is_primary else Color(0.76, 0.62, 0.32, 0.82)
	sb_n.set_border_width_all(2)
	sb_n.set_corner_radius_all(9)

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.50, 0.34, 0.14, 0.98) if is_primary else Color(0.18, 0.16, 0.34, 0.96)
	sb_h.border_color = Color(1.0, 0.92, 0.56, 1.0)
	sb_h.shadow_color = Color(0.98, 0.78, 0.30, 0.36)
	sb_h.shadow_size = 8

	var sb_p := sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.24, 0.16, 0.08, 0.98) if is_primary else Color(0.07, 0.07, 0.16, 0.98)

	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_stylebox_override("focus", sb_h)
	return b


func _build_modals(ui: Control) -> void:
	_modal_root = Control.new()
	_modal_root.name = "MenuModalOverlay"
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.visible = false
	ui.add_child(_modal_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.80)
	_modal_root.add_child(dim)

	# --- 1) MODAL DE OPÇÕES EM 3 ABAS (Gráficos | Áudio | Controles) ---
	_options_panel = PanelContainer.new()
	_options_panel.name = "OptionsModal"
	_options_panel.set_anchors_preset(Control.PRESET_CENTER)
	_options_panel.offset_left = -265.0; _options_panel.offset_top = -205.0
	_options_panel.offset_right = 265.0; _options_panel.offset_bottom = 205.0
	_options_panel.add_theme_stylebox_override("panel", _make_menu_panel_style())
	_options_panel.add_child(_Ornaments.CornerFiligreeControl.new(Color(0.98, 0.84, 0.42, 0.90), 14.0))
	_options_panel.visible = false
	_modal_root.add_child(_options_panel)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 12)
	_options_panel.add_child(ov)

	var ot := Label.new()
	ot.text = "✦ OPÇÕES ✦"
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ot.add_theme_font_size_override("font_size", 23)
	ot.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	ov.add_child(ot)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	ov.add_child(tab_row)
	_options_tab_btns.clear()
	_options_tab_bodies.clear()
	for td in [["graficos", "Gráficos"], ["audio", "Áudio"], ["controles", "Controles"]]:
		var tb := Button.new()
		tb.text = String(td[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 34)
		var tk := String(td[0])
		tb.pressed.connect(func() -> void: _select_options_tab(tk))
		tab_row.add_child(tb)
		_options_tab_btns[tk] = tb

	# Aba Gráficos
	var g_box := VBoxContainer.new()
	g_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g_box.add_theme_constant_override("separation", 10)
	ov.add_child(g_box)
	_options_tab_bodies["graficos"] = g_box

	var ql := Label.new()
	ql.text = "Qualidade Visual (Sombras, Partículas & Pós-processamento):"
	ql.add_theme_font_size_override("font_size", 13)
	ql.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	g_box.add_child(ql)

	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 8)
	g_box.add_child(qrow)
	var qnames := ["BAIXA (LOW)", "MÉDIA (MED)", "ALTA (HIGH)"]
	_quality_btns.clear()
	for qi in range(3):
		var qb := Button.new()
		qb.text = qnames[qi]
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 40)
		var idx := qi
		qb.pressed.connect(func() -> void: _set_quality(idx))
		qrow.add_child(qb)
		_quality_btns.append(qb)

	var g_note := Label.new()
	g_note.text = "Resolução Base: 1280×720 (Canvas Stretch) • OpenGL3 Painterly
As alterações aplicam em tempo real no Menu, Lobby e Combate."
	g_note.add_theme_font_size_override("font_size", 12)
	g_note.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
	g_box.add_child(g_note)

	# Aba Áudio
	var a_box := VBoxContainer.new()
	a_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	a_box.add_theme_constant_override("separation", 10)
	a_box.visible = false
	ov.add_child(a_box)
	_options_tab_bodies["audio"] = a_box

	var vol_lbl := Label.new()
	vol_lbl.text = "Volume Geral: 80%"
	vol_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	a_box.add_child(vol_lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0; slider.max_value = 100.0; slider.value = 80.0
	slider.value_changed.connect(func(v: float) -> void:
		vol_lbl.text = "Volume Geral: %d%%" % int(v)
		_Sfx.set_volume_linear(v / 100.0)
	)
	a_box.add_child(slider)

	var sfx_lbl := Label.new()
	sfx_lbl.text = "Efeitos de Interface (SFX): 85%"
	sfx_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	a_box.add_child(sfx_lbl)
	var sfx_sl := HSlider.new()
	sfx_sl.min_value = 0.0; sfx_sl.max_value = 100.0; sfx_sl.value = 85.0
	sfx_sl.value_changed.connect(func(v: float) -> void:
		sfx_lbl.text = "Efeitos de Interface (SFX): %d%%" % int(v)
		_Sfx.set_volume_linear(v / 100.0)
	)
	a_box.add_child(sfx_sl)

	# Aba Controles
	var c_box := VBoxContainer.new()
	c_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_box.add_theme_constant_override("separation", 6)
	c_box.visible = false
	ov.add_child(c_box)
	_options_tab_bodies["controles"] = c_box

	var binds := [
		["WASD / Setas", "Movimento do Herói"],
		["Clique Esq. / [1]", "Ataque Básico"],
		["[2]  [3]  [4]", "Habilidades da Classe"],
		["Espaço / Shift", "Esquiva Invulnerável"],
		["[Q] / [E]", "Poção de Vida / Poção de Mana"],
		["ESC", "Fechar Janela AR / Pausar Combate"],
	]
	for bd in binds:
		var br := HBoxContainer.new()
		c_box.add_child(br)
		var kl := Label.new()
		kl.text = String(bd[0])
		kl.custom_minimum_size = Vector2(150, 0)
		kl.add_theme_font_size_override("font_size", 13)
		kl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
		br.add_child(kl)
		var dl := Label.new()
		dl.text = String(bd[1])
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", Color(0.90, 0.90, 0.94))
		br.add_child(dl)

	var close_opt := _make_menu_button("FECHAR", false)
	close_opt.pressed.connect(_close_modals)
	ov.add_child(close_opt)

	# --- 2) MODAL DE CRÉDITOS ANIMADOS ---
	_credits_panel = PanelContainer.new()
	_credits_panel.name = "CreditsModal"
	_credits_panel.set_anchors_preset(Control.PRESET_CENTER)
	_credits_panel.offset_left = -255.0; _credits_panel.offset_top = -195.0
	_credits_panel.offset_right = 255.0; _credits_panel.offset_bottom = 195.0
	_credits_panel.add_theme_stylebox_override("panel", _make_menu_panel_style())
	_credits_panel.add_child(_Ornaments.CornerFiligreeControl.new(Color(0.98, 0.84, 0.42, 0.90), 14.0))
	_credits_panel.visible = false
	_modal_root.add_child(_credits_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	_credits_panel.add_child(cv)

	var ct := Label.new()
	ct.text = "✦ CRÉDITOS ✦"
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ct.add_theme_font_size_override("font_size", 23)
	ct.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	cv.add_child(ct)

	_credits_scroll = ScrollContainer.new()
	_credits_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_credits_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cv.add_child(_credits_scroll)

	var cb := Label.new()
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.text = "
ÚLTIMO REFÚGIO 3D
Crônicas da Cidadela Crepuscular
Protótipo Beta Estrutural v21

✦ DIREÇÃO & GAMEPLAY ✦
Projeto Último Refúgio

✦ DIREÇÃO DE ARTE, SHADERS & INTERFACES AR ✦
Pacote Visual Painterly v21

✦ MODELOS 3D BASE ✦
KayKit Adventurers, Skeletons,
Dungeon, Forest & Medieval Hexagon

✦ MOTOR ✦
Godot Engine 4.5 • OpenGL3

Obrigado por testar o Santuário do Refúgio!
"
	cb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD
	cb.add_theme_font_size_override("font_size", 14)
	cb.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
	_credits_scroll.add_child(cb)

	var close_cred := _make_menu_button("FECHAR", false)
	close_cred.pressed.connect(_close_modals)
	cv.add_child(close_cred)

	# --- 3) MODAL DE CONFIRMAÇÃO DE NOVO JOGO ---
	_confirm_new_panel = PanelContainer.new()
	_confirm_new_panel.name = "ConfirmNewGameModal"
	_confirm_new_panel.set_anchors_preset(Control.PRESET_CENTER)
	_confirm_new_panel.offset_left = -220.0; _confirm_new_panel.offset_top = -115.0
	_confirm_new_panel.offset_right = 220.0; _confirm_new_panel.offset_bottom = 115.0
	_confirm_new_panel.add_theme_stylebox_override("panel", _make_menu_panel_style())
	_confirm_new_panel.add_child(_Ornaments.CornerFiligreeControl.new(Color(1.0, 0.72, 0.34, 0.92), 12.0))
	_confirm_new_panel.visible = false
	_modal_root.add_child(_confirm_new_panel)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 12)
	_confirm_new_panel.add_child(nv)

	var nt := Label.new()
	nt.text = "✦ INICIAR NOVO JOGO? ✦"
	nt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nt.add_theme_font_size_override("font_size", 19)
	nt.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46))
	nv.add_child(nt)

	var nd := Label.new()
	nd.text = "Isso iniciará uma nova jornada do Nível 1.
Deseja continuar para o Santuário do Refúgio?"
	nd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nd.autowrap_mode = TextServer.AUTOWRAP_WORD
	nd.add_theme_font_size_override("font_size", 13)
	nd.add_theme_color_override("font_color", Color(0.90, 0.88, 0.84))
	nv.add_child(nd)

	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 10)
	nv.add_child(nrow)
	var b_cancel := _make_menu_button("CANCELAR", false)
	b_cancel.custom_minimum_size = Vector2(0, 40)
	b_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_cancel.pressed.connect(_close_modals)
	nrow.add_child(b_cancel)
	var b_ok := _make_menu_button("CONFIRMAR", true)
	b_ok.custom_minimum_size = Vector2(0, 40)
	b_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_ok.pressed.connect(_confirm_new_game)
	nrow.add_child(b_ok)

	_select_options_tab("graficos")
	_refresh_quality_buttons()


func _select_options_tab(tab_key: String) -> void:
	_options_tab = tab_key
	for k in _options_tab_bodies.keys():
		(_options_tab_bodies[k] as Control).visible = (String(k) == tab_key)
	for k in _options_tab_btns.keys():
		var b: Button = _options_tab_btns[k] as Button
		var active := (String(k) == tab_key)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.36, 0.24, 0.10, 0.96) if active else Color(0.10, 0.10, 0.22, 0.90)
		sb.border_color = Color(1.0, 0.86, 0.44, 1.0) if active else Color(0.62, 0.52, 0.30, 0.72)
		sb.set_border_width_all(2 if active else 1)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72) if active else Color(0.84, 0.84, 0.88))


func _process(delta: float) -> void:
	_cam_time += delta
	if _cam != null and is_instance_valid(_cam):
		var sway_x := sin(_cam_time * 0.20) * 0.75
		var sway_y := 3.6 + sin(_cam_time * 0.30) * 0.14
		_cam.look_at_from_position(Vector3(sway_x, sway_y, 10.8), Vector3(0.0, 7.6, -56.0), Vector3.UP)
	if _credits_scrolling and _credits_scroll != null and _credits_panel != null and _credits_panel.visible:
		_credits_scroll.scroll_vertical = int(_credits_scroll.scroll_vertical + maxf(1.0, delta * 28.0))


func _set_quality(tier: int) -> void:
	if has_node("/root/VisualAutoBoot"):
		get_node("/root/VisualAutoBoot").call("set_quality", tier)
	_Sfx.play(self, "click")
	_refresh_quality_buttons()


func _refresh_quality_buttons() -> void:
	var cur := 2
	if has_node("/root/VisualAutoBoot"):
		cur = int(get_node("/root/VisualAutoBoot").call("get_quality"))
	for i in range(_quality_btns.size()):
		var b := _quality_btns[i]
		var active := (i == cur)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.38, 0.25, 0.10, 0.96) if active else Color(0.10, 0.10, 0.22, 0.90)
		sb.border_color = Color(1.0, 0.86, 0.44, 1.0) if active else Color(0.66, 0.54, 0.30, 0.75)
		sb.set_border_width_all(2 if active else 1)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72) if active else Color(0.84, 0.84, 0.88))


func _open_options() -> void:
	_Sfx.play(self, "open")
	_modal_root.visible = true
	_options_panel.visible = true
	_credits_panel.visible = false
	_confirm_new_panel.visible = false
	_credits_scrolling = false
	_refresh_quality_buttons()


func _open_credits() -> void:
	_Sfx.play(self, "open")
	_modal_root.visible = true
	_options_panel.visible = false
	_credits_panel.visible = true
	_confirm_new_panel.visible = false
	if _credits_scroll != null:
		_credits_scroll.scroll_vertical = 0
	_credits_scrolling = true


func _open_confirm_new_game() -> void:
	_Sfx.play(self, "open")
	_modal_root.visible = true
	_options_panel.visible = false
	_credits_panel.visible = false
	_confirm_new_panel.visible = true
	_credits_scrolling = false


func _close_modals() -> void:
	_Sfx.play(self, "close")
	_modal_root.visible = false
	_options_panel.visible = false
	_credits_panel.visible = false
	_confirm_new_panel.visible = false
	_credits_scrolling = false


func _confirm_new_game() -> void:
	_Sfx.play(self, "click")
	_close_modals()
	if has_node("/root/SaveManager"):
		var sm := get_node("/root/SaveManager")
		var sd: Dictionary = sm.get("save_data")
		sd["nivel"] = 1
		sd["xp"] = 0
		sd["fase_atual"] = 1
		sm.call("store")
	_on_play_pressed()


func _on_play_pressed() -> void:
	_Sfx.play(self, "click")
	if has_node("/root/VisualAutoBoot"):
		var ab := get_node("/root/VisualAutoBoot")
		if ab.has_method("transition_to_scene"):
			ab.call("transition_to_scene", "res://scenes/lobby/Lobby.tscn", "Santuário do Refúgio")
			return
	get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()

func _add_procedural_autumn_tree(parent: Node3D, pos: Vector3, sc: float, c1: Color, c2: Color, seed_i: int) -> void:
	var grp := Node3D.new()
	grp.position = pos
	parent.add_child(grp)

	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.32, 0.20, 0.14)
	bark.roughness = 0.90
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22 * sc; tm.bottom_radius = 0.42 * sc; tm.height = 3.0 * sc; tm.radial_segments = 8
	trunk.mesh = tm; trunk.material_override = bark
	trunk.position = Vector3(0.0, 1.5 * sc, 0.0)
	grp.add_child(trunk)

	var puffs := [
		[Vector3( 0.00, 3.60,  0.00), 1.55, c1],
		[Vector3( 0.95, 3.10,  0.35), 1.25, c2],
		[Vector3(-0.92, 3.18,  0.28), 1.28, c1.lerp(c2, 0.45)],
		[Vector3( 0.18, 4.35, -0.22), 1.18, c2],
		[Vector3(-0.22, 2.85, -0.75), 1.15, c1],
	]
	for pi in range(puffs.size()):
		var pf: Array = puffs[pi]
		var leaf := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(pf[1]) * sc
		sm.height = float(pf[1]) * sc * 1.85
		sm.radial_segments = 14; sm.rings = 8
		leaf.mesh = sm
		var lm := StandardMaterial3D.new()
		lm.albedo_color = pf[2] as Color
		lm.roughness = 0.82
		leaf.material_override = lm
		leaf.position = (pf[0] as Vector3) * sc
		leaf.rotation.y = float(seed_i + pi) * 0.9
		grp.add_child(leaf)
