extends Node
## Polimento visual do combate: barras, mana, números de dano e ícones.
## Lê Player, inimigos e SkillSystem. Não altera scripts de sistema.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const SkillIcons := preload("res://ui/skills/skill_icons.gd")
const Palette := preload("res://ui/theme/class_palette.gd")
const IconCatalog := preload("res://ui/icons/IconCatalog.gd")
const COMBAT_BAR := ["sword_iron", "shield_elven", "armor_paladin", "spirit_essence", "potion_hp", "potion_mp"]

var _last_player_hp: float = -1.0
var _enemy_hp: Dictionary = {}
var _layer: CanvasLayer
var _mana: ProgressBar
var _mana_label: Label


func _ready() -> void:
	name = "CombatPolishBoot"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(_delta: float) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var scene := tree.current_scene
	if scene.scene_file_path != "res://scenes/combat/Combat.tscn" and scene.name != "Combat":
		return
	_ensure_layer(scene)
	_polish_hud(scene)
	_polish_skills(scene)
	_fill_visible_skill_icons(scene)
	_apply_combat_bar_icons(scene)
	_track_damage(scene)


func _ensure_layer(scene: Node) -> void:
	if _layer != null and is_instance_valid(_layer):
		return
	_layer = CanvasLayer.new()
	_layer.name = "CombatPolishLayer"
	_layer.layer = 20
	scene.add_child(_layer)
	_mana = ProgressBar.new()
	_mana.name = "ManaBarPolish"
	_mana.position = Vector2(20, 158)
	_mana.size = Vector2(240, 18)
	_mana.show_percentage = false
	_mana.max_value = 100
	_layer.add_child(_mana)
	_mana_label = Label.new()
	_mana_label.name = "ManaLabelPolish"
	_mana_label.position = Vector2(20, 176)
	_mana_label.size = Vector2(240, 22)
	ThemeKit.style_label(_mana_label, false)
	_layer.add_child(_mana_label)


func _polish_hud(scene: Node) -> void:
	var hud := scene.get_node_or_null("HUD") as Control
	if hud == null:
		return
	for label_name in ["Level", "Gold", "XP", "Wave"]:
		var lbl := hud.get_node_or_null(label_name) as Label
		if lbl != null:
			lbl.add_theme_font_size_override("font_size", Scale.FONT_BODY)
			lbl.add_theme_color_override("font_color", ThemeKit.TEXT)
	_style_bar(hud.get_node_or_null("HealthBar") as ProgressBar, Color(0.86, 0.28, 0.28, 0.92))
	_style_bar(hud.get_node_or_null("XPBar") as ProgressBar, Color(0.42, 0.72, 0.98, 0.92))
	var fury := scene.find_child("BarraFuria", true, false)
	if fury is Control:
		var shell := (fury as Control).find_child("FuriaShell", true, false) as Control
		if shell != null:
			ThemeKit.style_panel(shell)
	var sys := get_node_or_null("/root/SkillSystem")
	if sys != null and _mana != null:
		var mana := float(sys.get("mana"))
		var mana_max := float(sys.get("max_mana")) if sys.get("max_mana") != null else 100.0
		if mana_max <= 0.0:
			mana_max = 100.0
		_mana.max_value = mana_max
		_mana.value = mana
		_style_bar(_mana, Color(0.38, 0.58, 0.98, 0.92))
		if _mana_label != null:
			_mana_label.text = "Mana %d/%d" % [int(mana), int(mana_max)]
	var daily := scene.find_child("DailyMissionsPanel", true, false)
	if daily != null:
		var panel := daily.find_child("Panel", true, false) as Panel
		if panel != null:
			ThemeKit.style_panel(panel)


func _style_bar(bar: ProgressBar, fill: Color) -> void:
	if bar == null:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.07, 0.10, 0.30)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


func _polish_skills(scene: Node) -> void:
	var bar := scene.find_child("SkillBar", true, false)
	if bar == null:
		return
	var sys := get_node_or_null("/root/SkillSystem")
	var class_id := Palette.current_class(self)
	var skills: Array = []
	if sys != null and sys.has_method("get_skills"):
		skills = sys.call("get_skills", class_id)
	var index := 0
	for child in bar.get_children():
		if not (child is Button):
			continue
		var btn := child as Button
		var skill_name := ""
		if index < skills.size() and skills[index] is Dictionary:
			skill_name = str((skills[index] as Dictionary).get("nome", ""))
		var tex := SkillIcons.skill_texture(skill_name, class_id, index)
		if tex != null:
			btn.icon = tex
			btn.expand_icon = true
		btn.add_theme_font_size_override("font_size", Scale.FONT_MIN)
		index += 1
	# A barra de combate expõe 3 slots. O 4º slot visual fica marcado se existir.
	var fourth := bar.find_child("SkillSlot4", true, false)
	if fourth == null and bar.get_child_count() < 4:
		pass


func _apply_combat_bar_icons(scene: Node) -> void:
	var rects: Array[TextureRect] = []
	_collect_bar_icons(scene, rects)
	if rects.size() < COMBAT_BAR.size():
		return
	rects.sort_custom(func(a: TextureRect, b: TextureRect) -> bool:
		return a.global_position.x < b.global_position.x
	)
	# A barra visual de combate usa 6 slots: 1–4, Q e E.
	var start := rects.size() - COMBAT_BAR.size()
	for i in COMBAT_BAR.size():
		var tex := IconCatalog.texture_for_combat(COMBAT_BAR[i])
		if tex != null:
			rects[start + i].texture = tex


func _collect_bar_icons(node: Node, out: Array[TextureRect]) -> void:
	if node is TextureRect:
		var rect := node as TextureRect
		var host := rect.get_parent() as Control
		if host != null and host.size.x >= 56.0 and host.size.x <= 72.0 and host.size.y >= 56.0 and host.size.y <= 72.0:
			out.append(rect)
	for child in node.get_children():
		_collect_bar_icons(child, out)


func _fill_visible_skill_icons(scene: Node) -> void:
	var sys := get_node_or_null("/root/SkillSystem")
	var class_id := Palette.current_class(self)
	var skills: Array = []
	if sys != null and sys.has_method("get_skills"):
		skills = sys.call("get_skills", class_id)
	var rects: Array[TextureRect] = []
	_collect_empty_icons(scene, rects)
	var skill_i := 0
	for rect in rects:
		if rect.texture != null:
			continue
		var host := rect.get_parent() as Control
		if host == null or host.size.x < 48.0 or host.size.x > 90.0:
			continue
		var tex: Texture2D = null
		if skill_i < skills.size() and skills[skill_i] is Dictionary:
			tex = SkillIcons.skill_texture(str((skills[skill_i] as Dictionary).get("nome", "")), class_id, skill_i)
			skill_i += 1
		if tex == null:
			tex = SkillIcons.skill_texture("Ataque", class_id, 0)
		rect.texture = tex
	_bump_small_labels(scene)


func _collect_empty_icons(node: Node, out: Array[TextureRect]) -> void:
	if node is TextureRect and (node as TextureRect).texture == null:
		out.append(node as TextureRect)
	for child in node.get_children():
		_collect_empty_icons(child, out)


func _bump_small_labels(node: Node) -> void:
	if node is Label:
		var lbl := node as Label
		if lbl.get_theme_font_size("font_size") < Scale.FONT_MIN:
			lbl.add_theme_font_size_override("font_size", Scale.FONT_MIN)
	for child in node.get_children():
		_bump_small_labels(child)


func _track_damage(scene: Node) -> void:
	var player := scene.get_node_or_null("Player")
	if player != null and player.get("health") != null:
		var hp := float(player.get("health"))
		if _last_player_hp >= 0.0 and hp < _last_player_hp - 0.4:
			_spawn_number(player, _last_player_hp - hp, Color(1.0, 0.45, 0.38))
		_last_player_hp = hp
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == null or enemy.get("health") == null:
			continue
		var id := enemy.get_instance_id()
		var hp := float(enemy.get("health"))
		if _enemy_hp.has(id) and hp < float(_enemy_hp[id]) - 0.4:
			_spawn_number(enemy, float(_enemy_hp[id]) - hp, Color(1.0, 0.92, 0.45))
		_enemy_hp[id] = hp


func _spawn_number(target: Node, amount: float, color: Color) -> void:
	if _layer == null or not (target is Node3D):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var screen := cam.unproject_position((target as Node3D).global_position + Vector3(0, 1.6, 0))
	var lbl := Label.new()
	lbl.text = str(int(round(amount)))
	lbl.position = screen
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.04, 0.95))
	lbl.add_theme_constant_override("outline_size", 6)
	_layer.add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position:y", screen.y - 36.0, 0.55)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.tween_callback(lbl.queue_free)
