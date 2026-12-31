extends Node3D
const _VisualBridge := preload("res://scripts/systems/VisualBridge.gd")
const _ProcChars := preload("res://scripts/systems/ProceduralCharacters.gd")
const _KayKit := preload("res://scripts/visual/KayKitPainterlyApplier.gd")
# Hero (Lobby) — exibe o herói 3D da classe selecionada (skin/modelo KayKit v8 quando presente,
# ou fallback procedural ProceduralCharacters) com rotação suave.

var classe: String = "warrior"
var _visual: Node3D = null
var _t: float = 0.0


func _ready() -> void:
	if has_node("/root/EquipSys") and get_node("/root/EquipSys").has_method("get_classe"):
		classe = str(get_node("/root/EquipSys").get_classe())
	elif has_node("/root/SaveManager"):
		classe = str(get_node("/root/SaveManager").save_data.get("classe", "warrior"))
	_rebuild_visual()


func set_classe(nova_classe: String) -> void:
	if has_node("/root/EquipSys") and get_node("/root/EquipSys").has_method("set_classe"):
		get_node("/root/EquipSys").set_classe(nova_classe)
		classe = str(get_node("/root/EquipSys").get_classe())
	else:
		classe = nova_classe.to_lower()
	_rebuild_visual()
	_VisualBridge.swap_hero_skin(self, classe, true)


func _rebuild_visual() -> void:
	if _visual != null and is_instance_valid(_visual):
		remove_child(_visual)
		_visual.queue_free()
	_visual = _ProcChars.build_hero(classe)
	add_child(_visual)
	if get_node_or_null("VisualCharacterSkin") != null:
		_visual.visible = false
	_KayKit.apply_to_node(self)


func _process(delta: float) -> void:
	_t += delta
	# Rotação suave no pedestal do lobby para exibir o modelo 3D em idle
	var target_yaw := sin(_t * 0.55) * 0.32
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 6.0, 0.0, 1.0))
	if _visual != null and is_instance_valid(_visual) and _visual.visible:
		_visual.position.y = sin(_t * 2.2) * 0.04
