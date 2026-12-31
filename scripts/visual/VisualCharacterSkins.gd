class_name VisualCharacterSkins
extends RefCounted

static func can_load_glb(path: String) -> bool:
	return path != "" and (ResourceLoader.exists(path) or FileAccess.file_exists(ProjectSettings.globalize_path(path)))

const _Animator := preload("res://scripts/visual/VisualCharacterAnimator.gd")

# ============================================================================
# Último Refúgio 3D — Skins Reais GLB / KayKit + Shader Painterly (v8)
# - Usa modelos reais .glb de res://assets/ (prioriza heroi_<classe>.glb
#   quando descomprimido de Draco, e utiliza os modelos reais KayKit
#   Knight.glb, Mage.glb, Skeleton_Minion.glb e Skeleton_Warrior.glb com
#   76–95 animações esqueléticas, preservação da textura atlas e loadout
#   exclusivo por classe/inimigo).
# - Oculta apenas o MeshInstance3D provisório; nunca toca em colisões.
# ============================================================================

const SKIN_NODE_NAME := "VisualCharacterSkin"
const META_HIDDEN_PLACEHOLDER := &"ur3d_hidden_placeholder"

const KAYKIT_GLB_MAP := {
	# Heróis: tenta heroi_<classe>.glb primeiro; se Draco não importou, usa KayKit real!
	"warrior": ["res://assets/models/heroi_warrior.glb", "res://assets/kaykit/adventurers/Knight.glb"],
	"trojan":  ["res://assets/models/heroi_trojan.glb",  "res://assets/kaykit/adventurers/Knight.glb"],
	"archer":  ["res://assets/models/heroi_archer.glb",  "res://assets/kaykit/adventurers/Knight.glb"],
	"taoist":  ["res://assets/models/heroi_taoist.glb",  "res://assets/kaykit/adventurers/Mage.glb"],
	"ninja":   ["res://assets/models/heroi_ninja.glb",   "res://assets/kaykit/adventurers/Knight.glb"],
	# Inimigos & Boss: todos mapeados para modelos reais KayKit com animações!
	"zumbi":           ["res://assets/kaykit/skeletons/Skeleton_Minion.glb"],
	"esqueleto":       ["res://assets/kaykit/skeletons/Skeleton_Warrior.glb"],
	"goblin":          ["res://assets/kaykit/skeletons/Skeleton_Minion.glb"],
	"demonio":         ["res://assets/kaykit/adventurers/Mage.glb"],
	"demônio":         ["res://assets/kaykit/adventurers/Mage.glb"],
	"cavaleiro negro": ["res://assets/kaykit/adventurers/Knight.glb"],
	"boss":            ["res://assets/kaykit/skeletons/Skeleton_Warrior.glb", "res://assets/kaykit/adventurers/Knight.glb"],
}


static func detect_hero_class(target: Node) -> String:
	if target != null:
		var c = target.get("classe")
		if c is String and not c.is_empty():
			return c.to_lower()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root.has_node("SaveManager"):
		var sd = tree.root.get_node("SaveManager").get("save_data")
		if sd is Dictionary:
			return String(sd.get("classe", "warrior")).to_lower()
	return "warrior"


static func apply_to_character(target: Node3D, quality: int = 2, is_lobby: bool = false, options: Dictionary = {}) -> Node3D:
	if not is_instance_valid(target) or not bool(options.get("enable_skins", true)):
		return null
	if target.is_in_group("player") or target.name == "Player" or target.name == "Hero":
		return attach_hero_skin(target, detect_hero_class(target), quality, is_lobby)
	if target.is_in_group("enemies") or target.is_in_group("enemy") or target.is_in_group("boss"):
		var vname := String(target.get("variety_name")) if target.get("variety_name") != null else "Zumbi"
		var boss := bool(target.get("is_boss")) or bool(target.get_meta("is_boss", false))
		return attach_enemy_skin(target, vname, boss, quality)
	return null


static func _hide_placeholders(target: Node3D) -> void:
	for child in target.get_children():
		if child.name == SKIN_NODE_NAME or child.name == "VisualContactShadow":
			continue
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh is CapsuleMesh or mi.mesh is SphereMesh or mi.mesh is CylinderMesh or mi.mesh is BoxMesh:
				mi.visible = false
				mi.set_meta(META_HIDDEN_PLACEHOLDER, true)


static func _try_load_glb(key: String) -> Dictionary:
	var paths: Array = KAYKIT_GLB_MAP.get(key.to_lower(), [])
	for p in paths:
		var ps_path := String(p)
		if not ResourceLoader.exists(ps_path):
			continue
		var imp_path := ps_path + ".import"
		if FileAccess.file_exists(imp_path):
			var txt := FileAccess.get_file_as_string(imp_path)
			if "valid=false" in txt:
				continue
		var res := ResourceLoader.load(ps_path)
		if res is PackedScene:
			var inst := (res as PackedScene).instantiate()
			if inst is Node3D:
				return {"node": inst as Node3D, "path": ps_path}
	return {}


static func _apply_painterly_preserving_textures(root: Node3D, tint: Color, quality: int, anim: Node, rim_col: Color = Color(1.0, 0.84, 0.48), rim_str: float = 0.78, preserve_skin: bool = false, socket_ao: float = 0.0) -> void:
	var base := load("res://materials/mat_kaykit_painterly_base.tres") as ShaderMaterial if ResourceLoader.exists("res://materials/mat_kaykit_painterly_base.tres") else null
	if base == null:
		return
	for mi_n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var orig := mi.get_active_material(s)
			var sm := base.duplicate() as ShaderMaterial
			var tex: Texture2D = null
			var base_col := Color.WHITE
			if orig is BaseMaterial3D:
				tex = (orig as BaseMaterial3D).albedo_texture
				base_col = (orig as BaseMaterial3D).albedo_color
			if tex != null:
				sm.set_shader_parameter("albedo_texture", tex)
				sm.set_shader_parameter("use_albedo_texture", true)
				if preserve_skin:
					sm.set_shader_parameter("albedo_color", base_col)
					sm.set_shader_parameter("preserve_skin_tones", true)
					sm.set_shader_parameter("armor_tint", tint)
				else:
					sm.set_shader_parameter("albedo_color", base_col * tint)
			else:
				sm.set_shader_parameter("use_albedo_texture", false)
				sm.set_shader_parameter("albedo_color", base_col * tint)
				sm.set_shader_parameter("albedo_tint", Color.WHITE)
			sm.set_shader_parameter("rim_color", rim_col)
			sm.set_shader_parameter("rim_strength", rim_str)
			sm.set_shader_parameter("rim_power", 2.65)
			sm.set_shader_parameter("saturation_boost", 1.06)
			if socket_ao > 0.01:
				sm.set_shader_parameter("socket_ao_boost", socket_ao)
				sm.set_shader_parameter("shadow_min_brightness", 0.30)
				sm.set_shader_parameter("wrap_amount", 0.36)
			if quality == KayKitPainterlyApplier.QualityPreset.LOW:
				sm.next_pass = null
			elif sm.next_pass is ShaderMaterial:
				var op := (sm.next_pass as ShaderMaterial).duplicate() as ShaderMaterial
				op.set_shader_parameter("outline_width", 0.015)
				sm.next_pass = op
			mi.set_surface_override_material(s, sm)
			if anim != null:
				anim.call("register_material", sm)


static func _customize_loadout(model: Node3D, profile: String) -> void:
	# Limpa armas/escudos redundantes do Knight.glb / Mage.glb / Skeleton_Warrior.glb para silhueta única por classe!
	var hide_list: Array[String] = []
	match profile:
		"warrior":
			hide_list = ["1H_Sword_Offhand", "2H_Sword", "Rectangle_Shield", "Round_Shield", "Spike_Shield"]
		"trojan":
			hide_list = ["1H_Sword", "1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Spike_Shield"]
		"archer":
			# Arqueiro: sem elmo e sem espadas/escudos, mantém a capa (Knight_Cape) + arco e aljava estilizados!
			hide_list = ["1H_Sword", "1H_Sword_Offhand", "2H_Sword", "Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield", "Knight_Helmet"]
		"ninja":
			# Ninja: sem elmo, sem capa, sem escudos, empunhadura dupla (1H_Sword + 1H_Sword_Offhand) + silhueta mais esguia!
			hide_list = ["2H_Sword", "Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield", "Knight_Helmet", "Knight_Cape"]
		"cavaleiro negro":
			hide_list = ["1H_Sword", "1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Round_Shield"]
		"taoist":
			hide_list = ["1H_Wand", "Spellbook"]
		"demonio", "demônio":
			hide_list = ["Spellbook", "Spellbook_open", "1H_Wand", "Mage_Hat"]
	for hname in hide_list:
		var n := model.find_child(hname, true, false)
		if n is Node3D:
			(n as Node3D).visible = false


static func _attach_class_accessories(glb: Node3D, class_id: String, quality: int) -> void:
	if class_id == "archer":
		# v11: Arco recurvo esculpido em curva suave (8 segmentos) + empunhadura + corda fina + flecha + aljava
		var wood_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.50, 0.28, 0.13), quality)
		var grip_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.30, 0.16, 0.09), quality)
		var gold_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.90, 0.72, 0.30), quality)
		var string_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.94, 0.90, 0.80), quality)
		var steel_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.76, 0.80, 0.86), quality)
		var bow_root := Node3D.new()
		bow_root.name = "ArcherBowAccessory"
		bow_root.position = Vector3(-0.62, 0.98, 0.36)
		bow_root.rotation = Vector3(0.12, -0.42, 0.20)
		glb.add_child(bow_root)
		# Curva suave do arco (recurve spline em 8 segmentos conectados com afinamento nas pontas)
		var segs := 8
		var pts: Array[Vector3] = []
		for i in range(segs + 1):
			var t := -1.0 + 2.0 * (float(i) / float(segs)) # -1..1
			var py := t * 0.72
			var pz := 0.24 - 0.34 * (t * t) + 0.05 * cos(t * PI)
			pts.append(Vector3(0.0, py, pz))
		for i in range(segs):
			var a := pts[i]
			var b := pts[i + 1]
			var mid := (a + b) * 0.5
			var diff := b - a
			var t_mid := absf(-1.0 + 2.0 * ((float(i) + 0.5) / float(segs)))
			var rad := lerpf(0.044, 0.022, t_mid)
			var seg := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = rad * 0.94
			cm.bottom_radius = rad
			cm.height = diff.length() * 1.12
			cm.radial_segments = 8
			seg.mesh = cm
			seg.position = mid
			seg.rotation.x = atan2(diff.z, diff.y)
			seg.material_override = grip_mat if t_mid < 0.24 else wood_mat
			bow_root.add_child(seg)
		# Pontas douradas do arco (nock tips)
		for tip_p in [pts[0], pts[segs]]:
			var tip := MeshInstance3D.new()
			var tm := SphereMesh.new(); tm.radius = 0.028; tm.height = 0.056; tm.radial_segments = 8
			tip.mesh = tm
			tip.position = tip_p
			tip.material_override = gold_mat
			bow_root.add_child(tip)
		# Corda fina esticada de ponta a ponta
		var bstr := MeshInstance3D.new()
		var sm := CylinderMesh.new(); sm.top_radius = 0.008; sm.bottom_radius = 0.008; sm.height = pts[0].distance_to(pts[segs])
		bstr.mesh = sm
		bstr.position = (pts[0] + pts[segs]) * 0.5
		bstr.material_override = string_mat
		bow_root.add_child(bstr)
		# Flecha esculpida: haste de madeira + ponta metálica + penas douradas
		var arrow_shaft := MeshInstance3D.new()
		var asm := CylinderMesh.new(); asm.top_radius = 0.014; asm.bottom_radius = 0.014; asm.height = 0.90
		arrow_shaft.mesh = asm
		arrow_shaft.position = Vector3(0.04, 0.0, 0.26)
		arrow_shaft.rotation.x = PI * 0.5
		arrow_shaft.material_override = wood_mat
		bow_root.add_child(arrow_shaft)
		var arrowhead := MeshInstance3D.new()
		var ahm := CylinderMesh.new(); ahm.top_radius = 0.0; ahm.bottom_radius = 0.036; ahm.height = 0.14; ahm.radial_segments = 4
		arrowhead.mesh = ahm
		arrowhead.position = Vector3(0.04, 0.0, 0.74)
		arrowhead.rotation.x = PI * 0.5
		arrowhead.material_override = steel_mat
		bow_root.add_child(arrowhead)
		var arrow_fletch := MeshInstance3D.new()
		var afm := CylinderMesh.new(); afm.top_radius = 0.034; afm.bottom_radius = 0.014; afm.height = 0.12; afm.radial_segments = 6
		arrow_fletch.mesh = afm
		arrow_fletch.position = Vector3(0.04, 0.0, -0.16)
		arrow_fletch.rotation.x = PI * 0.5
		arrow_fletch.material_override = gold_mat
		bow_root.add_child(arrow_fletch)
		# Aljava nas costas bem visível acima do ombro direito
		var quiver := MeshInstance3D.new()
		var qm := CylinderMesh.new(); qm.top_radius = 0.11; qm.bottom_radius = 0.08; qm.height = 0.72
		quiver.mesh = qm
		quiver.position = Vector3(0.32, 1.04, -0.30)
		quiver.rotation = Vector3(0.16, 0.0, -0.38)
		quiver.material_override = grip_mat
		glb.add_child(quiver)
		var fletch := MeshInstance3D.new()
		var fm := CylinderMesh.new(); fm.top_radius = 0.14; fm.bottom_radius = 0.08; fm.height = 0.18
		fletch.mesh = fm
		fletch.position = Vector3(0.45, 1.36, -0.36)
		fletch.rotation = Vector3(0.16, 0.0, -0.38)
		fletch.material_override = gold_mat
		glb.add_child(fletch)
		# v16: Chapéu pontudo clássico de Ranger (tapered Robin Hood cap) verde-esmeralda com aba dobrada de couro e pena dourada longa!
		var cap_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.16, 0.44, 0.24), quality)
		var brim_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.46, 0.28, 0.14), quality)
		var fletch_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.98, 0.84, 0.30), quality, {"specular_strength": 0.36})
		var cap := MeshInstance3D.new()
		var cpm := CylinderMesh.new(); cpm.top_radius = 0.26; cpm.bottom_radius = 0.68; cpm.height = 0.54; cpm.radial_segments = 14
		cap.mesh = cpm
		cap.position = Vector3(-0.02, 2.16, -0.02)
		cap.rotation = Vector3(-0.16, 0.0, 0.12)
		cap.material_override = cap_mat
		glb.add_child(cap)
		var brim := MeshInstance3D.new()
		var brm := TorusMesh.new(); brm.inner_radius = 0.48; brm.outer_radius = 0.64; brm.rings = 18; brm.ring_segments = 8
		brim.mesh = brm
		brim.position = Vector3(0.0, 1.94, 0.0)
		brim.rotation = Vector3(-0.10, 0.0, 0.08)
		brim.scale = Vector3(1.0, 0.58, 1.08)
		brim.material_override = brim_mat
		glb.add_child(brim)
		# Pena longa arqueada em 2 segmentos
		var feather := MeshInstance3D.new()
		var ftm := PrismMesh.new(); ftm.size = Vector3(0.085, 0.62, 0.11)
		feather.mesh = ftm
		feather.position = Vector3(0.54, 2.34, -0.02)
		feather.rotation = Vector3(-0.18, 0.14, -0.52)
		feather.material_override = fletch_mat
		glb.add_child(feather)
		for fi in range(3):
			var fl := MeshInstance3D.new()
			var flm := BoxMesh.new(); flm.size = Vector3(0.06, 0.18, 0.04)
			fl.mesh = flm
			fl.position = Vector3(0.38 + float(fi) * 0.065, 1.46 + float(fi % 2) * 0.04, -0.34)
			fl.rotation = Vector3(0.18, float(fi) * 0.4, -0.34)
			fl.material_override = fletch_mat
			glb.add_child(fl)
	elif class_id == "warrior":
		# v16: Crista Real do Guerreiro — chevron dourado na testa + crista alta carmesim-dourada arqueada (100% legível de frente no Lobby e de costas no Combate!) + asas laterais douradas
		var plume_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.84, 0.16, 0.18), quality, {"specular_strength": 0.24})
		var plume_hi := VisualSceneryBuilder.make_painterly_mat(Color(0.95, 0.28, 0.22), quality, {"specular_strength": 0.28})
		var gold_crest := VisualSceneryBuilder.make_painterly_mat(Color(1.0, 0.82, 0.30), quality, {"metallic_sheen": 0.92, "specular_strength": 0.52})
		# Diadema / chevron dourado na testa subindo da viseira até o topo do elmo
		var brow_gem := MeshInstance3D.new()
		var bgm := PrismMesh.new(); bgm.size = Vector3(0.20, 0.30, 0.14)
		brow_gem.mesh = bgm
		brow_gem.position = Vector3(0.0, 2.04, 0.44)
		brow_gem.rotation.x = -0.30
		brow_gem.material_override = gold_crest
		glb.add_child(brow_gem)
		# Quilha dourada central contínua da testa até a nuca
		var crest_ridge := MeshInstance3D.new()
		var ridge_mesh := BoxMesh.new(); ridge_mesh.size = Vector3(0.11, 0.18, 0.68)
		crest_ridge.mesh = ridge_mesh
		crest_ridge.position = Vector3(0.0, 2.18, 0.06)
		crest_ridge.rotation.x = -0.08
		crest_ridge.material_override = gold_crest
		glb.add_child(crest_ridge)
		# Proa dourada frontal alta projetada levemente para frente (destaque imediato na câmera frontal do Lobby!)
		var gold_prow := MeshInstance3D.new()
		var prow_mesh := BoxMesh.new(); prow_mesh.size = Vector3(0.10, 0.36, 0.18)
		gold_prow.mesh = prow_mesh
		gold_prow.position = Vector3(0.0, 2.36, 0.32)
		gold_prow.rotation.x = -0.36
		gold_prow.material_override = gold_crest
		glb.add_child(gold_prow)
		# 6 lâminas altas formando um penacho medieval arqueado contínuo (de z=+0.28 até z=-0.42)
		var fin_specs := [
			{"p": Vector3(0.0, 2.44,  0.24), "s": Vector3(0.105, 0.32, 0.18), "rx": -0.34, "hi": true},
			{"p": Vector3(0.0, 2.53,  0.10), "s": Vector3(0.116, 0.35, 0.22), "rx": -0.14, "hi": true},
			{"p": Vector3(0.0, 2.45, -0.06), "s": Vector3(0.110, 0.34, 0.22), "rx":  0.08, "hi": false},
			{"p": Vector3(0.0, 2.48, -0.21), "s": Vector3(0.096, 0.30, 0.20), "rx":  0.30, "hi": false},
			{"p": Vector3(0.0, 2.35, -0.34), "s": Vector3(0.080, 0.24, 0.18), "rx":  0.54, "hi": false},
			{"p": Vector3(0.0, 2.18, -0.44), "s": Vector3(0.062, 0.18, 0.16), "rx":  0.78, "hi": false},
		]
		for fs in fin_specs:
			var fin := MeshInstance3D.new()
			var fm := BoxMesh.new(); fm.size = fs["s"] as Vector3
			fin.mesh = fm
			fin.position = fs["p"] as Vector3
			fin.rotation.x = float(fs["rx"])
			fin.material_override = plume_hi if bool(fs["hi"]) else plume_mat
			glb.add_child(fin)
		# Par de aletas douradas laterais no elmo (silhueta de paladino real de frente!)
		for sgn in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var wm := PrismMesh.new(); wm.size = Vector3(0.08, 0.34, 0.22)
			wing.mesh = wm
			wing.position = Vector3(sgn * 0.46, 2.18, 0.06)
			wing.rotation = Vector3(-0.35, sgn * 0.18, -sgn * 0.46)
			wing.material_override = gold_crest
			glb.add_child(wing)
	elif class_id == "ninja":
		# v15: Bandana shinobi (hachimaki) azul-noite com placa frontal de aço + máscara facial inferior — silhueta 100% distinta do Arqueiro!
		var band_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.14, 0.16, 0.30), quality)
		var steel_plate_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.76, 0.80, 0.88), quality, {"metallic_sheen": 0.88, "specular_strength": 0.48})
		var hachimaki := MeshInstance3D.new()
		var hm := TorusMesh.new(); hm.inner_radius = 0.42; hm.outer_radius = 0.54; hm.rings = 20; hm.ring_segments = 8
		hachimaki.mesh = hm
		hachimaki.position = Vector3(0.0, 1.80, 0.01)
		hachimaki.scale = Vector3(1.02, 0.72, 1.04)
		hachimaki.material_override = band_mat
		glb.add_child(hachimaki)
		var plate := MeshInstance3D.new()
		var plm := BoxMesh.new(); plm.size = Vector3(0.32, 0.13, 0.07)
		plate.mesh = plm
		plate.position = Vector3(0.0, 1.80, 0.52)
		plate.material_override = steel_plate_mat
		glb.add_child(plate)
		# v16: Emblema shinobi carmesim na placa frontal + ponta do lenço visível sobre o ombro
		var emblem := MeshInstance3D.new()
		var emm := PrismMesh.new(); emm.size = Vector3(0.10, 0.08, 0.03)
		emblem.mesh = emm
		emblem.position = Vector3(0.0, 1.80, 0.56)
		emblem.material_override = VisualSceneryBuilder.make_painterly_mat(Color(0.86, 0.16, 0.20), quality)
		glb.add_child(emblem)
		var side_tail := MeshInstance3D.new()
		var stm := BoxMesh.new(); stm.size = Vector3(0.12, 0.50, 0.04)
		side_tail.mesh = stm
		side_tail.position = Vector3(-0.44, 0.92, -0.10)
		side_tail.rotation = Vector3(0.18, 0.24, 0.48)
		side_tail.material_override = VisualSceneryBuilder.make_painterly_mat(Color(0.82, 0.14, 0.18), quality)
		glb.add_child(side_tail)
		var mask := MeshInstance3D.new()
		var mkm := CylinderMesh.new(); mkm.top_radius = 0.48; mkm.bottom_radius = 0.44; mkm.height = 0.22; mkm.radial_segments = 16
		mask.mesh = mkm
		mask.position = Vector3(0.0, 1.22, 0.03)
		mask.material_override = band_mat
		glb.add_child(mask)
		# Lenço/faixa carmesim + pontas esvoaçantes nas costas
		var scarf_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.76, 0.14, 0.18), quality)
		var collar := MeshInstance3D.new()
		var cm := TorusMesh.new(); cm.inner_radius = 0.24; cm.outer_radius = 0.34; cm.rings = 16; cm.ring_segments = 8
		collar.mesh = cm
		collar.position = Vector3(0.0, 0.94, 0.0)
		collar.material_override = scarf_mat
		glb.add_child(collar)
		for sgn in [-1.0, 1.0]:
			var tail := MeshInstance3D.new()
			var tm := BoxMesh.new(); tm.size = Vector3(0.10, 0.46, 0.03)
			tail.mesh = tm
			tail.position = Vector3(sgn * 0.10, 0.74, -0.34)
			tail.rotation = Vector3(0.32, 0.0, sgn * 0.16)
			tail.material_override = scarf_mat
			glb.add_child(tail)
	elif class_id == "taoist":
		# v12: Halo rúnico dourado sutil atrás dos ombros
		var rune_mat := StandardMaterial3D.new()
		rune_mat.albedo_color = Color(1.0, 0.84, 0.36, 0.72)
		rune_mat.emission_enabled = true
		rune_mat.emission = Color(1.0, 0.78, 0.28)
		rune_mat.emission_energy_multiplier = 1.25
		rune_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rune_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var halo := MeshInstance3D.new()
		var hm := TorusMesh.new(); hm.inner_radius = 0.48; hm.outer_radius = 0.54; hm.rings = 24; hm.ring_segments = 6
		halo.mesh = hm
		halo.position = Vector3(0.0, 1.26, -0.36)
		halo.rotation.x = PI * 0.5
		halo.add_to_group("no_painterly")
		halo.material_override = rune_mat
		glb.add_child(halo)
		# v16: 3 orbes arcanos dourado-esmeralda flutuando suavemente ao redor do Taoísta
		var orb_mat := StandardMaterial3D.new()
		orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		orb_mat.albedo_color = Color(0.68, 1.0, 0.72, 0.88)
		orb_mat.emission_enabled = true
		orb_mat.emission = Color(0.45, 0.96, 0.55)
		orb_mat.emission_energy_multiplier = 1.65
		orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for oi in range(3):
			var orb := MeshInstance3D.new()
			orb.add_to_group("no_painterly")
			var om := SphereMesh.new(); om.radius = 0.075; om.height = 0.15; om.radial_segments = 10
			orb.mesh = om
			var ang := float(oi) * 2.1 + 0.5
			orb.position = Vector3(cos(ang) * 0.68, 1.20 + float(oi) * 0.22, sin(ang) * 0.36 - 0.10)
			orb.material_override = orb_mat
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			glb.add_child(orb)
	elif class_id == "trojan":
		# v12: Ombreiras pesadas bronze-carmesim destacando silhueta tanque
		var p_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.66, 0.26, 0.20), quality)
		var g_mat := VisualSceneryBuilder.make_painterly_mat(Color(0.90, 0.72, 0.30), quality)
		for sgn in [-1.0, 1.0]:
			var pauldron := MeshInstance3D.new()
			var pm := SphereMesh.new(); pm.radius = 0.24; pm.height = 0.30; pm.radial_segments = 10
			pauldron.mesh = pm
			pauldron.position = Vector3(sgn * 0.44, 0.96, 0.0)
			pauldron.scale = Vector3(1.15, 0.88, 1.05)
			pauldron.material_override = p_mat
			glb.add_child(pauldron)
			var spike := MeshInstance3D.new()
			var spm := CylinderMesh.new(); spm.top_radius = 0.0; spm.bottom_radius = 0.055; spm.height = 0.22; spm.radial_segments = 6
			spike.mesh = spm
			spike.position = Vector3(sgn * 0.56, 1.12, 0.0)
			spike.rotation.z = -sgn * 0.45
			# v16: Par de chifres curvos de gladiador bronze-dourado no elmo (silhueta 100% distinta do Guerreiro!)
			var horn_b := MeshInstance3D.new()
			var hbm := CylinderMesh.new(); hbm.top_radius = 0.055; hbm.bottom_radius = 0.095; hbm.height = 0.32; hbm.radial_segments = 8
			horn_b.mesh = hbm
			horn_b.position = Vector3(sgn * 0.50, 2.02, 0.06)
			horn_b.rotation = Vector3(-0.18, 0.0, -sgn * 0.95)
			horn_b.material_override = g_mat
			glb.add_child(horn_b)
			var horn_t := MeshInstance3D.new()
			var htm := CylinderMesh.new(); htm.top_radius = 0.0; htm.bottom_radius = 0.055; htm.height = 0.30; htm.radial_segments = 8
			horn_t.mesh = htm
			horn_t.position = Vector3(sgn * 0.66, 2.24, 0.10)
			horn_t.rotation = Vector3(-0.28, 0.0, -sgn * 0.24)
			horn_t.material_override = g_mat
			glb.add_child(horn_t)
			spike.material_override = g_mat
			glb.add_child(spike)


static func _clips_for_profile(profile: String, model_path: String) -> Dictionary:
	var is_skel := "Skeleton" in model_path
	var base := {
		"idle": "Idle_Combat" if is_skel else "Idle",
		"walk": "Walking_A",
		"run": "Running_A",
		"attack": "1H_Melee_Attack_Slice_Horizontal",
		"hit": "Hit_A",
		"death": "Death_A",
		"spawn": "Spawn_Ground_Skeletons" if is_skel else "",
	}
	match profile:
		"trojan", "ninja":
			base["attack"] = "Dualwield_Melee_Attack_Slice"
			base["run"] = "Running_B"
		"archer":
			base["attack"] = "1H_Ranged_Shoot"
		"taoist":
			base["attack"] = "Spellcast_Shoot"
		"zumbi":
			base["walk"] = "Walking_D_Skeletons"
			base["attack"] = "1H_Melee_Attack_Chop"
		"goblin":
			base["run"] = "Running_C"
			base["attack"] = "1H_Melee_Attack_Stab"
		"demonio", "demônio":
			base["attack"] = "Spellcast_Raise"
		"cavaleiro negro", "boss":
			base["attack"] = "2H_Melee_Attack_Chop"
	return base


static func attach_hero_skin(target: Node3D, class_id: String = "warrior", quality: int = 2, is_lobby: bool = false) -> Node3D:
	if not is_instance_valid(target):
		return null
	var existing := target.get_node_or_null(SKIN_NODE_NAME)
	if existing != null:
		if existing.get("tracked_class") == class_id:
			return existing as Node3D
		existing.name = "_OldSkin"
		existing.queue_free()

	_hide_placeholders(target)
	var anim: Node3D = _Animator.new()
	anim.name = SKIN_NODE_NAME
	anim.set("is_hero", true)
	anim.set("is_lobby", is_lobby)
	anim.set("tracked_class", class_id)
	anim.set("quality_preset", quality)
	anim.position.y = 0.24 if is_lobby else -0.50
	target.add_child(anim)

	var loaded := _try_load_glb(class_id)
	if not loaded.is_empty():
		var glb: Node3D = loaded["node"]
		var gpath: String = loaded["path"]
		_customize_loadout(glb, class_id)
		# v9: Escala calibrada para ótima leitura na câmera de Combate e Lobby
		var norm := 0.86 if "Mage" in gpath else 0.90
		if is_lobby:
			norm *= 1.04
			glb.rotation.y = 0.0
		else:
			glb.rotation.y = PI
		var prop := Vector3(norm, norm, norm)
		if class_id == "ninja":
			prop = Vector3(norm * 0.90, norm * 1.00, norm * 0.90)
		elif class_id == "trojan":
			prop = Vector3(norm * 1.04, norm * 1.02, norm * 1.02)
		glb.scale = prop
		_attach_class_accessories(glb, class_id, quality)
		anim.add_child(glb)

		var tint := _hero_tint(class_id)
		_apply_painterly_preserving_textures(glb, tint, quality, anim, _hero_rim(class_id), 0.88, true)
		_attach_hero_class_signature_v18(glb, class_id, quality)
		if not is_lobby:
			_attach_ground_ring(anim, 0.72, 0.84, Color(1.0, 0.88, 0.44, 0.82), true, "HeroGroundRing")

		var aps := glb.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty():
			anim.call("bind_animation_player", aps[0] as AnimationPlayer, _clips_for_profile(class_id, gpath))
		_attach_shadow(target, 0.70)
		return anim

	# Fallback procedural simples caso res://assets não exista
	_build_fallback_capsule(anim, _hero_tint(class_id), 1.6)
	_attach_shadow(target, 0.65)
	return anim


static func attach_enemy_skin(target: Node3D, variety: String = "Zumbi", is_boss: bool = false, quality: int = 2) -> Node3D:
	if not is_instance_valid(target):
		return null
	var vkey := variety.to_lower().strip_edges()
	var existing := target.get_node_or_null(SKIN_NODE_NAME)
	if existing != null:
		if existing.get("tracked_variety") == vkey and bool(existing.get("is_boss")) == is_boss:
			return existing as Node3D
		existing.name = "_OldSkin"
		existing.queue_free()

	_hide_placeholders(target)
	var anim: Node3D = _Animator.new()
	anim.name = SKIN_NODE_NAME
	anim.set("is_hero", false)
	anim.set("is_boss", is_boss)
	anim.set("tracked_variety", vkey)
	anim.set("quality_preset", quality)
	anim.position.y = -0.50
	target.add_child(anim)

	var lookup_key := "boss" if is_boss else vkey
	var loaded := _try_load_glb(lookup_key)
	if loaded.is_empty():
		loaded = _try_load_glb("zumbi")

	if not loaded.is_empty():
		var glb: Node3D = loaded["node"]
		var gpath: String = loaded["path"]
		_customize_loadout(glb, "boss" if is_boss else vkey)
		var norm := 0.84
		if is_boss: norm = 1.28
		elif "goblin" in vkey: norm = 0.70
		elif "dem" in vkey: norm = 0.88
		elif "cavaleiro" in vkey: norm = 0.96
		glb.scale = Vector3(norm, norm, norm)
		anim.add_child(glb)

		var tint := _enemy_tint(vkey, is_boss)
		var rim := _enemy_rim(vkey, is_boss)
		var keep_skin := ("Knight" in gpath) or ("Mage" in gpath)
		var is_undead := ("Skeleton" in gpath) and not is_boss
		var rim_s := 0.88 if is_boss else (0.56 if is_undead else 0.72)
		var sock_ao := 0.82 if is_undead else 0.0
		if is_boss:
			_attach_boss_regalia(glb, quality)
		elif is_undead:
			_attach_enemy_variety_gear(glb, target, vkey, quality)
		_apply_painterly_preserving_textures(glb, tint, quality, anim, rim, rim_s, keep_skin, sock_ao)

		var aps := glb.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty():
			anim.call("bind_animation_player", aps[0] as AnimationPlayer, _clips_for_profile("boss" if is_boss else vkey, gpath))

		if not is_boss:
			# v18: Anel de solo compacto e delicado para evitar sobreposição visual em hordas densas
			var r_rad := 0.42 if "cavaleiro" in vkey else (0.33 if "goblin" in vkey else 0.37)
			_attach_ground_ring(anim, r_rad, r_rad + 0.056, _enemy_ring_color(vkey), false, "EnemyGroundRing")

		if is_boss:
			# v15: Halo duplo ígneo elegante do Boss (anel externo âmbar aditivo + anel interno carmesim, sem contorno preto!)
			var aura := MeshInstance3D.new()
			aura.name = "BossOuterAura"
			aura.add_to_group("no_painterly")
			var atm := TorusMesh.new(); atm.inner_radius = 1.08; atm.outer_radius = 1.19; atm.rings = 32; atm.ring_segments = 6
			aura.mesh = atm
			var am := StandardMaterial3D.new()
			am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			am.albedo_color = Color(1.0, 0.56, 0.16, 0.86)
			am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			am.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			aura.material_override = am
			aura.position.y = 0.055
			aura.scale = Vector3(1.0, 0.08, 1.0)
			aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			anim.add_child(aura)
			anim.set("aura_ring", aura)
			var inner_a := MeshInstance3D.new()
			inner_a.name = "BossInnerAura"
			inner_a.add_to_group("no_painterly")
			var itm := TorusMesh.new(); itm.inner_radius = 0.84; itm.outer_radius = 0.92; itm.rings = 24; itm.ring_segments = 6
			inner_a.mesh = itm
			inner_a.position.y = 0.068
			inner_a.scale = Vector3(1.0, 0.08, 1.0)
			var imat := StandardMaterial3D.new()
			imat.albedo_color = Color(1.0, 0.24, 0.10, 0.78)
			imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			imat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			imat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			inner_a.material_override = imat
			inner_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			anim.add_child(inner_a)
			# v16: Brasas ígneas dourado-carmesim subindo da aura do Boss (capped: 8 MED / 14 HIGH, 0 LOW)
			if quality >= 1:
				var eimg := Image.create(16, 16, false, Image.FORMAT_RGBA8)
				for ey in range(16):
					for ex in range(16):
						var dx := (float(ex) / 15.0) * 2.0 - 1.0
						var dy := (float(ey) / 15.0) * 2.0 - 1.0
						var ea := pow(clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0), 2.2)
						eimg.set_pixel(ex, ey, Color(1.0, 0.68, 0.22, ea))
				var etex := ImageTexture.create_from_image(eimg)
				var embers := CPUParticles3D.new()
				embers.name = "BossAuraEmbers"
				embers.add_to_group("no_painterly")
				embers.amount = 14 if quality >= 2 else 8
				embers.lifetime = 2.0
				embers.preprocess = 1.0
				embers.position = Vector3(0.0, 0.25, 0.0)
				embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
				embers.emission_ring_radius = 1.05
				embers.emission_ring_inner_radius = 0.72
				embers.emission_ring_height = 0.15
				embers.direction = Vector3(0.0, 1.0, 0.0)
				embers.spread = 22.0
				embers.gravity = Vector3(0.0, 0.25, 0.0)
				embers.initial_velocity_min = 0.55
				embers.initial_velocity_max = 1.15
				embers.scale_amount_min = 0.65
				embers.scale_amount_max = 1.30
				var eqm := QuadMesh.new(); eqm.size = Vector2(0.11, 0.11)
				var emm := StandardMaterial3D.new()
				emm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				emm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
				emm.albedo_texture = etex
				emm.albedo_color = Color(1.0, 0.66, 0.22, 0.92)
				emm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				emm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				emm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				eqm.material = emm
				embers.mesh = eqm
				anim.add_child(embers)
			if quality >= 1:
				var bp := CPUParticles3D.new()
				bp.name = "BossEmbers"
				bp.amount = 26 if quality >= 2 else 12
				bp.lifetime = 1.65
				bp.preprocess = 1.0
				bp.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
				bp.emission_ring_radius = 1.22
				bp.emission_ring_inner_radius = 0.55
				bp.emission_ring_height = 0.2
				bp.direction = Vector3(0.0, 1.0, 0.0)
				bp.spread = 18.0
				bp.initial_velocity_min = 0.75
				bp.initial_velocity_max = 1.45
				bp.gravity = Vector3(0.0, 0.3, 0.0)
				var bgrad := Gradient.new()
				bgrad.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
				bgrad.colors = PackedColorArray([
					Color(1.0, 0.84, 0.34, 0.0),
					Color(1.0, 0.64, 0.16, 0.90),
					Color(0.96, 0.38, 0.08, 0.68),
					Color(0.72, 0.18, 0.04, 0.0),
				])
				bp.color_ramp = bgrad
				bp.scale_amount_min = 0.6
				bp.scale_amount_max = 1.25
				var bqm := QuadMesh.new(); bqm.size = Vector2(0.32, 0.32)
				var bmat := StandardMaterial3D.new()
				bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				bmat.vertex_color_use_as_albedo = true
				bmat.albedo_texture = DuskRiftVFX._get_ember_texture()
				bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
				bqm.material = bmat
				bp.mesh = bqm
				bp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bp.position.y = 0.25
				anim.add_child(bp)
			if quality >= 2:
				var bl := OmniLight3D.new()
				bl.position = Vector3(0.0, 1.6, 0.0)
				bl.light_color = Color(1.0, 0.52, 0.18)
				bl.light_energy = 1.35
				bl.omni_range = 5.2
				bl.shadow_enabled = false
				anim.add_child(bl)

		_attach_shadow(target, 0.85 if is_boss else 0.58)
		anim.call("start_spawn_dissolve", 0.32)
		var fx_scr := load("res://scripts/visual/VisualFX.gd")
		if fx_scr != null:
			fx_scr.call("play", "spawn_portal", target.global_position, {"color": Color(1.0, 0.52, 0.20) if is_boss else Color(1.0, 0.80, 0.34)})
		return anim

	_build_fallback_capsule(anim, _enemy_tint(vkey, is_boss), 2.1 if is_boss else 1.5)
	_attach_shadow(target, 0.65)
	return anim


static func _hero_tint(cls: String) -> Color:
	match cls:
		"trojan": return Color(1.08, 0.88, 0.80) # bronze-carmesim quente
		"archer": return Color(0.56, 0.96, 0.62) # túnica/capa verde-floresta (pele protegida)
		"taoist": return Color(0.96, 0.92, 1.08) # místico azul-violeta
		"ninja":  return Color(0.68, 0.70, 0.80) # sombrio/índigo escuro
		_:        return Color(0.98, 1.00, 1.04) # aço-prata heróico


static func _enemy_rim(vkey: String, is_boss: bool) -> Color:
	if is_boss: return Color(1.0, 0.62, 0.18)
	if "esqueleto" in vkey: return Color(0.96, 0.86, 0.66)
	if "goblin" in vkey: return Color(0.58, 0.94, 0.42)
	if "dem" in vkey: return Color(1.0, 0.36, 0.20)
	if "cavaleiro" in vkey: return Color(0.64, 0.68, 1.0)
	return Color(0.76, 0.88, 0.46) # Zumbi verde-oliva legível em agrupamento


static func _enemy_ring_color(vkey: String) -> Color:
	# v18: Opacidade refinada (0.40-0.48) para leitura limpa sem poluição quando inimigos se aglomeram
	if "cavaleiro" in vkey: return Color(0.56, 0.52, 1.0, 0.48)
	if "dem" in vkey: return Color(1.0, 0.36, 0.20, 0.48)
	if "goblin" in vkey: return Color(0.46, 0.86, 0.34, 0.42)
	if "esqueleto" in vkey: return Color(0.90, 0.34, 0.28, 0.42)
	return Color(0.86, 0.30, 0.26, 0.40)


static func _attach_ground_ring(anim: Node3D, r_in: float, r_out: float, col: Color, additive: bool, ring_name: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = ring_name
	mi.add_to_group("no_painterly")
	var tm := TorusMesh.new()
	tm.inner_radius = r_in
	tm.outer_radius = r_out
	tm.rings = 24
	tm.ring_segments = 6
	mi.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = mat
	mi.position.y = 0.045
	mi.scale = Vector3(1.0, 0.08, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anim.add_child(mi)


static func _enemy_tint(vkey: String, is_boss: bool) -> Color:
	if is_boss: return Color(1.12, 0.58, 0.36)
	if "esqueleto" in vkey: return Color(0.84, 0.79, 0.70) # osso envelhecido legível
	if "goblin" in vkey: return Color(0.62, 0.86, 0.50)
	if "dem" in vkey: return Color(1.10, 0.48, 0.42)
	if "cavaleiro" in vkey: return Color(0.58, 0.52, 0.84)
	return Color(0.66, 0.74, 0.54) # Zumbi oliva-terroso sem verde-limão lavado


static func _build_fallback_capsule(parent: Node3D, col: Color, h: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.radius = 0.34; cm.height = h
	mi.mesh = cm
	mi.position.y = h * 0.5
	var m := StandardMaterial3D.new(); m.albedo_color = col
	mi.material_override = m
	parent.add_child(mi)


static func _attach_shadow(target: Node3D, radius: float) -> void:
	var sb_s := load("res://scripts/visual/VisualSceneryBuilder.gd")
	if sb_s != null:
		sb_s.call("attach_contact_shadow", target, radius)


static func _hero_rim(cls: String) -> Color:
	# v17: Rim light painterly distinto por classe para leitura imediata de silhueta no Lobby e Combate
	var c := cls.to_lower()
	if "archer" in c or "arqueiro" in c: return Color(0.84, 0.98, 0.64)
	if "mage" in c or "mago" in c or "water" in c: return Color(0.68, 0.86, 1.0)
	if "ninja" in c or "assassin" in c: return Color(0.58, 0.84, 1.0)
	if "tao" in c: return Color(0.76, 1.0, 0.78)
	return Color(1.0, 0.90, 0.52)


static func _attach_enemy_variety_gear(glb: Node3D, target: Node3D, vkey: String, quality: int) -> void:
	# v17: Variedade artesanal de equipamento por instância de esqueleto (elmos de ferro, broquéis, ombreiras)
	var h := int(abs(target.get_instance_id())) % 4
	if "goblin" in vkey:
		return
	var iron_m := VisualSceneryBuilder.make_painterly_mat(Color(0.30, 0.33, 0.38), quality, {"metallic_sheen": 0.65, "height_ao_strength": 0.25})
	var wood_m := VisualSceneryBuilder.make_painterly_mat(Color(0.46, 0.32, 0.20), quality, {"height_ao_strength": 0.22})
	var cloth_m := VisualSceneryBuilder.make_painterly_mat(Color(0.58, 0.20, 0.16), quality, {"height_ao_strength": 0.20})

	if h == 0 or h == 2:
		# Elmo de ferro batido com aba e pequenos chifres/rebites no crânio
		var helm := Node3D.new()
		helm.name = "EnemyIronHelm"
		helm.position = Vector3(0.0, 1.62, 0.0)
		glb.add_child(helm)
		var cap := MeshInstance3D.new()
		var cm := SphereMesh.new(); cm.radius = 0.36; cm.height = 0.34; cm.radial_segments = 10
		cap.mesh = cm; cap.scale = Vector3(1.04, 0.68, 1.06); cap.position.y = 0.10; cap.material_override = iron_m
		helm.add_child(cap)
		var rim := MeshInstance3D.new()
		var rm := TorusMesh.new(); rm.inner_radius = 0.32; rm.outer_radius = 0.38; rm.rings = 14; rm.ring_segments = 6
		rim.mesh = rm; rim.position.y = 0.02; rim.scale = Vector3(1.0, 0.55, 1.0); rim.material_override = iron_m
		helm.add_child(rim)
		if h == 0:
			for sgn in [-1.0, 1.0]:
				var horn := MeshInstance3D.new()
				var hm := CylinderMesh.new(); hm.top_radius = 0.015; hm.bottom_radius = 0.055; hm.height = 0.24; hm.radial_segments = 6
				horn.mesh = hm; horn.position = Vector3(sgn * 0.34, 0.16, 0.02); horn.rotation.z = -sgn * 0.72
				horn.material_override = VisualSceneryBuilder.make_painterly_mat(Color(0.76, 0.72, 0.60), quality)
				helm.add_child(horn)
	if h == 1 or h == 2:
		# Broquel de madeira e ferro no braço esquerdo
		var buckler := Node3D.new()
		buckler.name = "EnemyBuckler"
		buckler.position = Vector3(-0.44, 0.70, 0.16)
		buckler.rotation = Vector3(0.15, -0.45, 0.12)
		glb.add_child(buckler)
		var disc := MeshInstance3D.new()
		var dm := CylinderMesh.new(); dm.top_radius = 0.28; dm.bottom_radius = 0.28; dm.height = 0.06; dm.radial_segments = 10
		disc.mesh = dm; disc.rotation.x = PI * 0.5; disc.material_override = wood_m
		buckler.add_child(disc)
		var boss_b := MeshInstance3D.new()
		var bm := SphereMesh.new(); bm.radius = 0.09; bm.height = 0.12; bm.radial_segments = 8
		boss_b.mesh = bm; boss_b.position.z = 0.04; boss_b.material_override = iron_m
		buckler.add_child(boss_b)
	if h == 1:
		# Ombreira de pano rasgado carmesim no ombro direito
		var wrap := MeshInstance3D.new()
		wrap.name = "EnemyShoulderWrap"
		var wm := SphereMesh.new(); wm.radius = 0.19; wm.height = 0.22; wm.radial_segments = 8
		wrap.mesh = wm; wrap.position = Vector3(0.32, 1.16, -0.02); wrap.scale = Vector3(1.15, 0.72, 1.05); wrap.material_override = cloth_m
		glb.add_child(wrap)


static func _attach_boss_regalia(glb: Node3D, quality: int) -> void:
	# v17: Insígnias épicas de Raid Boss — coroa de obsidiana/ouro, ombreiras ígneas e manto de guerra carmesim
	var reg := Node3D.new()
	reg.name = "BossEpicRegalia"
	glb.add_child(reg)
	var obs_m := VisualSceneryBuilder.make_painterly_mat(Color(0.52, 0.16, 0.12), quality, {"metallic_sheen": 0.74, "specular_strength": 0.36})
	var gold_m := VisualSceneryBuilder.make_painterly_mat(Color(0.92, 0.72, 0.26), quality, {"metallic_sheen": 0.88})
	var cape_m := VisualSceneryBuilder.make_painterly_mat(Color(0.56, 0.12, 0.12), quality, {"height_ao_strength": 0.28})
	var rune_m := StandardMaterial3D.new()
	rune_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rune_m.albedo_color = Color(1.0, 0.68, 0.22, 0.95)
	rune_m.emission_enabled = true
	rune_m.emission = Color(1.0, 0.48, 0.10)
	rune_m.emission_energy_multiplier = 2.4

	# Manto de guerra carmesim nas costas
	var cape := MeshInstance3D.new()
	var cpm := PrismMesh.new(); cpm.size = Vector3(0.98, 1.18, 0.16)
	cape.mesh = cpm; cape.position = Vector3(0.0, 0.56, -0.34); cape.rotation.x = 0.22; cape.material_override = cape_m
	reg.add_child(cape)

	# Ombreiras pontiagudas com runas incandescentes
	for sgn in [-1.0, 1.0]:
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.20; sm.height = 0.28; sm.radial_segments = 10
		sp.mesh = sm; sp.position = Vector3(sgn * 0.44, 0.88, -0.02); sp.scale = Vector3(1.15, 0.78, 1.05); sp.rotation.z = -sgn * 0.25; sp.material_override = obs_m
		reg.add_child(sp)
		var gem := MeshInstance3D.new()
		gem.add_to_group("no_painterly")
		var gm := SphereMesh.new(); gm.radius = 0.065; gm.height = 0.13; gm.radial_segments = 8
		gem.mesh = gm; gem.position = Vector3(sgn * 0.46, 0.88, 0.14); gem.material_override = rune_m
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reg.add_child(gem)

	# Coroa dourada/obsidiana no topo do elmo
	for ci in range(3):
		var spike := MeshInstance3D.new()
		var skm := PrismMesh.new(); skm.size = Vector3(0.11, 0.28 + (0.08 if ci == 1 else 0.0), 0.10)
		spike.mesh = skm
		spike.position = Vector3(float(ci - 1) * 0.18, 2.08, 0.08)
		spike.rotation.z = float(1 - ci) * 0.22
		spike.material_override = gold_m
		reg.add_child(spike)

	# v19: Halo-crista dorsal em obsidiana e ouro incandescente elevando a silhueta de Raid Boss
	if quality >= 1:
		var halo := MeshInstance3D.new()
		halo.name = "BossDreadHaloV19"
		halo.add_to_group("no_painterly")
		var hm := TorusMesh.new(); hm.inner_radius = 0.44; hm.outer_radius = 0.50; hm.rings = 18; hm.ring_segments = 8
		halo.mesh = hm
		halo.position = Vector3(0.0, 1.82, -0.26)
		halo.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		halo.material_override = rune_m
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reg.add_child(halo)


static func _attach_hero_class_signature_v18(glb: Node3D, cls: String, quality: int) -> void:
	# v18: Detalhes exclusivos de silhueta e brilho por classe de herói (zero impacto em gameplay, respeita quality caps)
	if glb.has_node("HeroSignatureV18"):
		return
	var sig := Node3D.new()
	sig.name = "HeroSignatureV18"
	glb.add_child(sig)

	var c := cls.to_lower()
	if c == "mage" or c == "taoist":
		# Runas/talismãs arcanos orbitando suavemente atrás dos ombros (azul-violeta p/ Mago, jade-ouro p/ Taoísta)
		if quality >= 1:
			var orb_col := Color(0.46, 0.78, 1.0, 0.92) if c == "mage" else Color(0.48, 0.96, 0.68, 0.92)
			var om := StandardMaterial3D.new()
			om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			om.albedo_color = orb_col
			om.emission_enabled = true
			om.emission = orb_col
			om.emission_energy_multiplier = 1.9
			for oi in range(3):
				var ang := float(oi) * TAU / 3.0 + 0.4
				var rune := MeshInstance3D.new()
				rune.add_to_group("no_painterly")
				var rm := PrismMesh.new(); rm.size = Vector3(0.085, 0.14, 0.085)
				rune.mesh = rm
				rune.position = Vector3(cos(ang) * 0.46, 1.48 + sin(ang * 2.0) * 0.08, -0.26 + sin(ang) * 0.14)
				rune.rotation = Vector3(0.2, ang, 0.35)
				rune.material_override = om
				rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sig.add_child(rune)
	elif c == "ninja":
		# Pontas flutuantes do cachecol índigo-ciano atrás da nuca + brilho sutil de shuriken na cintura
		var scarf_m := VisualSceneryBuilder.make_painterly_mat(Color(0.14, 0.24, 0.46), quality, {"rim_color": Color(0.38, 0.88, 1.0), "rim_strength": 0.75})
		for si in [-1.0, 1.0]:
			var tail := MeshInstance3D.new()
			var tm := CylinderMesh.new(); tm.top_radius = 0.045; tm.bottom_radius = 0.022; tm.height = 0.52; tm.radial_segments = 6
			tail.mesh = tm
			tail.position = Vector3(si * 0.11, 1.24, -0.28)
			tail.rotation = Vector3(0.52, si * 0.18, si * 0.24)
			tail.scale = Vector3(1.2, 1.0, 0.38)
			tail.material_override = scarf_m
			sig.add_child(tail)
		var shuri := MeshInstance3D.new()
		shuri.add_to_group("no_painterly")
		var shm := TorusMesh.new(); shm.inner_radius = 0.04; shm.outer_radius = 0.085; shm.rings = 8; shm.ring_segments = 6
		shuri.mesh = shm; shuri.position = Vector3(0.22, 0.78, 0.14); shuri.rotation.x = PI * 0.5
		var sh_m := StandardMaterial3D.new()
		sh_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sh_m.albedo_color = Color(0.45, 0.94, 1.0)
		sh_m.emission_enabled = true; sh_m.emission = Color(0.32, 0.86, 1.0); sh_m.emission_energy_multiplier = 1.6
		shuri.material_override = sh_m
		sig.add_child(shuri)
	elif c == "archer":
		# Fecho dourado élfico no peito + pena esmeralda-dourada no chapéu para leitura de silhueta à distância
		var gold_m := VisualSceneryBuilder.make_painterly_mat(Color(0.88, 0.70, 0.28), quality, {"metallic_sheen": 0.85})
		var brooch := MeshInstance3D.new()
		var bm := SphereMesh.new(); bm.radius = 0.068; bm.height = 0.12; bm.radial_segments = 8; bm.rings = 4
		brooch.mesh = bm; brooch.position = Vector3(0.0, 1.08, 0.24); brooch.scale = Vector3(1.1, 1.1, 0.5)
		brooch.material_override = gold_m
		sig.add_child(brooch)
		# v19: Pena esmeralda-dourada inclinada no chapéu para silhueta inconfundível de Arqueiro
		var plume := MeshInstance3D.new()
		var plm := PrismMesh.new(); plm.size = Vector3(0.08, 0.42, 0.04)
		plume.mesh = plm; plume.position = Vector3(0.26, 1.88, -0.06); plume.rotation = Vector3(-0.22, 0.35, -0.46)
		plume.material_override = VisualSceneryBuilder.make_painterly_mat(Color(0.24, 0.78, 0.46), quality, {"rim_color": Color(1.0, 0.86, 0.36), "rim_strength": 0.9})
		sig.add_child(plume)
	else:
		# Guerreiro / Troiano: broche solar dourado + filete ornamental nos ombros
		var gold_m := VisualSceneryBuilder.make_painterly_mat(Color(0.92, 0.74, 0.30), quality, {"metallic_sheen": 0.88, "specular_strength": 0.45})
		for wsgn in [-1.0, 1.0]:
			var trim := MeshInstance3D.new()
			var trm := TorusMesh.new(); trm.inner_radius = 0.11; trm.outer_radius = 0.145; trm.rings = 12; trm.ring_segments = 6
			trim.mesh = trm
			trim.position = Vector3(wsgn * 0.28, 1.08, 0.02)
			trim.rotation = Vector3(0.0, 0.0, wsgn * 0.72)
			trim.material_override = gold_m
			sig.add_child(trim)
