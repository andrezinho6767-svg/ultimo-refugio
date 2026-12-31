class_name VisualCombatHUD
extends Node

# ============================================================================
# Último Refúgio 3D — HUD de Combate AR-Glasses / Painterly (v21)
# - Acoplada de forma 100% não-destrutiva via VisualAutoBoot.
# - Restiliza a HUD interna de combate: barras AR de HP/Mana/XP, barra de
#   habilidades com ícones e overlays de recarga (cooldown), banner de Onda
#   animado no topo e molduras AR nos painéis de Missões Diárias.
# ============================================================================

const _Data := preload("res://scripts/visual/VisualPlaceholderData.gd")
const _HOLO_SHADER_PATH := "res://shaders/ar_holo_panel.gdshader"

var _canvas: CanvasLayer = null
var _hp_bar: ProgressBar = null
var _mp_bar: ProgressBar = null
var _xp_bar: ProgressBar = null
var _hp_lbl: Label = null
var _mp_lbl: Label = null
var _hero_lbl: Label = null
var _gold_lbl: Label = null
var _wave_banner: PanelContainer = null
var _wave_lbl: Label = null
var _cd_overlays: Array[ColorRect] = []
var _cd_labels: Array[Label] = []
var _time: float = 0.0
var _last_wave: int = -1


static func attach_to(combat_scene: Node) -> Node:
	if combat_scene == null or combat_scene.has_node("VisualCombatHUDController"):
		return null
	var sc: Script = load("res://scripts/visual/VisualCombatHUD.gd") as Script
	var ctrl: Node = sc.new()
	ctrl.name = "VisualCombatHUDController"
	combat_scene.add_child(ctrl)
	ctrl.call_deferred("_build", combat_scene)
	return ctrl


func _make_ar_mat(tint: Color, edge: Color, gold: Color) -> ShaderMaterial:
	if not ResourceLoader.exists(_HOLO_SHADER_PATH):
		return null
	var sm := ShaderMaterial.new()
	sm.shader = load(_HOLO_SHADER_PATH) as Shader
	sm.set_shader_parameter("tint_color", tint)
	sm.set_shader_parameter("edge_color", edge)
	sm.set_shader_parameter("gold_accent", gold)
	sm.set_shader_parameter("corner_radius", 0.05)
	sm.set_shader_parameter("border_width", 0.008)
	return sm


func _build(combat_scene: Node) -> void:
	if not is_instance_valid(combat_scene):
		return

	# Oculta duplicatas cruas da HUD antiga no canto inferior/superior esquerdo sem quebrar scripts
	var old_hud := combat_scene.get_node_or_null("HUD")
	if old_hud != null:
		for n_name in ["HealthBar", "XPBar", "Level", "Gold", "XP", "Wave"]:
			var ch := old_hud.get_node_or_null(n_name)
			if ch is CanvasItem:
				(ch as CanvasItem).visible = false

	_canvas = CanvasLayer.new()
	_canvas.name = "VisualCombatHUDCanvas"
	_canvas.layer = 14
	combat_scene.add_child(_canvas)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(root)

	# 1) Cartão AR de Vitais do Herói (Superior Esquerdo)
	var vit_card := PanelContainer.new()
	vit_card.position = Vector2(18, 16)
	vit_card.custom_minimum_size = Vector2(288, 108)
	var esb := StyleBoxEmpty.new()
	esb.content_margin_left = 12; esb.content_margin_right = 12; esb.content_margin_top = 8; esb.content_margin_bottom = 8
	vit_card.add_theme_stylebox_override("panel", esb)
	root.add_child(vit_card)

	var vbg := ColorRect.new()
	vbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbg.offset_left = -12; vbg.offset_top = -8; vbg.offset_right = 12; vbg.offset_bottom = 8
	vbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := _make_ar_mat(Color(0.04, 0.09, 0.17, 0.34), Color(0.42, 0.94, 1.0, 0.92), Color(1.0, 0.86, 0.42, 0.94))
	if vmat != null:
		vbg.material = vmat
	else:
		vbg.color = Color(0.04, 0.09, 0.17, 0.46)
	vit_card.add_child(vbg)

	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 5)
	vit_card.add_child(vv)

	var top_r := HBoxContainer.new()
	vv.add_child(top_r)
	_hero_lbl = Label.new()
	_hero_lbl.text = "✦ Guerreiro • Nv. 6"
	_hero_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_lbl.add_theme_font_size_override("font_size", 13)
	_hero_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	top_r.add_child(_hero_lbl)

	_gold_lbl = Label.new()
	_gold_lbl.text = "0 Ouro"
	_gold_lbl.add_theme_font_size_override("font_size", 12)
	_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	top_r.add_child(_gold_lbl)

	# Barra de HP (Carmesim luminoso)
	var hp_wrap := _make_bar_row("HP", Color(0.92, 0.24, 0.28), Color(1.0, 0.62, 0.62))
	_hp_bar = hp_wrap[0]
	_hp_lbl = hp_wrap[1]
	vv.add_child(hp_wrap[2])

	# Barra de Mana (Safira ciano)
	var mp_wrap := _make_bar_row("MP", Color(0.20, 0.62, 0.98), Color(0.56, 0.92, 1.0))
	_mp_bar = mp_wrap[0]
	_mp_lbl = mp_wrap[1]
	vv.add_child(mp_wrap[2])

	# Barra fina de XP (Ouro)
	_xp_bar = ProgressBar.new()
	_xp_bar.min_value = 0; _xp_bar.max_value = 100; _xp_bar.value = 35
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(0, 6)
	var xpf := StyleBoxFlat.new(); xpf.bg_color = Color(1.0, 0.84, 0.34); xpf.set_corner_radius_all(3)
	var xpb := StyleBoxFlat.new(); xpb.bg_color = Color(0.05, 0.08, 0.14, 0.70); xpb.set_corner_radius_all(3)
	_xp_bar.add_theme_stylebox_override("fill", xpf)
	_xp_bar.add_theme_stylebox_override("background", xpb)
	vv.add_child(_xp_bar)

	# 2) Banner AR de Onda (Topo Central, abaixo dos botões Menu/Lobby)
	_wave_banner = PanelContainer.new()
	_wave_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_banner.offset_left = -180; _wave_banner.offset_right = 180
	_wave_banner.offset_top = 56; _wave_banner.offset_bottom = 92
	var wsb := StyleBoxEmpty.new()
	wsb.content_margin_left = 16; wsb.content_margin_right = 16; wsb.content_margin_top = 5; wsb.content_margin_bottom = 5
	_wave_banner.add_theme_stylebox_override("panel", wsb)
	root.add_child(_wave_banner)

	var wbg := ColorRect.new()
	wbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	wbg.offset_left = -16; wbg.offset_top = -5; wbg.offset_right = 16; wbg.offset_bottom = 5
	wbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wmat := _make_ar_mat(Color(0.06, 0.09, 0.18, 0.32), Color(1.0, 0.84, 0.38, 0.92), Color(0.46, 0.94, 1.0, 0.94))
	if wmat != null:
		wbg.material = wmat
	else:
		wbg.color = Color(0.06, 0.09, 0.18, 0.48)
	_wave_banner.add_child(wbg)

	_wave_lbl = Label.new()
	_wave_lbl.text = "✦ ONDA 1 — FLORESTA OUTONAL ✦"
	_wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_lbl.add_theme_font_size_override("font_size", 14)
	_wave_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_wave_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10, 0.95))
	_wave_lbl.add_theme_constant_override("outline_size", 3)
	_wave_banner.add_child(_wave_lbl)

	# 3) Barra AR de Habilidades & Poções com Overlays de Recarga (Inferior Central)
	var bar_wrap := PanelContainer.new()
	bar_wrap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar_wrap.offset_left = -260; bar_wrap.offset_right = 260
	bar_wrap.offset_top = -94; bar_wrap.offset_bottom = -12
	var bsb := StyleBoxEmpty.new()
	bsb.content_margin_left = 12; bsb.content_margin_right = 12; bsb.content_margin_top = 8; bsb.content_margin_bottom = 8
	bar_wrap.add_theme_stylebox_override("panel", bsb)
	root.add_child(bar_wrap)

	var bbg := ColorRect.new()
	bbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bbg.offset_left = -12; bbg.offset_top = -8; bbg.offset_right = 12; bbg.offset_bottom = 8
	bbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bmat := _make_ar_mat(Color(0.04, 0.09, 0.17, 0.30), Color(0.42, 0.94, 1.0, 0.92), Color(1.0, 0.86, 0.42, 0.94))
	if bmat != null:
		bbg.material = bmat
	else:
		bbg.color = Color(0.04, 0.09, 0.17, 0.46)
	bar_wrap.add_child(bbg)

	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_theme_constant_override("separation", 10)
	bar_wrap.add_child(srow)

	var skills := [
		{"key": "1", "icon": "sword_iron",     "name": "Ataque",   "col": Color(1.0, 0.88, 0.44), "cd": 0.0},
		{"key": "2", "icon": "shield_elven",   "name": "Escudo",   "col": Color(0.46, 0.92, 1.0), "cd": 0.0},
		{"key": "3", "icon": "armor_paladin",  "name": "Muralha",  "col": Color(0.76, 0.60, 1.0), "cd": 0.42},
		{"key": "4", "icon": "spirit_essence", "name": "Provocar", "col": Color(1.0, 0.56, 0.38), "cd": 0.0},
		{"key": "Q", "icon": "potion_hp",      "name": "Vida",     "col": Color(1.0, 0.46, 0.52), "cd": 0.0},
		{"key": "E", "icon": "potion_mp",      "name": "Mana",     "col": Color(0.40, 0.82, 1.0), "cd": 0.0},
	]
	for sk in skills:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(62, 62)
		srow.add_child(slot)

		var frame := PanelContainer.new()
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = Color(0.05, 0.09, 0.17, 0.54)
		var scol: Color = sk["col"] as Color
		fsb.border_color = Color(scol.r, scol.g, scol.b, 0.88)
		fsb.set_border_width_all(2)
		fsb.set_corner_radius_all(9)
		frame.add_theme_stylebox_override("panel", fsb)
		slot.add_child(frame)

		var ic := TextureRect.new()
		ic.texture = _Data.get_icon(String(sk["icon"]))
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 7; ic.offset_top = 7; ic.offset_right = -7; ic.offset_bottom = -7
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.add_child(ic)

		# Overlay de Cooldown (sweep vertical translúcido)
		var cd_ov := ColorRect.new()
		var cd_frac: float = float(sk["cd"])
		cd_ov.color = Color(0.02, 0.04, 0.10, 0.68)
		cd_ov.position = Vector2(2, 2 + (1.0 - cd_frac) * 58.0)
		cd_ov.size = Vector2(58, cd_frac * 58.0)
		cd_ov.visible = cd_frac > 0.01
		slot.add_child(cd_ov)
		_cd_overlays.append(cd_ov)

		var cd_l := Label.new()
		cd_l.text = "2.4s" if cd_frac > 0.01 else ""
		cd_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_l.set_anchors_preset(Control.PRESET_FULL_RECT)
		cd_l.add_theme_font_size_override("font_size", 13)
		cd_l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
		slot.add_child(cd_l)
		_cd_labels.append(cd_l)

		var k_lbl := Label.new()
		k_lbl.text = "[" + String(sk["key"]) + "]"
		k_lbl.position = Vector2(4, 2)
		k_lbl.add_theme_font_size_override("font_size", 10)
		k_lbl.add_theme_color_override("font_color", scol)
		slot.add_child(k_lbl)

	# Oculta HUD antiga duplicada (SkillBar, StatsPanel, caixas legadas) sem remover nós de lógica
	for leg_name in ["SkillBar", "StatsPanel", "StatusPanel", "PotionPanel"]:
		var leg := combat_scene.find_child(leg_name, true, false)
		if leg is CanvasItem:
			(leg as CanvasItem).visible = false
		elif leg != null:
			for ch_l in leg.get_children():
				if ch_l is CanvasItem:
					(ch_l as CanvasItem).visible = false
	# Restiliza DailyMissionsPanel em vidro AR translúcido
	var dmp := combat_scene.find_child("DailyMissionsPanel", true, false)
	if dmp != null:
		for p in dmp.find_children("*", "PanelContainer", true, false):
			var dsb := StyleBoxFlat.new()
			dsb.bg_color = Color(0.04, 0.09, 0.17, 0.42)
			dsb.border_color = Color(0.46, 0.92, 1.0, 0.78)
			dsb.set_border_width_all(1)
			dsb.set_corner_radius_all(10)
			(p as PanelContainer).add_theme_stylebox_override("panel", dsb)

	_sync_live()


func _make_bar_row(tag: String, fill_col: Color, txt_col: Color) -> Array:
	var box := Control.new()
	box.custom_minimum_size = Vector2(0, 18)
	var bar := ProgressBar.new()
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.min_value = 0; bar.max_value = 100; bar.value = 100
	bar.show_percentage = false
	var f := StyleBoxFlat.new(); f.bg_color = fill_col; f.set_corner_radius_all(5)
	var b := StyleBoxFlat.new(); b.bg_color = Color(0.05, 0.08, 0.14, 0.72); b.border_color = Color(fill_col.r, fill_col.g, fill_col.b, 0.55); b.set_border_width_all(1); b.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("fill", f)
	bar.add_theme_stylebox_override("background", b)
	box.add_child(bar)
	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = tag + " 100 / 100"
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", txt_col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.92))
	lbl.add_theme_constant_override("outline_size", 2)
	box.add_child(lbl)
	return [bar, lbl, box]


func _process(delta: float) -> void:
	_time += delta
	if _time >= 0.25:
		_time = 0.0
		_sync_live()


func _safe_int(v: Variant, fallback: int = 0) -> int:
	var t := typeof(v)
	if t == TYPE_INT or t == TYPE_FLOAT or t == TYPE_STRING:
		return int(v)
	return fallback


func _sync_live() -> void:
	# Garante que StatusPanel e PotionPanel criados deferred pelo CombatDirector também fiquem ocultos
	var parent_s := get_parent()
	if parent_s != null:
		for leg_n in ["StatusPanel", "PotionPanel"]:
			var ln := parent_s.find_child(leg_n, true, false)
			if ln is CanvasItem and (ln as CanvasItem).visible:
				(ln as CanvasItem).visible = false

	if has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
		var raw_c := String(sd.get("classe", "warrior")).to_lower()
		var cmap := {"warrior": "Guerreiro", "archer": "Arqueiro", "mage": "Mago", "assassin": "Assassino", "paladin": "Paladino"}
		var cls_n := String(cmap.get(raw_c, raw_c.capitalize()))
		var lvl := _safe_int(sd.get("nivel", sd.get("lvl", 1)), 1)
		var ouro := _safe_int(sd.get("ouro", 0), 0)
		if _hero_lbl != null:
			_hero_lbl.text = "✦ %s • Nv. %d" % [cls_n, lvl]
		if _gold_lbl != null:
			_gold_lbl.text = "%d Ouro" % ouro
		var stage_idx := 1
		if has_node("/root/GameFlow"):
			stage_idx = _safe_int(get_node("/root/GameFlow").get("current_stage"), 1)
		if stage_idx != _last_wave and _wave_lbl != null:
			_last_wave = stage_idx
			var st_names := {1: "FLORESTA OUTONAL", 2: "CAVERNA CRISTALINA", 3: "RUÍNAS ÉLFICAS", 4: "CIDADELA SOMBRIA"}
			_wave_lbl.text = "✦ ONDA 1 — %s ✦" % String(st_names.get(stage_idx, "FLORESTA OUTONAL"))

	if parent_s != null:
		var pl := parent_s.get_node_or_null("Player")
		if pl != null:
			var hp_v = pl.get("health") if pl.get("health") != null else pl.get("hp")
			var mhp_v = pl.get("max_health") if pl.get("max_health") != null else pl.get("max_hp")
			var hp := float(_safe_int(hp_v, 250))
			var mhp := maxf(1.0, float(_safe_int(mhp_v, 250)))
			var mp := float(_safe_int(pl.get("mana"), 110))
			var mmp := maxf(1.0, float(_safe_int(pl.get("max_mana"), 110)))
			if _hp_bar != null:
				_hp_bar.max_value = mhp; _hp_bar.value = clampf(hp, 0.0, mhp)
			if _hp_lbl != null:
				_hp_lbl.text = "HP %d / %d" % [int(hp), int(mhp)]
			if _mp_bar != null:
				_mp_bar.max_value = mmp; _mp_bar.value = clampf(mp, 0.0, mmp)
			if _mp_lbl != null:
				_mp_lbl.text = "MP %d / %d" % [int(mp), int(mmp)]
