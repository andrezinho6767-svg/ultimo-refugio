extends Node
## Aplica a paleta da classe no herói 3D sem alterar scripts de sistema.

const Palette := preload("res://ui/theme/class_palette.gd")

var _last_key: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(_delta: float) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var scene := tree.current_scene
	var hero := _hero_of(scene)
	if hero == null:
		return
	var class_id := Palette.current_class(self)
	var bridge := get_node_or_null("/root/VisualThemeBoot/TransmogBridge")
	if bridge == null:
		var boot: Node = load("res://ui/theme/visual_theme_boot.gd").boot_atual(get_tree())
		if boot != null and boot.is_inside_tree():
			bridge = boot.get_node_or_null("TransmogBridge")
	if bridge != null and str(bridge.get("classe")) != "":
		class_id = str(bridge.get("classe"))
	var key := "%s:%s" % [str(hero.get_instance_id()), class_id]
	if key == _last_key and hero.has_meta("class_tint_applied"):
		return
	_tint_tree(hero, Palette.tint_of(class_id))
	hero.set_meta("class_tint_applied", class_id)
	_last_key = key


func apply_now(class_id: String) -> void:
	Palette.preview_class = class_id
	_last_key = ""
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var hero := _hero_of(tree.current_scene)
	if hero == null:
		return
	hero.remove_meta("class_tint_applied")
	_tint_tree(hero, Palette.tint_of(class_id))
	hero.set_meta("class_tint_applied", class_id)


func _hero_of(scene: Node) -> Node3D:
	var hero := scene.get_node_or_null("Hero")
	if hero is Node3D:
		return hero as Node3D
	var player := scene.get_node_or_null("Player")
	if player is Node3D:
		return player as Node3D
	return null


func _tint_tree(node: Node, tint: Color) -> void:
	if node is MeshInstance3D:
		_tint_mesh(node as MeshInstance3D, tint)
	for child in node.get_children():
		if str(child.name) == "MetamorfoseAura":
			continue
		_tint_tree(child, tint)


func _tint_mesh(mesh: MeshInstance3D, tint: Color) -> void:
	var mat := mesh.get_active_material(0)
	if mat is BaseMaterial3D:
		var base := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
		base.albedo_color = Color(
			clampf(base.albedo_color.r * tint.r, 0.0, 1.0),
			clampf(base.albedo_color.g * tint.g, 0.0, 1.0),
			clampf(base.albedo_color.b * tint.b, 0.0, 1.0),
			base.albedo_color.a
		)
		mesh.material_override = base
	elif mat is ShaderMaterial:
		var shader_mat := (mat as ShaderMaterial).duplicate() as ShaderMaterial
		shader_mat.set_shader_parameter("armor_tint", tint)
		shader_mat.set_shader_parameter("albedo_color", tint)
		mesh.material_override = shader_mat
