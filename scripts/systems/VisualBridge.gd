class_name VisualBridge
extends RefCounted
# Ponte defensiva entre gameplay e a camada visual (visual_polish_v8 / KayKitPainterlyApplier / VisualFX / AnimationPlayer).
# Todas as chamadas verificam existência de script/método para funcionar com ou sem o pacote visual.

static var _applier_script: Variant = null
static var _fx_script: Variant = null
static var _skins_script: Variant = null
static var _checked: bool = false


static func _ensure() -> void:
	if _checked:
		return
	_checked = true
	if ResourceLoader.exists("res://scripts/visual/KayKitPainterlyApplier.gd"):
		_applier_script = load("res://scripts/visual/KayKitPainterlyApplier.gd")
	if ResourceLoader.exists("res://scripts/visual/VisualFX.gd"):
		_fx_script = load("res://scripts/visual/VisualFX.gd")
	if ResourceLoader.exists("res://scripts/visual/VisualCharacterSkins.gd"):
		_skins_script = load("res://scripts/visual/VisualCharacterSkins.gd")


static func hit_flash(node: Node, duration: float = 0.14, color: Color = Color(1.0, 0.94, 0.78)) -> void:
	if not is_instance_valid(node):
		return
	_ensure()
	if _applier_script != null and _applier_script.has_method("trigger_hit_flash"):
		_applier_script.call("trigger_hit_flash", node, duration, color)


static func set_dissolve(node: Node, amount: float, edge_color: Color = Color(1.0, 0.76, 0.28)) -> void:
	if not is_instance_valid(node):
		return
	_ensure()
	if _applier_script != null and _applier_script.has_method("set_dissolve"):
		_applier_script.call("set_dissolve", node, clampf(amount, 0.0, 1.0), edge_color)


static func play_fx(effect_name: String, pos: Vector3, options: Dictionary = {}) -> void:
	_ensure()
	if _fx_script != null and _fx_script.has_method("play"):
		_fx_script.call("play", effect_name, pos, options)


static func play_attack(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var skin := node.get_node_or_null("VisualCharacterSkin")
	if skin != null and skin.has_method("play_attack_swing"):
		skin.call("play_attack_swing")
		return
	play_anim_clip(node, ["1H_Melee_Attack_Slice_Diagonal", "2H_Melee_Attack_Slice", "Attack", "attack"])


static func play_anim_clip(node: Node, candidates: Array[String]) -> bool:
	if not is_instance_valid(node):
		return false
	var ap := _find_anim_player(node)
	if ap == null:
		return false
	for c in candidates:
		if ap.has_animation(c):
			ap.play(c)
			return true
	return false


static func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for ch in root.get_children():
		var found := _find_anim_player(ch)
		if found != null:
			return found
	return null


static func swap_hero_skin(hero_node: Node3D, classe: String, is_lobby: bool = true) -> void:
	if not is_instance_valid(hero_node):
		return
	_ensure()
	if _skins_script != null and _skins_script.has_method("attach_hero_skin"):
		var q := 2
		var tree := hero_node.get_tree()
		if tree and tree.root.has_node("Settings") and "graphics_quality" in tree.root.get_node("Settings"):
			q = int(tree.root.get_node("Settings").graphics_quality)
		_skins_script.call("attach_hero_skin", hero_node, classe.to_lower(), q, is_lobby)


static func play_hit(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var skin := node.get_node_or_null("VisualCharacterSkin")
	if skin != null and skin.has_method("play_hit"):
		skin.call("play_hit")
		return
	play_anim_clip(node, ["Hit_A", "Hit_B", "Hit", "hit"])


static func play_death(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var skin := node.get_node_or_null("VisualCharacterSkin")
	if skin != null and skin.has_method("play_death"):
		skin.call("play_death")
		return
	play_anim_clip(node, ["Death_A", "Death_B", "Death", "death"])


static func get_anim_state(node: Node) -> String:
	if not is_instance_valid(node):
		return "idle"
	var skin := node.get_node_or_null("VisualCharacterSkin")
	if skin != null and "current_state" in skin:
		return String(skin.get("current_state"))
	return "idle"
