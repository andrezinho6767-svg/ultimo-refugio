class_name VisualRewardPopup
extends RefCounted

# ============================================================================
# Último Refúgio 3D — Popups AR Holográficos de Recompensa & Level-Up (v21)
# - show_rewards(host, title, subtitle, rewards_array): animação AR de burst
#   ao resgatar Missão, Conquista ou Recompensa Diária.
# - show_level_up(host, new_level, cls_name, bonuses): popup comemorativo AR
#   ao subir de nível do Herói.
# ============================================================================

const _Data := preload("res://scripts/visual/VisualPlaceholderData.gd")
const _Sfx := preload("res://scripts/visual/VisualUISound.gd")
const _HOLO_SHADER_PATH := "res://shaders/ar_holo_panel.gdshader"


static func _make_holo_mat(tint: Color, edge: Color, gold: Color) -> ShaderMaterial:
	if not ResourceLoader.exists(_HOLO_SHADER_PATH):
		return null
	var sm := ShaderMaterial.new()
	sm.shader = load(_HOLO_SHADER_PATH) as Shader
	sm.set_shader_parameter("tint_color", tint)
	sm.set_shader_parameter("edge_color", edge)
	sm.set_shader_parameter("gold_accent", gold)
	sm.set_shader_parameter("corner_radius", 0.04)
	sm.set_shader_parameter("border_width", 0.0055)
	sm.set_shader_parameter("glow_strength", 0.42)
	return sm


static func show_rewards(host: Control, title_txt: String, subtitle_txt: String, rewards: Array) -> Control:
	return _spawn_popup(host, title_txt, subtitle_txt, rewards, Color(0.05, 0.10, 0.20, 0.34), Color(0.42, 0.94, 1.0, 0.96), Color(1.0, 0.86, 0.42, 0.98))


static func show_level_up(host: Control, new_level: int, cls_name: String) -> Control:
	var bonuses := [
		{"icon": "spirit_essence", "label": "Nível %d" % new_level, "col": Color(0.50, 0.98, 1.0)},
		{"icon": "potion_hp",      "label": "+25 Vida Máx.", "col": Color(1.0, 0.56, 0.56)},
		{"icon": "sword_iron",     "label": "+4 Ataque", "col": Color(1.0, 0.88, 0.44)},
		{"icon": "menu_talents",   "label": "+1 Ponto Talento", "col": Color(0.76, 0.88, 1.0)},
	]
	return _spawn_popup(host, "✦ SUBIU DE NÍVEL! ✦", "%s alcançou o Nível %d!" % [cls_name, new_level], bonuses, Color(0.10, 0.06, 0.22, 0.36), Color(1.0, 0.86, 0.40, 0.98), Color(0.48, 0.96, 1.0, 0.98))


static func _spawn_popup(host: Control, title_txt: String, subtitle_txt: String, items: Array, tint: Color, edge: Color, gold: Color) -> Control:
	if host == null or not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("ARRewardPopupOverlay")
	if existing != null:
		existing.queue_free()

	var ov := Control.new()
	ov.name = "ARRewardPopupOverlay"
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(ov)

	var vp := host.get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280, 720)
	var pw := minf(480.0, vp.x * 0.46)
	var ph := 238.0

	var card := PanelContainer.new()
	card.position = Vector2((vp.x - pw) * 0.5, (vp.y - ph) * 0.46)
	card.size = Vector2(pw, ph)
	card.custom_minimum_size = Vector2(pw, ph)
	card.pivot_offset = Vector2(pw * 0.5, ph * 0.5)
	var esb := StyleBoxEmpty.new()
	esb.content_margin_left = 18.0; esb.content_margin_right = 18.0
	esb.content_margin_top = 14.0; esb.content_margin_bottom = 14.0
	card.add_theme_stylebox_override("panel", esb)
	ov.add_child(card)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = -18.0; bg.offset_top = -14.0; bg.offset_right = 18.0; bg.offset_bottom = 14.0
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hmat := _make_holo_mat(tint, edge, gold)
	if hmat != null:
		bg.material = hmat
	else:
		bg.color = tint
	card.add_child(bg)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var tl := Label.new()
	tl.text = title_txt
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 20)
	tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	tl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.95))
	tl.add_theme_constant_override("outline_size", 3)
	vb.add_child(tl)

	var sl := Label.new()
	sl.text = subtitle_txt
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.add_theme_font_size_override("font_size", 13)
	sl.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	vb.add_child(sl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(row)

	for it in items:
		var chip := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.04, 0.08, 0.16, 0.54)
		var ccol: Color = it.get("col", Color(1.0, 0.88, 0.44))
		csb.border_color = Color(ccol.r, ccol.g, ccol.b, 0.82)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(9)
		csb.content_margin_left = 10.0; csb.content_margin_right = 10.0
		csb.content_margin_top = 8.0; csb.content_margin_bottom = 8.0
		chip.add_theme_stylebox_override("panel", csb)
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 4)
		chip.add_child(cv)
		var ic := TextureRect.new()
		ic.texture = _Data.get_icon(String(it.get("icon", "gold_coins")))
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var cc := CenterContainer.new()
		cc.add_child(ic)
		cv.add_child(cc)
		var lb := Label.new()
		lb.text = String(it.get("label", "+1"))
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 12)
		lb.add_theme_color_override("font_color", ccol)
		cv.add_child(lb)
		row.add_child(chip)

	var ok_btn := Button.new()
	ok_btn.text = "✦ CONTINUAR"
	ok_btn.custom_minimum_size = Vector2(180, 34)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0.36, 0.24, 0.08, 0.86)
	osb.border_color = Color(1.0, 0.88, 0.44, 0.98)
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(9)
	ok_btn.add_theme_stylebox_override("normal", osb)
	ok_btn.add_theme_stylebox_override("hover", osb)
	ok_btn.pressed.connect(func() -> void:
		_Sfx.play(host, "click")
		ov.queue_free()
	)
	var bc := CenterContainer.new()
	bc.add_child(ok_btn)
	vb.add_child(bc)

	# Animação de materialização AR (pop-in com leve overshoot)
	card.scale = Vector2(0.84, 0.84)
	card.modulate = Color(1, 1, 1, 0.0)
	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.20)
	_Sfx.play(host, "success")
	return ov
