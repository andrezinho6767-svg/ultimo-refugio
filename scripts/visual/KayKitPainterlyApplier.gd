class_name KayKitPainterlyApplier
extends RefCounted

## v2 — Converte materiais StandardMaterial3D/ORMMaterial3D de modelos KayKit
## (e placeholders 3D) para shaders painterly/WoW-like, preservando a textura
## de paleta/atlas, cor de albedo, emissão e alpha scissor.
##
## API de spawn (igual à v1, compatível com as chamadas já integradas):
##   KayKitPainterlyApplier.apply_to_node(model)
##   KayKitPainterlyApplier.apply_to_node(enemy, {"tint_override": cor})
##   KayKitPainterlyApplier.apply_to_node(boss, {"rim_color": cor, "rim_strength": 0.75})
##
## Novidades v2:
## - Idempotente: materiais já convertidos não são convertidos de novo.
##   Se o material de origem for trocado por um StandardMaterial3D novo
##   (ex.: Enemy.apply_variety), ele é convertido normalmente.
## - Guarda o material original (meta) para permitir reaplicar/restaurar.
## - Ignora partículas, Label3D/Sprite3D, materiais transparentes, UI e nós
##   marcados com o grupo "no_painterly" ou meta "no_painterly".
## - Suporta MultiMeshInstance3D, material_override e surface overrides.
## - Paleta compartilhada via VisualArtDirection.
##
## Novidades v3:
## - Outline só em PERSONAGENS (jogador, inimigos, chefe, herói do lobby).
##   Props, cenário e chão ficam sem contorno para não parecerem blocos.
##   Opção nova: outline_mode = "characters" (padrão) | "all" | "none".
## - Qualidade padrão MEDIUM quando o Settings não define graphics_quality.
## - Material de fallback visível quando um material está faltando/quebrado
##   (nunca fica rosa/preto por falta de material).
## - MultiMesh pesado: limita instâncias visíveis, define visibility_range e
##   desliga sombra de props pequenos/folhagem.

enum QualityPreset {
	LOW = 0,
	MEDIUM = 1,
	HIGH = 2,
	ULTRA = 3,
}

const SHADER_PAINTERLY_PATH := "res://shaders/kaykit_painterly.gdshader"
const SHADER_FOLIAGE_PATH := "res://shaders/autumn_foliage.gdshader"
const TOON_RAMP_PATH := "res://materials/toon_ramp_painterly.tres"
const OUTLINE_MAT_PATH := "res://materials/mat_outline_soft.tres"

const META_ORIGINAL := &"painterly_original_material"
const META_CONVERTED := &"painterly_converted_material"
const META_SKIP := &"no_painterly"
const GROUP_SKIP := &"no_painterly"
const GROUP_STYLED := &"painterly_styled"
const GROUP_OUTLINE := &"painterly_outline"

const CHARACTER_GROUPS: PackedStringArray = ["player", "enemies", "enemy", "boss", "hero", "heroes", "character", "characters"]
const CHARACTER_KEYWORDS: PackedStringArray = [
	"player", "hero", "enemy", "boss", "character", "knight", "barbarian", "mage", "rogue",
	"skeleton", "zombie", "goblin", "demon", "heroi", "inimigo", "chefe", "personagem"
]
const SMALL_PROP_KEYWORDS: PackedStringArray = [
	"grass", "flower", "bush", "leaf", "leaves", "foliage", "pebble", "rock_small", "mushroom",
	"grama", "flor", "arbusto", "folha", "pedra_pequena"
]

## Limites de MultiMesh (v3)
const MULTIMESH_MAX_VISIBLE := 2500
const MULTIMESH_VISIBILITY_END := 90.0
const MULTIMESH_VISIBILITY_MARGIN := 12.0

const FOLIAGE_KEYWORDS: PackedStringArray = [
	"leaf", "leaves", "foliage", "canopy", "bush", "hedge", "shrub",
	"folha", "folhas", "folhagem", "copa", "arbusto", "tree_top"
]

const EXCLUDE_OUTLINE_KEYWORDS: PackedStringArray = [
	"ground", "terrain", "floor", "water", "vfx", "particle", "wing", "aura", "shadow"
]

const DEFAULT_SKIP_NODES: PackedStringArray = ["Ground", "DuskRiftVFX", "WorldEnvironment"]

static var _shader_painterly: Shader
static var _shader_foliage: Shader
static var _toon_ramp: Texture2D
static var _outline_mat: Material
static var _material_cache: Dictionary = {}


static func clear_cache() -> void:
	_material_cache.clear()


static func get_current_quality(tree: SceneTree) -> int:
	if tree == null or tree.root == null:
		return QualityPreset.MEDIUM

	var settings_node: Node = tree.root.get_node_or_null("Settings")
	if settings_node == null:
		settings_node = tree.root.get_node_or_null("SettingsManager")
	if settings_node == null:
		return QualityPreset.MEDIUM

	if "graphics_quality" in settings_node:
		var val: Variant = settings_node.get("graphics_quality")
		if val is int or val is float:
			return clampi(int(val), QualityPreset.LOW, QualityPreset.ULTRA)
		if val is String:
			match (val as String).to_lower():
				"low", "baixo":
					return QualityPreset.LOW
				"medium", "medio", "médio":
					return QualityPreset.MEDIUM
				"ultra", "max", "máximo":
					return QualityPreset.ULTRA
				_:
					return QualityPreset.HIGH

	return QualityPreset.MEDIUM


## Aplica o estilo painterly recursivamente em todos os MeshInstance3D /
## MultiMeshInstance3D sob 'root' (incluindo o próprio 'root').
## Opções (Dictionary), todas opcionais e iguais às da v1:
## - enable_outline (bool): outline suave via next_pass (padrão: qualidade >= MEDIUM)
## - force_foliage (bool): força shader de folhagem de outono
## - detect_foliage (bool): detecta folhagem por nome (padrão: true)
## - enable_wind (bool): vento sutil em props que não são folhagem (padrão: false)
## - tint_override (Color): multiplica a cor base (variedade de inimigos)
## - rim_color (Color) / rim_strength (float): rim light personalizado
## - skip_nodes (PackedStringArray ou Array): nomes de nós a ignorar
## - quality (int): força um QualityPreset (senão lê do Settings)
## Novas opções v2:
## - include_transparent (bool): converte também materiais com alpha (padrão: false)
## - force_reapply (bool): reconverte mesmo se já estiver convertido (padrão: false)
static func apply_to_node(root: Node, options: Dictionary = {}) -> int:
	if root == null or not is_instance_valid(root):
		return 0

	_ensure_resources()
	if _shader_painterly == null:
		push_warning("KayKitPainterlyApplier: shader não encontrado em %s" % SHADER_PAINTERLY_PATH)
		return 0

	var tree: SceneTree = root.get_tree() if root.is_inside_tree() else null
	var quality: int = _to_quality(options.get("quality", get_current_quality(tree)))
	var ctx: Dictionary = _build_context(options, quality)

	var converted_count: int = 0
	var stack: Array[Node] = [root]

	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node == null or not is_instance_valid(node):
			continue
		if _should_skip_subtree(node, ctx):
			continue

		if node is MeshInstance3D or node is MultiMeshInstance3D:
			converted_count += _convert_geometry(node as GeometryInstance3D, ctx)

		for child in node.get_children():
			stack.append(child)

	return converted_count


## Restaura os materiais originais guardados pelo applier (útil para depuração
## ou para alternar o estilo). Retorna quantos slots foram restaurados.
static func restore_node(root: Node) -> int:
	if root == null or not is_instance_valid(root):
		return 0
	var restored: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is GeometryInstance3D:
			var gi := node as GeometryInstance3D
			if gi.has_meta(META_CONVERTED) and gi.material_override == gi.get_meta(META_CONVERTED):
				var orig_override: Variant = gi.get_meta(META_ORIGINAL) if gi.has_meta(META_ORIGINAL) else null
				gi.material_override = orig_override as Material if orig_override is Material else null
				gi.remove_meta(META_CONVERTED)
				gi.remove_meta(META_ORIGINAL)
				restored += 1
			if node is MeshInstance3D:
				var mi := node as MeshInstance3D
				if mi.mesh != null:
					for i in range(mi.mesh.get_surface_count()):
						var key_conv: String = "%s_%d" % [META_CONVERTED, i]
						var key_orig: String = "%s_%d" % [META_ORIGINAL, i]
						if mi.has_meta(key_conv) and mi.get_surface_override_material(i) == mi.get_meta(key_conv):
							# O override original pode ser null (material vinha da propria malha).
							var orig: Variant = mi.get_meta(key_orig) if mi.has_meta(key_orig) else null
							mi.set_surface_override_material(i, orig as Material if orig is Material else null)
							mi.remove_meta(key_conv)
							mi.remove_meta(key_orig)
							restored += 1
			gi.remove_from_group(GROUP_STYLED)
		for child in node.get_children():
			stack.append(child)
	return restored


static func _to_quality(value: Variant) -> int:
	if value is int or value is float:
		return clampi(int(value), QualityPreset.LOW, QualityPreset.ULTRA)
	return QualityPreset.MEDIUM


static func _build_context(options: Dictionary, quality: int) -> Dictionary:
	var skip: PackedStringArray = DEFAULT_SKIP_NODES
	if options.has("skip_nodes"):
		var raw: Variant = options["skip_nodes"]
		skip = PackedStringArray()
		if raw is PackedStringArray or raw is Array:
			for item in raw:
				skip.append(str(item))
	var default_outline: bool = quality >= QualityPreset.MEDIUM
	var outline_mode: String = str(options.get("outline_mode", "characters")).to_lower()
	if outline_mode not in ["characters", "all", "none"]:
		outline_mode = "characters"
	return {
		"outline_mode": outline_mode,
		"quality": quality,
		"enable_outline": bool(options.get("enable_outline", default_outline)),
		"force_foliage": bool(options.get("force_foliage", false)),
		"detect_foliage": bool(options.get("detect_foliage", true)),
		"enable_wind": bool(options.get("enable_wind", false)),
		"include_transparent": bool(options.get("include_transparent", false)),
		"force_reapply": bool(options.get("force_reapply", false)),
		"skip_nodes": skip,
		"options": options,
	}


static func _should_skip_subtree(node: Node, ctx: Dictionary) -> bool:
	var skip: PackedStringArray = ctx["skip_nodes"]
	if String(node.name) in skip:
		return true
	if node.has_meta(META_SKIP) or node.is_in_group(GROUP_SKIP):
		return true
	if node is GPUParticles3D or node is CPUParticles3D:
		return true
	if node is CanvasItem or node is CanvasLayer:
		return true
	return false


static func _convert_geometry(gi: GeometryInstance3D, ctx: Dictionary) -> int:
	var mesh: Mesh = null
	if gi is MeshInstance3D:
		mesh = (gi as MeshInstance3D).mesh
	elif gi is MultiMeshInstance3D:
		var mm: MultiMesh = (gi as MultiMeshInstance3D).multimesh
		if mm != null:
			mesh = mm.mesh
	if mesh == null:
		return 0

	var detect_foliage: bool = ctx["detect_foliage"]
	var node_is_foliage: bool = ctx["force_foliage"]
	if not node_is_foliage and detect_foliage:
		node_is_foliage = _matches_keywords(String(gi.name), FOLIAGE_KEYWORDS)
		if not node_is_foliage and mesh.resource_name != "":
			node_is_foliage = _matches_keywords(mesh.resource_name, FOLIAGE_KEYWORDS)
		if not node_is_foliage and gi.get_parent() != null:
			node_is_foliage = _matches_keywords(String(gi.get_parent().name), FOLIAGE_KEYWORDS) and _matches_keywords(String(gi.name), PackedStringArray(["leaf", "folha", "top"]))

	var allow_outline: bool = bool(ctx["enable_outline"]) and not node_is_foliage \
		and not _matches_keywords(String(gi.name), EXCLUDE_OUTLINE_KEYWORDS) \
		and not (gi is MultiMeshInstance3D)
	var outline_mode: String = ctx["outline_mode"]
	if outline_mode == "none":
		allow_outline = false
	elif outline_mode == "characters":
		allow_outline = allow_outline and _is_character(gi)

	if gi is MultiMeshInstance3D:
		optimize_multimesh(gi as MultiMeshInstance3D, int(ctx["quality"]), node_is_foliage)

	var count: int = 0

	# 1. material_override tem prioridade sobre tudo (Enemy.gd, BossSpawner.gd, Ground.gd...)
	if gi.material_override != null:
		var src: Material = gi.material_override
		if _is_our_material(src) and not bool(ctx["force_reapply"]):
			return 0
		if _is_our_material(src) and gi.has_meta(META_ORIGINAL):
			src = gi.get_meta(META_ORIGINAL) as Material
		if src is BaseMaterial3D:
			var std := src as BaseMaterial3D
			if _skip_material(std, ctx):
				return 0
			var mat_foliage: bool = node_is_foliage or (detect_foliage and _matches_keywords(std.resource_name, FOLIAGE_KEYWORDS))
			var new_mat: ShaderMaterial = _build_or_get_material(std, mat_foliage, allow_outline and not mat_foliage, ctx)
			gi.set_meta(META_ORIGINAL, std)
			gi.set_meta(META_CONVERTED, new_mat)
			gi.material_override = new_mat
			gi.add_to_group(GROUP_STYLED)
			count += 1
		return count

	# 2. MultiMesh sem override: material da malha (não dá para sobrescrever por superfície)
	if gi is MultiMeshInstance3D:
		var mm_mat: Material = mesh.surface_get_material(0) if mesh.get_surface_count() > 0 else null
		if mm_mat is BaseMaterial3D and not _skip_material(mm_mat as BaseMaterial3D, ctx):
			var std_mm := mm_mat as BaseMaterial3D
			var mm_foliage: bool = node_is_foliage or (detect_foliage and _matches_keywords(std_mm.resource_name, FOLIAGE_KEYWORDS))
			var new_mm: ShaderMaterial = _build_or_get_material(std_mm, mm_foliage, allow_outline and not mm_foliage, ctx)
			gi.set_meta(META_ORIGINAL, null)
			gi.set_meta(META_CONVERTED, new_mm)
			gi.material_override = new_mm
			gi.add_to_group(GROUP_STYLED)
			count += 1
		return count

	# 3. Superfícies (padrão dos .glb KayKit)
	var mi := gi as MeshInstance3D
	var surf_count: int = mesh.get_surface_count()
	for i in range(surf_count):
		var key_conv: String = "%s_%d" % [META_CONVERTED, i]
		var key_orig: String = "%s_%d" % [META_ORIGINAL, i]
		var current: Material = mi.get_surface_override_material(i)
		var src_mat: Material = current

		if _is_our_material(current):
			if not bool(ctx["force_reapply"]):
				continue
			if mi.has_meta(key_orig):
				src_mat = mi.get_meta(key_orig) as Material
		if src_mat == null or _is_our_material(src_mat):
			src_mat = mesh.surface_get_material(i)
			current = null

		# v3: superfície sem material nenhum -> material de fallback visível
		if src_mat == null and current == null and not _is_our_material(mi.get_surface_override_material(i)):
			var fallback := StandardMaterial3D.new()
			fallback.albedo_color = Color(0.72, 0.66, 0.56)
			fallback.roughness = 0.9
			src_mat = fallback

		if src_mat is BaseMaterial3D:
			var std_mat := src_mat as BaseMaterial3D
			if _skip_material(std_mat, ctx):
				continue
			var surf_foliage: bool = node_is_foliage or (detect_foliage and _matches_keywords(std_mat.resource_name, FOLIAGE_KEYWORDS))
			var new_surf: ShaderMaterial = _build_or_get_material(std_mat, surf_foliage, allow_outline and not surf_foliage, ctx)
			mi.set_meta(key_orig, current)
			mi.set_meta(key_conv, new_surf)
			mi.set_surface_override_material(i, new_surf)
			mi.add_to_group(GROUP_STYLED)
			count += 1

	return count


static func _is_our_material(mat: Material) -> bool:
	if mat is ShaderMaterial:
		var sh: Shader = (mat as ShaderMaterial).shader
		return sh != null and (sh == _shader_painterly or sh == _shader_foliage)
	return false


static func _skip_material(std: BaseMaterial3D, ctx: Dictionary) -> bool:
	if bool(ctx["include_transparent"]):
		return false
	match std.transparency:
		BaseMaterial3D.TRANSPARENCY_ALPHA, \
		BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS, \
		BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
			return true
	if std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and std.blend_mode == BaseMaterial3D.BLEND_MODE_ADD:
		return true
	return false


static func _build_or_get_material(
	src: BaseMaterial3D,
	is_foliage: bool,
	use_outline: bool,
	ctx: Dictionary
) -> ShaderMaterial:
	var options: Dictionary = ctx["options"]
	var quality: int = ctx["quality"]
	var enable_wind: bool = ctx["enable_wind"]
	var has_tint: bool = options.has("tint_override") and options["tint_override"] is Color
	var tint_str: String = str(options["tint_override"]) if has_tint else ""
	var rim_str: String = str(options.get("rim_color", "")) + "|" + str(options.get("rim_strength", ""))
	var cache_key: String = "%d|%s|%s|%s|%d|%s|%s" % [
		src.get_instance_id(),
		str(is_foliage),
		str(use_outline),
		str(enable_wind),
		quality,
		tint_str,
		rim_str,
	]

	if _material_cache.has(cache_key):
		var cached: Variant = _material_cache[cache_key]
		if cached is ShaderMaterial and is_instance_valid(cached):
			return cached as ShaderMaterial

	var mat := ShaderMaterial.new()
	var is_alpha_scissor: bool = src.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

	var base_color: Color = src.albedo_color
	if has_tint:
		var tint: Color = options["tint_override"]
		base_color = Color(
			base_color.r * tint.r,
			base_color.g * tint.g,
			base_color.b * tint.b,
			base_color.a * tint.a
		)

	if is_foliage and _shader_foliage != null:
		mat.shader = _shader_foliage
		mat.set_shader_parameter("albedo_color", base_color)
		mat.set_shader_parameter("albedo_texture", src.albedo_texture)
		mat.set_shader_parameter("use_albedo_texture", src.albedo_texture != null)
		mat.set_shader_parameter("use_alpha_scissor", is_alpha_scissor)
		mat.set_shader_parameter("alpha_scissor_threshold", src.alpha_scissor_threshold)
		if quality == QualityPreset.LOW:
			mat.set_shader_parameter("leaf_flutter_strength", 0.0)
		if options.has("rim_color") and options["rim_color"] is Color:
			mat.set_shader_parameter("rim_color", options["rim_color"])
	else:
		mat.shader = _shader_painterly
		mat.set_shader_parameter("albedo_color", base_color)
		mat.set_shader_parameter("albedo_texture", src.albedo_texture)
		mat.set_shader_parameter("use_albedo_texture", src.albedo_texture != null)
		mat.set_shader_parameter("use_vertex_color", src.vertex_color_use_as_albedo)

		# v3: sombreamento suave; a rampa fica disponível mas desligada por padrão.
		if _toon_ramp != null:
			mat.set_shader_parameter("toon_ramp", _toon_ramp)
		mat.set_shader_parameter("use_ramp_texture", false)

		if src.emission_enabled:
			mat.set_shader_parameter("emission_color", src.emission)
			mat.set_shader_parameter("emission_energy", src.emission_energy_multiplier)

		mat.set_shader_parameter("enable_wind", enable_wind)

		if options.has("rim_color") and options["rim_color"] is Color:
			mat.set_shader_parameter("rim_color", options["rim_color"])
		if options.has("rim_strength") and (options["rim_strength"] is float or options["rim_strength"] is int):
			mat.set_shader_parameter("rim_strength", float(options["rim_strength"]))

		if quality == QualityPreset.LOW:
			mat.set_shader_parameter("brush_strength", 0.0)
			mat.set_shader_parameter("canvas_grain_strength", 0.0)

		if use_outline and _outline_mat != null:
			mat.next_pass = _outline_mat

	_material_cache[cache_key] = mat
	return mat


static func _matches_keywords(text: String, keywords: PackedStringArray) -> bool:
	if text.is_empty():
		return false
	var lower: String = text.to_lower()
	for kw in keywords:
		if lower.contains(kw):
			return true
	return false


static func _ensure_resources() -> void:
	if _shader_painterly == null and ResourceLoader.exists(SHADER_PAINTERLY_PATH):
		_shader_painterly = load(SHADER_PAINTERLY_PATH) as Shader
	if _shader_foliage == null and ResourceLoader.exists(SHADER_FOLIAGE_PATH):
		_shader_foliage = load(SHADER_FOLIAGE_PATH) as Shader
	if _toon_ramp == null and ResourceLoader.exists(TOON_RAMP_PATH):
		_toon_ramp = load(TOON_RAMP_PATH) as Texture2D
	if _outline_mat == null and ResourceLoader.exists(OUTLINE_MAT_PATH):
		_outline_mat = load(OUTLINE_MAT_PATH) as Material


## Verdadeiro se o nó (ou algum ancestral) é um personagem: grupo player/enemies/boss/hero
## ou nome com palavra-chave de personagem.
static func _is_character(node: Node) -> bool:
	var current: Node = node
	var depth: int = 0
	while current != null and depth < 12:
		for g in CHARACTER_GROUPS:
			if current.is_in_group(g):
				return true
		if current.is_in_group(GROUP_OUTLINE):
			return true
		if _matches_keywords(String(current.name), CHARACTER_KEYWORDS):
			return true
		if current is Viewport:
			break
		current = current.get_parent()
		depth += 1
	return false


## Reduz custo de MultiMesh pesado: limita instâncias visíveis, aplica
## visibility_range (some ao longe) e desliga sombras de props pequenos/folhagem.
static func optimize_multimesh(mmi: MultiMeshInstance3D, quality: int, is_foliage: bool) -> void:
	if mmi == null or not is_instance_valid(mmi) or mmi.multimesh == null:
		return
	var mm: MultiMesh = mmi.multimesh
	var cap: int = MULTIMESH_MAX_VISIBLE
	match quality:
		QualityPreset.LOW:
			cap = 800
		QualityPreset.MEDIUM:
			cap = 1600
		QualityPreset.HIGH:
			cap = MULTIMESH_MAX_VISIBLE
		_:
			cap = 4000
	if mm.instance_count > cap:
		mm.visible_instance_count = cap

	var small: bool = is_foliage or _matches_keywords(String(mmi.name), SMALL_PROP_KEYWORDS)
	if mm.mesh != null:
		var size: Vector3 = mm.mesh.get_aabb().size
		if maxf(size.x, maxf(size.y, size.z)) < 1.2:
			small = true
	if small:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = MULTIMESH_VISIBILITY_END * (0.6 if quality == QualityPreset.LOW else 1.0)
		mmi.visibility_range_end_margin = MULTIMESH_VISIBILITY_MARGIN
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


# ================================================================ v5 — Hooks visuais opcionais

## Aplica um flash rápido de dano (hit flash) nos materiais painterly sob 'root'.
## Não exige nenhuma alteração na lógica de gameplay; uso 100% opt-in.
static func trigger_hit_flash(root: Node, duration: float = 0.14, color: Color = Color(1.0, 0.94, 0.78)) -> void:
	if root == null or not is_instance_valid(root):
		return
	var mats: Array[ShaderMaterial] = _collect_unique_painterly_materials(root)
	if mats.is_empty():
		return
	for m in mats:
		m.set_shader_parameter("hit_flash_color", color)
		m.set_shader_parameter("hit_flash", 1.0)
	var tree: SceneTree = root.get_tree()
	if tree == null:
		return
	var tween: Tween = tree.create_tween()
	for m in mats:
		tween.parallel().tween_method(func(v: float) -> void:
			if is_instance_valid(m):
				m.set_shader_parameter("hit_flash", v)
		, 1.0, 0.0, maxf(duration, 0.02))


## Define o progresso de dissolve (0.0 = visível, 1.0 = dissolvido) com borda dourada.
## Útil para spawn ou morte de inimigos/chefes. Uso 100% opt-in.
static func set_dissolve(root: Node, amount: float, edge_color: Color = Color(1.0, 0.76, 0.28)) -> void:
	if root == null or not is_instance_valid(root):
		return
	var v: float = clampf(amount, 0.0, 1.0)
	for m in _collect_unique_painterly_materials(root):
		m.set_shader_parameter("dissolve_edge_color", edge_color)
		m.set_shader_parameter("dissolve_amount", v)


## Liga ou desliga o next_pass de contorno nos personagens sob 'root' (usado ao trocar qualidade).
static func set_outlines_enabled(root: Node, enabled: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	_ensure_resources()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if _is_character(mi):
				if mi.material_override is ShaderMaterial and _is_our_material(mi.material_override):
					(mi.material_override as ShaderMaterial).next_pass = _outline_mat if enabled else null
				elif mi.mesh != null:
					for s in range(mi.mesh.get_surface_count()):
						var sm := mi.get_surface_override_material(s)
						if sm is ShaderMaterial and _is_our_material(sm):
							(sm as ShaderMaterial).next_pass = _outline_mat if enabled else null
		for c in n.get_children():
			stack.append(c)


static func _collect_unique_painterly_materials(root: Node) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.material_override is ShaderMaterial and _is_our_material(mi.material_override):
				var dup := (mi.material_override as ShaderMaterial).duplicate() as ShaderMaterial
				mi.material_override = dup
				out.append(dup)
			elif mi.mesh != null:
				for s in range(mi.mesh.get_surface_count()):
					var sm := mi.get_surface_override_material(s)
					if sm is ShaderMaterial and _is_our_material(sm):
						var dup2 := (sm as ShaderMaterial).duplicate() as ShaderMaterial
						mi.set_surface_override_material(s, dup2)
						out.append(dup2)
		for c in n.get_children():
			stack.append(c)
	return out
