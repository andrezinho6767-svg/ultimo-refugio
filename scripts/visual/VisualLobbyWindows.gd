class_name VisualLobbyWindows
extends Node

# ============================================================================
# Último Refúgio 3D — Janelas Flutuantes do Lobby (v20)
# - Bolsa/Inventário (grid 5x4, raridades, tooltip, equipar/usar)
# - Equipamentos (boneco com 8 slots + atributos totais ao vivo)
# - Forja Normal (slots de item/material, preview +N->+(N+1), VFX sucesso/falha,
#   conectada ao ForgeSys real)
# - Forja Espiritual (paleta violeta-turquesa mística, runas, infusões, VFX)
# - Missões (DailyMissions reais + missões placeholder claramente rotuladas)
# - Loja do Refúgio (compra rápida com ouro real)
# ============================================================================

const _Data := preload("res://scripts/visual/VisualPlaceholderData.gd")
const _Ornaments := preload("res://scripts/visual/VisualUIOrnaments.gd")
const _Sfx := preload("res://scripts/visual/VisualUISound.gd")
const _Extra := preload("res://scripts/visual/VisualLobbyExtraWindows.gd")
const _Popup := preload("res://scripts/visual/VisualRewardPopup.gd")
const _HOLO_SHADER_PATH := "res://shaders/ar_holo_panel.gdshader"

var _host: Control = null
var _hub: Node = null
var _active_panel: PanelContainer = null
var _active_id: String = ""
var _base_panel_pos: Vector2 = Vector2.ZERO
var _confirm_overlay: Control = null

var _selected_bag_idx: int = 0
var _bag_filter: String = "todos"
var _mission_filter: String = "todas"
var _last_shop_feedback: String = ""
var _selected_forge_idx: int = 0
var _selected_spirit_idx: int = 0
var _selected_infusion_idx: int = 0
var _placeholder_missions_state: Array[Dictionary] = []
var _last_forge_feedback: String = ""
var _last_forge_ok: bool = true
var _last_spirit_feedback: String = ""
var _forge_history: Array[String] = []


func setup(host: Control, hub: Node) -> void:
	_host = host
	_hub = hub
	_ensure_demo_equipped()
	_placeholder_missions_state.clear()
	for m in _Data.PLACEHOLDER_MISSIONS:
		_placeholder_missions_state.append((m as Dictionary).duplicate(true))


func close_all() -> void:
	_active_id = ""
	if _active_panel != null and is_instance_valid(_active_panel):
		var p := _active_panel
		_active_panel = null
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "modulate:a", 0.0, 0.14)
		tw.tween_property(p, "scale", Vector2(0.95, 0.48), 0.14)
		tw.chain().tween_callback(p.queue_free)


func open_window(window_id: String) -> void:
	if _host == null or not is_instance_valid(_host):
		return
	if _active_panel != null and is_instance_valid(_active_panel):
		_active_panel.queue_free()
		_active_panel = null
	_active_id = window_id
	_last_forge_feedback = ""
	_last_spirit_feedback = ""

	_active_panel = _dispatch_window(window_id)
	if _active_panel == null:
		return

	_base_panel_pos = _active_panel.position
	_host.add_child(_active_panel)
	_active_panel.pivot_offset = _active_panel.size * 0.5
	_active_panel.modulate = Color(0.85, 1.15, 1.25, 0.0)
	_active_panel.scale = Vector2(0.96, 0.86)
	var tw := _active_panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_active_panel, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_active_panel, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _dispatch_window(wid: String) -> PanelContainer:
	match wid:
		"bag": return _build_bag_window()
		"equipment": return _build_equipment_window()
		"forge": return _build_forge_window()
		"spirit_forge": return _build_spirit_forge_window()
		"missions": return _build_missions_window()
		"shop": return _build_shop_window()
		"stages": return _Extra.build_stages_window(self)
		"talents": return _Extra.build_talents_window(self)
		"achievements": return _Extra.build_achievements_window(self)
		"stats": return _Extra.build_stats_window(self)
		"settings": return _Extra.build_settings_window(self)
		"daily_login": return _Extra.build_daily_login_window(self)
	return null


func relayout_active() -> void:
	if _active_id != "":
		_refresh_current()


func show_level_up_demo() -> void:
	if _host != null:
		var cls_n := "Guerreiro"
		var lvl := 7
		if has_node("/root/SaveManager"):
			var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
			lvl = int(sd.get("lvl", 6)) + 1
			var raw_c := String(sd.get("classe", "warrior")).to_lower()
			var cmap := {"warrior": "Guerreiro", "archer": "Arqueiro", "mage": "Mago", "assassin": "Assassino", "paladin": "Paladino"}
			cls_n = String(cmap.get(raw_c, raw_c.capitalize()))
		_Popup.show_level_up(_host, lvl, cls_n)


func set_parallax_offset(off: Vector2) -> void:
	if _active_panel != null and is_instance_valid(_active_panel):
		_active_panel.position = _base_panel_pos + off * 0.85


func _toast(msg: String, col: Color = Color(0.56, 0.98, 0.86)) -> void:
	if _hub != null and _hub.has_method("show_toast"):
		_hub.call("show_toast", msg, col)


func show_confirm(title_txt: String, body_txt: String, on_ok: Callable) -> void:
	if _host == null or not is_instance_valid(_host):
		return
	if _confirm_overlay != null and is_instance_valid(_confirm_overlay):
		_confirm_overlay.queue_free()
	var ov := Control.new()
	ov.name = "ARConfirmDialog"
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host.add_child(ov)
	_confirm_overlay = ov

	var shell := _make_window_shell("✦ " + title_txt.to_upper(), Vector2(440, 250), Vector2(400, 195), Color(0.05, 0.08, 0.16, 0.72), Color(1.0, 0.80, 0.36, 0.52), Color(1.0, 0.90, 0.56))
	var card: PanelContainer = shell[0]
	var cv: VBoxContainer = shell[1]
	ov.add_child(card)

	var dl := Label.new()
	dl.text = body_txt
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dl.add_theme_font_size_override("font_size", 13)
	dl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	cv.add_child(dl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	cv.add_child(row)
	var b_no := Button.new()
	b_no.text = "CANCELAR"
	b_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_no.custom_minimum_size = Vector2(0, 34)
	b_no.pressed.connect(func() -> void:
		_Sfx.play(self, "close")
		ov.queue_free()
	)
	row.add_child(b_no)
	var b_yes := Button.new()
	b_yes.text = "CONFIRMAR"
	b_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_yes.custom_minimum_size = Vector2(0, 34)
	var ysb := StyleBoxFlat.new()
	ysb.bg_color = Color(0.42, 0.26, 0.10, 0.46)
	ysb.border_color = Color(1.0, 0.86, 0.44, 1.0)
	ysb.set_border_width_all(2)
	ysb.set_corner_radius_all(8)
	b_yes.add_theme_stylebox_override("normal", ysb)
	b_yes.add_theme_stylebox_override("hover", ysb)
	b_yes.pressed.connect(func() -> void:
		ov.queue_free()
		if on_ok.is_valid():
			on_ok.call()
	)
	row.add_child(b_yes)


func _refresh_current() -> void:
	if _hub != null and _hub.has_method("refresh_currencies"):
		_hub.call("refresh_currencies")
	if _active_id != "":
		var cur := _active_id
		var fb_f := _last_forge_feedback
		var fb_ok := _last_forge_ok
		var fb_s := _last_spirit_feedback
		if _active_panel != null and is_instance_valid(_active_panel):
			_active_panel.queue_free()
			_active_panel = null
		_last_forge_feedback = fb_f
		_last_forge_ok = fb_ok
		_last_spirit_feedback = fb_s
		_active_panel = _dispatch_window(cur)
		if _active_panel != null:
			_base_panel_pos = _active_panel.position
			_host.add_child(_active_panel)


# ============================================================================
# HELPERS VISUAIS COMPARTILHADOS
# ============================================================================
func _make_window_shell(title_text: String, pos: Vector2, sz: Vector2, bg_col: Color, border_col: Color, title_col: Color) -> Array:
	# Layout responsivo seguro em 1280x720, 1600x900 e 1920x1080 — NUNCA colide com medalhões nem painel inferior!
	var vp := Vector2(1280, 720)
	if _host != null and is_instance_valid(_host):
		var vr := _host.get_viewport_rect().size
		if vr.x >= 320.0 and vr.y >= 240.0:
			vp = vr
	var is_center := (pos.x >= 340.0 and pos.x <= 520.0)
	var is_right := (pos.x > 520.0)
	var max_h := maxf(340.0, vp.y - 186.0) # strictly above bottom dock (y <= H - 116)
	var safe_w := clampf(sz.x * (vp.x / 1280.0), 356.0, minf(470.0, vp.x * 0.34))
	var safe_h := minf(sz.y * (vp.y / 720.0), max_h)
	var safe_pos := Vector2(118.0, 66.0)
	var tilt_x := -0.022
	if is_center:
		safe_w = minf(420.0, vp.x * 0.40)
		safe_h = minf(sz.y, max_h)
		safe_pos = Vector2((vp.x - safe_w) * 0.5, (vp.y - safe_h) * 0.46)
		tilt_x = 0.0
	elif is_right:
		safe_pos = Vector2(vp.x - 128.0 - safe_w, 66.0)
		tilt_x = 0.022
	else:
		safe_pos = Vector2(118.0, 66.0)
		tilt_x = -0.022

	var panel := PanelContainer.new()
	panel.position = safe_pos
	panel.size = Vector2(safe_w, safe_h)
	panel.custom_minimum_size = Vector2(safe_w, safe_h)
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 14.0
	empty_sb.content_margin_right = 14.0
	empty_sb.content_margin_top = 10.0
	empty_sb.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", empty_sb)

	var holo_bg := ColorRect.new()
	holo_bg.name = "ARHoloBackdrop"
	holo_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	holo_bg.offset_left = -14.0; holo_bg.offset_top = -10.0
	holo_bg.offset_right = 14.0; holo_bg.offset_bottom = 12.0
	holo_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(_HOLO_SHADER_PATH):
		var sm := ShaderMaterial.new()
		sm.shader = load(_HOLO_SHADER_PATH) as Shader
		var is_spirit := ("ESPIRITUAL" in title_text)
		var is_forge := ("FERREIRO" in title_text)
		# Corpo AR altamente translúcido (alpha 0.22-0.28): o cenário 3D brilha através do painel!
		var tint := Color(0.08, 0.04, 0.18, 0.26) if is_spirit else (Color(0.14, 0.08, 0.05, 0.24) if is_forge else Color(0.04, 0.09, 0.17, 0.24))
		var edge := Color(0.42, 0.96, 1.00, 0.52) if is_spirit else (Color(1.00, 0.72, 0.28, 0.52) if is_forge else Color(0.42, 0.94, 1.00, 0.48))
		var gold := Color(0.80, 0.48, 1.00, 0.52) if is_spirit else Color(1.00, 0.86, 0.42, 0.52)
		sm.set_shader_parameter("tint_color", tint)
		sm.set_shader_parameter("edge_color", edge)
		sm.set_shader_parameter("gold_accent", gold)
		sm.set_shader_parameter("corner_radius", 0.032)
		sm.set_shader_parameter("border_width", 0.0048)
		sm.set_shader_parameter("tilt_x", tilt_x)
		holo_bg.material = sm
	else:
		holo_bg.color = Color(bg_col.r, bg_col.g, bg_col.b, 0.28)
	panel.add_child(holo_bg)

	var outer_vb := VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 8)
	panel.add_child(outer_vb)

	var hdr := HBoxContainer.new()
	outer_vb.add_child(hdr)
	var tlbl := Label.new()
	tlbl.text = title_text
	tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tlbl.add_theme_font_size_override("font_size", 17)
	tlbl.add_theme_color_override("font_color", title_col)
	tlbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10, 0.46))
	tlbl.add_theme_constant_override("outline_size", 3)
	hdr.add_child(tlbl)

	var xbtn := Button.new()
	xbtn.text = "✕"
	xbtn.custom_minimum_size = Vector2(28, 26)
	var xsb := StyleBoxFlat.new()
	xsb.bg_color = Color(0.06, 0.12, 0.22, 0.50)
	xsb.border_color = Color(border_col.r, border_col.g, border_col.b, 0.85)
	xsb.set_border_width_all(1)
	xsb.set_corner_radius_all(7)
	xbtn.add_theme_stylebox_override("normal", xsb)
	xbtn.add_theme_stylebox_override("hover", xsb)
	xbtn.pressed.connect(func() -> void:
		if _hub != null and _hub.has_method("close_active_window"):
			_hub.call("close_active_window")
		else:
			close_all()
	)
	hdr.add_child(xbtn)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(border_col.r, border_col.g, border_col.b, 0.65)
	outer_vb.add_child(sep)

	# v21 final: o ScrollContainer externo colapsava as listas internas (missões, loja,
	# fases, talentos, conquistas) para altura 0. O conteúdo volta a ser filho direto,
	# e o painel recorta qualquer excesso para nunca invadir o painel inferior.
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	outer_vb.add_child(vbox)
	panel.clip_contents = true

	return [panel, vbox]


func _make_item_slot_button(item: Dictionary, selected: bool, slot_sz: Vector2 = Vector2(56, 56)) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = slot_sz
	var rcol := _Data.rarity_color(item) if not item.is_empty() else Color(0.32, 0.30, 0.42, 0.65)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.10, 0.22, 0.46) if not item.is_empty() else Color(0.06, 0.06, 0.12, 0.72)
	sb.border_color = Color(1.0, 0.95, 0.68, 1.0) if selected else rcol
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(10)
	if selected:
		sb.shadow_color = Color(rcol.r, rcol.g, rcol.b, 0.55)
		sb.shadow_size = 8
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)

	if not item.is_empty():
		var ic := TextureRect.new()
		ic.texture = _Data.icon_for_item(item)
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 5; ic.offset_top = 5; ic.offset_right = -5; ic.offset_bottom = -5
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ic)

		var flvl := int(item.get("forge", 0))
		if flvl > 0:
			var badge := Label.new()
			badge.text = "+%d" % flvl
			badge.position = Vector2(slot_sz.x - 28, 3)
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
			badge.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.10))
			badge.add_theme_constant_override("outline_size", 3)
			btn.add_child(badge)

		if item.has("spirit_infusion"):
			var spb := Label.new()
			spb.text = "◈"
			spb.position = Vector2(5, 3)
			spb.add_theme_font_size_override("font_size", 12)
			spb.add_theme_color_override("font_color", Color(0.45, 0.96, 0.52))
			btn.add_child(spb)

	return btn


func _get_inventory() -> Array:
	if has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
		return sd.get("inv", [])
	return []


func _get_equipped() -> Dictionary:
	if has_node("/root/EquipSys"):
		return get_node("/root/EquipSys").get("equipped")
	return {}


func _fmt_num(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		if c > 0 and c % 3 == 0:
			out = "." + out
		out = s[i] + out
		c += 1
	return ("-" + out) if n < 0 else out


func _format_stats(item: Dictionary) -> String:
	var parts: Array[String] = []
	var st: Dictionary = item.get("stats", {})
	for k in st:
		parts.append("%s +%d" % [String(k).to_upper(), int(round(float(st[k])))])
	if item.has("efeito"):
		parts.append("Efeito: %s (+%s)" % [String(item["efeito"]).capitalize(), str(item.get("valor", 0))])
	if item.has("spirit_infusion"):
		parts.append("◈ %s" % String(item["spirit_infusion"]))
	return "  •  ".join(parts) if not parts.is_empty() else "Item de utilidade"


# ============================================================================
# 1. JANELA BOLSA / INVENTÁRIO
# ============================================================================
func _item_matches_filter(item: Dictionary, filt: String) -> bool:
	if filt == "todos":
		return true
	var sl := String(item.get("slot", "")).to_lower()
	if filt == "armas":
		return sl in ["arma", "secundaria"]
	if filt == "armaduras":
		return sl in ["capacete", "armadura", "botas"]
	if filt == "acessorios":
		return sl in ["anel", "colar", "pulseira"]
	if filt == "pocoes":
		return sl == ""
	return true


func _build_bag_window() -> PanelContainer:
	var inv := _get_inventory()
	var shell := _make_window_shell("✦ BOLSA (%d/20)" % mini(inv.size(), 20), Vector2(136, 66), Vector2(398, 468), Color(0.06, 0.05, 0.14, 0.46), Color(0.90, 0.74, 0.36, 0.46), Color(1.0, 0.88, 0.54))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	# Abas de Filtro da Bolsa
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	vbox.add_child(tabs)
	for ft in [["todos", "Todos"], ["armas", "Armas"], ["armaduras", "Armad."], ["acessorios", "Acess."], ["pocoes", "Poções"]]:
		var tb := Button.new()
		tb.text = String(ft[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 26)
		tb.add_theme_font_size_override("font_size", 11)
		var is_on := _bag_filter == String(ft[0])
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color(0.28, 0.20, 0.10, 0.52) if is_on else Color(0.09, 0.08, 0.18, 0.88)
		tsb.border_color = Color(0.98, 0.82, 0.40, 1.0) if is_on else Color(0.45, 0.40, 0.54, 0.65)
		tsb.set_border_width_all(1)
		tsb.set_corner_radius_all(6)
		tb.add_theme_stylebox_override("normal", tsb)
		tb.add_theme_stylebox_override("hover", tsb)
		tb.add_theme_stylebox_override("pressed", tsb)
		var fkey := String(ft[0])
		tb.pressed.connect(func() -> void:
			_bag_filter = fkey
			_refresh_current()
		)
		tabs.add_child(tb)

	var filtered_indices: Array[int] = []
	for i in range(inv.size()):
		if _item_matches_filter(inv[i] as Dictionary, _bag_filter):
			filtered_indices.append(i)
	if not filtered_indices.is_empty() and not (_selected_bag_idx in filtered_indices):
		_selected_bag_idx = filtered_indices[0]

	# Grade 5x3 (15 slots visíveis com filtro + scroll leve se precisar)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(grid)

	for slot_i in range(15):
		var real_idx: int = filtered_indices[slot_i] if slot_i < filtered_indices.size() else -1
		var item: Dictionary = inv[real_idx] if real_idx >= 0 else {}
		var btn := _make_item_slot_button(item, real_idx == _selected_bag_idx and not item.is_empty(), Vector2(64, 64))
		if real_idx >= 0:
			var idx := real_idx
			btn.pressed.connect(func() -> void:
				_selected_bag_idx = idx
				_refresh_current()
			)
		grid.add_child(btn)

	# Cartão Tooltip / Detalhes do item selecionado
	var tip := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.09, 0.08, 0.19, 0.48)
	tsb.border_color = Color(0.76, 0.62, 0.32, 0.75)
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(10)
	tsb.content_margin_left = 12; tsb.content_margin_right = 12; tsb.content_margin_top = 8; tsb.content_margin_bottom = 8
	tip.add_theme_stylebox_override("panel", tsb)
	vbox.add_child(tip)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	tip.add_child(tv)

	if _selected_bag_idx < inv.size():
		var sel: Dictionary = inv[_selected_bag_idx]
		var rkey := _Data.rarity_key(sel)
		var rcol := _Data.rarity_color(sel)
		var flvl := int(sel.get("forge", 0))
		var head_row := HBoxContainer.new()
		head_row.add_theme_constant_override("separation", 10)
		tv.add_child(head_row)

		var ic_frame := PanelContainer.new()
		ic_frame.custom_minimum_size = Vector2(54, 54)
		var ifsb := StyleBoxFlat.new()
		ifsb.bg_color = Color(0.06, 0.06, 0.14, 0.52)
		ifsb.border_color = rcol
		ifsb.set_border_width_all(2)
		ifsb.set_corner_radius_all(8)
		ifsb.content_margin_left = 4; ifsb.content_margin_right = 4; ifsb.content_margin_top = 4; ifsb.content_margin_bottom = 4
		ic_frame.add_theme_stylebox_override("panel", ifsb)
		var ic_tr := TextureRect.new()
		ic_tr.texture = _Data.icon_for_item(sel)
		ic_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_frame.add_child(ic_tr)
		head_row.add_child(ic_frame)

		var meta_v := VBoxContainer.new()
		meta_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_v.add_theme_constant_override("separation", 2)
		head_row.add_child(meta_v)

		var name_lbl := Label.new()
		name_lbl.text = "%s%s  [%s]" % [String(sel.get("nome", "Item")), (" +%d" % flvl) if flvl > 0 else "", String(_Data.RARITY_LABELS.get(rkey, "Comum"))]
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", rcol)
		meta_v.add_child(name_lbl)

		var st_d: Dictionary = sel.get("stats", {})
		var item_pwr := int(st_d.get("atk", 0)) * 2 + int(st_d.get("def", 0)) * 2 + int(st_d.get("vida", 0)) / 5 + int(st_d.get("vel", 0)) * 4
		var stat_lbl := Label.new()
		stat_lbl.text = _format_stats(sel) + (("  •  Poder %d" % item_pwr) if item_pwr > 0 else "")
		stat_lbl.add_theme_font_size_override("font_size", 12)
		stat_lbl.add_theme_color_override("font_color", Color(0.94, 0.95, 1.0))
		meta_v.add_child(stat_lbl)

		# Comparativo AR com o item atualmente equipado no mesmo slot (deltas em verde/vermelho!)
		var cmp_slot := String(sel.get("slot", ""))
		if cmp_slot != "":
			var eq_map := _get_equipped()
			var cur_eq: Dictionary = eq_map.get(cmp_slot, {}) if eq_map.has(cmp_slot) and eq_map[cmp_slot] is Dictionary else {}
			var cur_st: Dictionary = cur_eq.get("stats", {})
			var cmp_row := HBoxContainer.new()
			cmp_row.add_theme_constant_override("separation", 8)
			var cmp_hdr := Label.new()
			cmp_hdr.text = "vs Equipado:"
			cmp_hdr.add_theme_font_size_override("font_size", 10)
			cmp_hdr.add_theme_color_override("font_color", Color(0.68, 0.86, 0.96))
			cmp_row.add_child(cmp_hdr)
			var any_delta := false
			for sk in ["atk", "def", "vida", "vel"]:
				var dval := int(st_d.get(sk, 0)) - int(cur_st.get(sk, 0))
				if dval != 0:
					any_delta = true
					var dl := Label.new()
					dl.text = ("%+d %s" % [dval, sk.to_upper()])
					dl.add_theme_font_size_override("font_size", 11)
					dl.add_theme_color_override("font_color", Color(0.36, 0.98, 0.56) if dval > 0 else Color(1.0, 0.44, 0.44))
					cmp_row.add_child(dl)
			if not any_delta:
				var eq_l := Label.new()
				eq_l.text = "Igual ao equipado"
				eq_l.add_theme_font_size_override("font_size", 10)
				eq_l.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88))
				cmp_row.add_child(eq_l)
			meta_v.add_child(cmp_row)

		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 10)
		tv.add_child(act_row)

		var slot_s := String(sel.get("slot", ""))
		if slot_s != "":
			var eq_btn := Button.new()
			eq_btn.text = "EQUIPAR (%s)" % String(_Data.SLOT_LABELS.get(slot_s, slot_s))
			eq_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			eq_btn.pressed.connect(func() -> void: _equip_bag_item(_selected_bag_idx))
			act_row.add_child(eq_btn)

			var fg_btn := Button.new()
			fg_btn.text = "FORJAR"
			fg_btn.pressed.connect(func() -> void:
				_selected_forge_idx = _selected_bag_idx
				if _hub != null and _hub.has_method("open_window"):
					_hub.call("open_window", "forge")
			)
			act_row.add_child(fg_btn)

			var sell_val := maxi(25, 30 + flvl * 25 + item_pwr * 2)
			var sell_btn := Button.new()
			sell_btn.text = "VENDER (+%d)" % sell_val
			sell_btn.tooltip_text = "Vender este item por %d Ouro" % sell_val
			var sell_idx := _selected_bag_idx
			var sell_nm := String(sel.get("nome", "Item"))
			sell_btn.pressed.connect(func() -> void:
				show_confirm("Vender Equipamento?", "Vender '%s' por +%d Ouro?" % [sell_nm, sell_val], func() -> void:
					_sell_bag_item(sell_idx, sell_val)
				)
			)
			act_row.add_child(sell_btn)

			var salv_btn := Button.new()
			salv_btn.text = "RECICLAR"
			salv_btn.tooltip_text = "Reciclar item em +1 Pedra +1 e +1 Frag. Espiritual"
			salv_btn.pressed.connect(func() -> void:
				show_confirm("Reciclar Equipamento?", "Desmontar '%s' para obter +1 Pedra +1 e +1 Frag. Espiritual?" % sell_nm, func() -> void:
					_salvage_bag_item(sell_idx)
				)
			)
			act_row.add_child(salv_btn)
		else:
			var use_btn := Button.new()
			use_btn.text = "USAR CONSUMÍVEL"
			use_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			use_btn.pressed.connect(func() -> void: _use_bag_item(_selected_bag_idx))
			act_row.add_child(use_btn)
	else:
		var empty_lbl := Label.new()
		empty_lbl.text = "Bolsa vazia. Derrote inimigos ou visite a Loja!"
		tv.add_child(empty_lbl)

	return panel


func _salvage_bag_item(idx: int) -> void:
	if not has_node("/root/SaveManager"):
		return
	var sm := get_node("/root/SaveManager")
	var sd: Dictionary = sm.get("save_data")
	var inv: Array = sd.get("inv", [])
	if idx < 0 or idx >= inv.size():
		return
	var nm := String((inv[idx] as Dictionary).get("nome", "Item"))
	inv.remove_at(idx)
	sd["inv"] = inv
	var mt: Dictionary = sd.get("mat", {})
	mt["pedra"] = int(mt.get("pedra", 0)) + 1
	mt["frag"] = int(mt.get("frag", 0)) + 1
	sd["mat"] = mt
	if sm.has_method("save_game"):
		sm.call("save_game")
	_Sfx.play(self, "success")
	_toast("✦ '%s' reciclado: +1 Pedra +1, +1 Frag. Espiritual!" % nm, Color(0.56, 0.96, 1.0))
	_refresh_current()


func _sell_bag_item(idx: int, gold_val: int) -> void:
	if not has_node("/root/SaveManager"):
		return
	var save := get_node("/root/SaveManager")
	var sd: Dictionary = save.get("save_data")
	var inv: Array = sd.get("inv", [])
	if idx < 0 or idx >= inv.size():
		return
	var nm := String(inv[idx].get("nome", "Item"))
	inv.remove_at(idx)
	sd["ouro"] = int(sd.get("ouro", 0)) + gold_val
	save.call("store")
	_Sfx.play(self, "reward")
	_selected_bag_idx = mini(_selected_bag_idx, maxi(0, inv.size() - 1))
	_toast("✦ Vendido: %s (+%d Ouro)" % [nm, gold_val], Color(1.0, 0.88, 0.44))
	_refresh_current()


func _equip_bag_item(idx: int) -> void:
	var inv := _get_inventory()
	if idx < 0 or idx >= inv.size() or not has_node("/root/EquipSys"):
		return
	var item: Dictionary = inv[idx]
	var slot := String(item.get("slot", ""))
	if slot == "":
		return
	var eq_sys := get_node("/root/EquipSys")
	var prev: Dictionary = eq_sys.call("unequip", slot)
	inv.remove_at(idx)
	if not prev.is_empty():
		inv.append(prev)
	eq_sys.call("equip", slot, item)
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").call("store")
	_refresh_current()


func _use_bag_item(idx: int) -> void:
	var inv := _get_inventory()
	if idx < 0 or idx >= inv.size():
		return
	inv.remove_at(idx)
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").call("store")
	_refresh_current()


# ============================================================================
# 2. JANELA EQUIPAMENTOS (BONECO + 8 SLOTS + ATRIBUTOS TOTAIS)
# ============================================================================
func _build_equipment_window() -> PanelContainer:
	var shell := _make_window_shell("✦ EQUIPAMENTOS DO HERÓI", Vector2(136, 66), Vector2(398, 468), Color(0.06, 0.06, 0.16, 0.46), Color(0.46, 0.76, 0.98, 0.90), Color(0.76, 0.92, 1.0))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var eq := _get_equipped()
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(body)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 10)
	body.add_child(left_col)

	var doll_box := PanelContainer.new()
	doll_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.08, 0.09, 0.22, 0.85)
	dsb.border_color = Color(0.44, 0.68, 0.92, 0.65)
	dsb.set_border_width_all(1)
	dsb.set_corner_radius_all(12)
	doll_box.add_theme_stylebox_override("panel", dsb)
	body.add_child(doll_box)

	var dv := VBoxContainer.new()
	dv.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_theme_constant_override("separation", 8)
	doll_box.add_child(dv)

	var doll_emblem := _Ornaments.HeroDollEmblemControl.new()
	dv.add_child(doll_emblem)

	var cls_key := "warrior"
	if has_node("/root/SaveManager"):
		cls_key = String(get_node("/root/SaveManager").get("save_data").get("classe", "warrior")).to_lower()
	var stats := {"atk": 0, "def": 0, "vida": 0, "vel": 0}
	if has_node("/root/EquipSys"):
		stats = get_node("/root/EquipSys").call("get_total_stats")
	var total_pwr := int(stats.get("atk", 0)) + int(stats.get("def", 0)) + int(stats.get("vida", 0)) / 5 + int(stats.get("vel", 0)) * 10

	var pt_map := {"warrior": "Guerreiro", "archer": "Arqueiro", "ninja": "Ninja", "taoist": "Taoísta", "trojan": "Trojan"}
	var cls_name := String(pt_map.get(cls_key, cls_key.capitalize()))

	var pwr_lbl := Label.new()
	pwr_lbl.text = "✦ Poder: %s" % _fmt_num(total_pwr)
	pwr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pwr_lbl.add_theme_font_size_override("font_size", 14)
	pwr_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	dv.add_child(pwr_lbl)

	var doll_lbl := Label.new()
	doll_lbl.text = "%s
Clique em um slot equipado
para devolver à Bolsa" % cls_name
	doll_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	doll_lbl.add_theme_font_size_override("font_size", 11)
	doll_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.52))
	dv.add_child(doll_lbl)
	var auto_btn := Button.new()
	auto_btn.text = "✦ AUTO-EQUIPAR"
	auto_btn.custom_minimum_size = Vector2(138, 30)
	auto_btn.add_theme_font_size_override("font_size", 11)
	auto_btn.pressed.connect(_auto_equip_best)
	dv.add_child(auto_btn)

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 10)
	body.add_child(right_col)

	var left_slots := ["capacete", "armadura", "arma", "secundaria"]
	var right_slots := ["colar", "anel", "pulseira", "botas"]

	for s_id in left_slots:
		left_col.add_child(_make_equip_slot_row(s_id, eq.get(s_id, {})))
	for s_id in right_slots:
		right_col.add_child(_make_equip_slot_row(s_id, eq.get(s_id, {})))

	# Faixa inferior de Atributos Totais
	var stat_bar := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.05, 0.08, 0.16, 0.58)
	ssb.border_color = Color(0.88, 0.72, 0.36, 0.80)
	ssb.set_border_width_all(1)
	ssb.set_corner_radius_all(9)
	ssb.content_margin_left = 12; ssb.content_margin_right = 12; ssb.content_margin_top = 8; ssb.content_margin_bottom = 8
	stat_bar.add_theme_stylebox_override("panel", ssb)
	vbox.add_child(stat_bar)

	var slbl := Label.new()
	slbl.text = "ATK +%s  •  DEF +%s  •  VIDA +%s  •  VEL +%s" % [_fmt_num(int(stats.get("atk", 0))), _fmt_num(int(stats.get("def", 0))), _fmt_num(int(stats.get("vida", 0))), _fmt_num(int(stats.get("vel", 0)))]
	slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slbl.add_theme_font_size_override("font_size", 13)
	slbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	stat_bar.add_child(slbl)

	return panel


func _make_equip_slot_row(slot_id: String, item: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	var btn := _make_item_slot_button(item, false, Vector2(68, 68))
	if item.is_empty():
		var ghost := TextureRect.new()
		ghost.texture = _Data.ghost_icon_for_slot(slot_id)
		ghost.set_anchors_preset(Control.PRESET_FULL_RECT)
		ghost.offset_left = 12; ghost.offset_top = 12; ghost.offset_right = -12; ghost.offset_bottom = -12
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghost.modulate = Color(0.65, 0.72, 0.90, 0.24)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ghost)
	if not item.is_empty():
		var sid := slot_id
		btn.pressed.connect(func() -> void:
			if has_node("/root/EquipSys") and has_node("/root/SaveManager"):
				var prev: Dictionary = get_node("/root/EquipSys").call("unequip", sid)
				if not prev.is_empty():
					var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
					var inv: Array = sd.get("inv", [])
					inv.append(prev)
					get_node("/root/SaveManager").call("store")
				_refresh_current()
		)
	box.add_child(btn)
	var lbl := Label.new()
	lbl.text = String(_Data.SLOT_LABELS.get(slot_id, slot_id))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.46))
	box.add_child(lbl)
	return box


# ============================================================================
# 3. JANELA FORJA NORMAL (LIGADA AO ForgeSys REAL + VFX DE SUCESSO/FALHA)
# ============================================================================
func _build_forge_window() -> PanelContainer:
	var shell := _make_window_shell("⚒ FORJA DO FERREIRO", Vector2(746, 66), Vector2(398, 468), Color(0.11, 0.06, 0.05, 0.93), Color(0.98, 0.66, 0.24, 0.46), Color(1.0, 0.84, 0.44))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var inv := _get_inventory()
	var gear_indices: Array[int] = []
	for i in range(inv.size()):
		if String((inv[i] as Dictionary).get("slot", "")) != "":
			gear_indices.append(i)
	if not gear_indices.is_empty() and not (_selected_forge_idx in gear_indices):
		_selected_forge_idx = gear_indices[0]

	# Faixa de seleção rápida de equipamento
	var sel_lbl := Label.new()
	sel_lbl.text = "Escolha o equipamento na Bolsa:"
	sel_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(sel_lbl)

	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6)
	vbox.add_child(strip)
	for gidx in gear_indices.slice(0, 6):
		var it: Dictionary = inv[int(gidx)]
		var b := _make_item_slot_button(it, int(gidx) == _selected_forge_idx, Vector2(54, 54))
		var pick: int = int(gidx)
		b.pressed.connect(func() -> void:
			_selected_forge_idx = pick
			_last_forge_feedback = ""
			_refresh_current()
		)
		strip.add_child(b)

	# Slots centrais: Item + Materiais (Pedra +1, Broca Estelar)
	var mid_row := HBoxContainer.new()
	mid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_row.add_theme_constant_override("separation", 18)
	vbox.add_child(mid_row)

	var sel_item: Dictionary = inv[_selected_forge_idx] if (_selected_forge_idx < inv.size() and not gear_indices.is_empty()) else {}
	mid_row.add_child(_make_labeled_slot("EQUIPAMENTO", sel_item, Vector2(68, 68)))

	var mat_data := {}
	if has_node("/root/SaveManager"):
		mat_data = get_node("/root/SaveManager").get("save_data").get("mat", {})
	var need_lv := 1
	var sel_plus := int(sel_item.get("forge", 0)) if not sel_item.is_empty() else 0
	need_lv = mini(12, sel_plus + 1)
	var stone_label := "Pedra +%d" % need_lv
	var stone_count := int(mat_data.get("pedra", 0)) if need_lv <= 1 else int(mat_data.get("pedra_%d" % need_lv, 0))
	mid_row.add_child(_make_material_slot(stone_label, "ore_stone", stone_count))
	mid_row.add_child(_make_material_slot("Broca", "pearl_dragon", int(mat_data.get("broca", 0))))

	# Caixa de Preview de Resultado (+N -> +(N+1))
	var prev_box := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.16, 0.09, 0.07, 0.46)
	psb.border_color = Color(0.92, 0.62, 0.24, 0.80)
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(10)
	psb.content_margin_left = 12; psb.content_margin_right = 12; psb.content_margin_top = 10; psb.content_margin_bottom = 10
	prev_box.add_theme_stylebox_override("panel", psb)
	vbox.add_child(prev_box)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	prev_box.add_child(pv)

	if not sel_item.is_empty():
		var cur_f := int(sel_item.get("forge", 0))
		var cost := (cur_f + 1) * 60
		var stone_need := 2 if cur_f <= 0 else 1
		var chance := 100
		if has_node("/root/ForgeSys"):
			var forge_sys = get_node("/root/ForgeSys")
			if forge_sys.has_method("cost_for"):
				cost = int(forge_sys.cost_for(sel_item))
			if forge_sys.has_method("stones_needed_for"):
				stone_need = int(forge_sys.stones_needed_for(sel_item))
			if forge_sys.has_method("chance_for"):
				chance = int(round(float(forge_sys.chance_for(sel_item)) * 100.0))
		var ptitle := Label.new()
		ptitle.text = "%s  (+%d  →  +%d)" % [String(sel_item.get("nome", "Item")), cur_f, cur_f + 1]
		ptitle.add_theme_font_size_override("font_size", 16)
		ptitle.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
		pv.add_child(ptitle)

		var delta_parts: Array[String] = []
		var st: Dictionary = sel_item.get("stats", {})
		for k in st:
			var v0 := int(st[k])
			var v1 := int(v0 * 1.12)
			delta_parts.append("%s: %d → %d" % [String(k).to_upper(), v0, maxi(v1, v0 + 1)])
		var pd := Label.new()
		pd.text = "Prévia: " + ("  •  ".join(delta_parts) if not delta_parts.is_empty() else "+12% Atributos")
		pd.add_theme_font_size_override("font_size", 13)
		pd.add_theme_color_override("font_color", Color(0.56, 0.96, 0.64))
		pv.add_child(pd)

		var pc := Label.new()
		pc.text = "Custo: %d Ouro  •  %d× Pedra +%d  •  Sucesso garantido" % [cost, stone_need, cur_f + 1]
		pc.add_theme_font_size_override("font_size", 13)
		pc.add_theme_color_override("font_color", Color(0.96, 0.86, 0.72))
		pv.add_child(pc)

		var cbar := ProgressBar.new()
		cbar.min_value = 0; cbar.max_value = 100; cbar.value = chance
		cbar.show_percentage = false
		cbar.custom_minimum_size = Vector2(0, 10)
		var cb_fill := StyleBoxFlat.new()
		cb_fill.bg_color = Color(0.36, 0.88, 0.50) if chance >= 75 else (Color(0.98, 0.74, 0.24) if chance >= 45 else Color(0.96, 0.34, 0.34))
		cb_fill.set_corner_radius_all(4)
		var cb_bg := StyleBoxFlat.new()
		cb_bg.bg_color = Color(0.08, 0.05, 0.05, 0.90)
		cb_bg.set_corner_radius_all(4)
		cbar.add_theme_stylebox_override("fill", cb_fill)
		cbar.add_theme_stylebox_override("background", cb_bg)
		pv.add_child(cbar)

		var fbtn := Button.new()
		fbtn.text = "⚒  REFINAR +%d (%d OURO)" % [cur_f + 1, cost]
		fbtn.custom_minimum_size = Vector2(0, 44)
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = Color(0.46, 0.24, 0.08, 0.52)
		fsb.border_color = Color(1.0, 0.76, 0.30, 0.98)
		fsb.set_border_width_all(2)
		fsb.set_corner_radius_all(9)
		var fsbh := fsb.duplicate() as StyleBoxFlat
		fsbh.bg_color = Color(0.58, 0.32, 0.11, 0.98)
		fbtn.add_theme_stylebox_override("normal", fsb)
		fbtn.add_theme_stylebox_override("hover", fsbh)
		fbtn.add_theme_stylebox_override("pressed", fsb)
		fbtn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
		fbtn.pressed.connect(func() -> void: _do_normal_forge(_selected_forge_idx, panel))
		vbox.add_child(fbtn)
	else:
		var no_lbl := Label.new()
		no_lbl.text = "Nenhum equipamento disponível na Bolsa para forjar."
		pv.add_child(no_lbl)

	if _last_forge_feedback != "":
		var fb := Label.new()
		fb.text = _last_forge_feedback
		fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fb.add_theme_font_size_override("font_size", 15)
		fb.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44) if _last_forge_ok else Color(1.0, 0.42, 0.42))
		vbox.add_child(fb)

	if not _forge_history.is_empty():
		var hbox_log := PanelContainer.new()
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(0.05, 0.08, 0.15, 0.44)
		hsb.border_color = Color(0.92, 0.72, 0.34, 0.50)
		hsb.set_border_width_all(1)
		hsb.set_corner_radius_all(8)
		hsb.content_margin_left = 8; hsb.content_margin_right = 8; hsb.content_margin_top = 5; hsb.content_margin_bottom = 5
		hbox_log.add_theme_stylebox_override("panel", hsb)
		var lv := VBoxContainer.new()
		lv.add_theme_constant_override("separation", 2)
		var lh := Label.new()
		lh.text = "HISTÓRICO DA FORJA"
		lh.add_theme_font_size_override("font_size", 10)
		lh.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
		lv.add_child(lh)
		for entry_s in _forge_history.slice(0, 3):
			var el := Label.new()
			el.text = "• " + entry_s
			el.add_theme_font_size_override("font_size", 10)
			el.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
			lv.add_child(el)
		hbox_log.add_child(lv)
		vbox.add_child(hbox_log)

	return panel


func _do_normal_forge(idx: int, panel: PanelContainer) -> void:
	var res := {"success": false, "msg": "ForgeSys indisponível"}
	if has_node("/root/ForgeSys"):
		res = get_node("/root/ForgeSys").call("forge", idx)
	_last_forge_ok = bool(res.get("success", false))
	_last_forge_feedback = (("✦ " if _last_forge_ok else "✕ ") + String(res.get("msg", ""))).replace(".0", "")
	if _last_forge_ok:
		# Marca progresso na missão placeholder de forja
		for m in _placeholder_missions_state:
			if String(m.get("id", "")) == "bounty_forge":
				m["progresso"] = 1
	_forge_history.push_front("[Forja] " + _last_forge_feedback)
	if _forge_history.size() > 5: _forge_history.resize(5)
	_toast(_last_forge_feedback, Color(1.0, 0.88, 0.42) if _last_forge_ok else Color(1.0, 0.45, 0.45))
	_play_panel_vfx(panel, Color(1.0, 0.86, 0.36) if _last_forge_ok else Color(1.0, 0.28, 0.28), _last_forge_ok)
	call_deferred("_refresh_current")


# ============================================================================
# 4. JANELA FORJA ESPIRITUAL (PALETA VIOLETA-TURQUESA + RUNAS + VFX ARCANO)
# ============================================================================
func _build_spirit_forge_window() -> PanelContainer:
	var shell := _make_window_shell("◈ FORJA ESPIRITUAL ASTRAL", Vector2(746, 66), Vector2(398, 468), Color(0.07, 0.04, 0.17, 0.46), Color(0.46, 0.94, 0.96, 0.46), Color(0.68, 0.98, 1.0))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var inv := _get_inventory()
	var gear_indices: Array[int] = []
	for i in range(inv.size()):
		if String((inv[i] as Dictionary).get("slot", "")) != "":
			gear_indices.append(i)
	if not gear_indices.is_empty() and not (_selected_spirit_idx in gear_indices):
		_selected_spirit_idx = gear_indices[0]

	var rune_banner := Label.new()
	rune_banner.text = "✦ ALTAR DAS ESSÊNCIAS CREPUSCULARES ✦"
	rune_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rune_banner.add_theme_font_size_override("font_size", 11)
	rune_banner.add_theme_color_override("font_color", Color(0.76, 0.60, 1.0, 0.46))
	vbox.add_child(rune_banner)

	var s_strip := HBoxContainer.new()
	s_strip.add_theme_constant_override("separation", 6)
	vbox.add_child(s_strip)
	for sgidx in gear_indices.slice(0, 6):
		var sit: Dictionary = inv[int(sgidx)]
		var sb_i := _make_item_slot_button(sit, int(sgidx) == _selected_spirit_idx, Vector2(52, 52))
		var spick: int = int(sgidx)
		sb_i.pressed.connect(func() -> void:
			_selected_spirit_idx = spick
			_last_spirit_feedback = ""
			_refresh_current()
		)
		s_strip.add_child(sb_i)

	# Slots centrais: Relíquia + Fragmento Espiritual + Essência Astral
	var mat_data := {}
	var jade_amt := 0
	if has_node("/root/SaveManager"):
		var sd: Dictionary = get_node("/root/SaveManager").get("save_data")
		mat_data = sd.get("mat", {})
		jade_amt = int(sd.get("jade", 0))

	var altar_wrap := Control.new()
	altar_wrap.custom_minimum_size = Vector2(360, 102)
	vbox.add_child(altar_wrap)
	var runic := _Ornaments.RunicCircleControl.new()
	runic.set_anchors_preset(Control.PRESET_FULL_RECT)
	runic.offset_top = -12.0
	runic.offset_bottom = -12.0
	altar_wrap.add_child(runic)
	var mid_row := HBoxContainer.new()
	mid_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_row.add_theme_constant_override("separation", 16)
	altar_wrap.add_child(mid_row)

	var sel_item: Dictionary = inv[_selected_spirit_idx] if (_selected_spirit_idx < inv.size() and not gear_indices.is_empty()) else {}
	mid_row.add_child(_make_labeled_slot("RELÍQUIA", sel_item, Vector2(66, 66)))
	mid_row.add_child(_make_material_slot("Frag. Espir.", "spirit_frag", int(mat_data.get("frag", 0))))
	mid_row.add_child(_make_material_slot("Essência", "spirit_essence", int(mat_data.get("essencia", 0))))

	# Seletor de Infusão Espiritual (4 bênçãos místicas)
	var inf_grid := GridContainer.new()
	inf_grid.columns = 2
	inf_grid.add_theme_constant_override("h_separation", 8)
	inf_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(inf_grid)

	for ii in range(_Data.SPIRIT_INFUSIONS.size()):
		var inf: Dictionary = _Data.SPIRIT_INFUSIONS[ii]
		var ib := Button.new()
		ib.text = "◈ %s" % String(inf["nome"])
		ib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ib.custom_minimum_size = Vector2(0, 36)
		var is_sel := ii == _selected_infusion_idx
		var isb := StyleBoxFlat.new()
		isb.bg_color = Color(0.22, 0.12, 0.44, 0.52) if is_sel else Color(0.10, 0.07, 0.24, 0.90)
		isb.border_color = Color(0.46, 0.96, 0.96, 1.0) if is_sel else Color(0.54, 0.38, 0.84, 0.72)
		isb.set_border_width_all(2 if is_sel else 1)
		isb.set_corner_radius_all(8)
		ib.add_theme_stylebox_override("normal", isb)
		ib.add_theme_stylebox_override("hover", isb)
		ib.add_theme_stylebox_override("pressed", isb)
		var pick_i := ii
		ib.pressed.connect(func() -> void:
			_selected_infusion_idx = pick_i
			_last_spirit_feedback = ""
			_refresh_current()
		)
		inf_grid.add_child(ib)

	var cur_inf: Dictionary = _Data.SPIRIT_INFUSIONS[_selected_infusion_idx]
	var prev := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.10, 0.06, 0.22, 0.58)
	psb.border_color = Color(0.48, 0.92, 0.96, 0.78)
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(10)
	psb.content_margin_left = 12; psb.content_margin_right = 12; psb.content_margin_top = 8; psb.content_margin_bottom = 8
	prev.add_theme_stylebox_override("panel", psb)
	vbox.add_child(prev)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	prev.add_child(pv)

	var pt := Label.new()
	pt.text = "✦ Bênção Astral: %s" % String(cur_inf["nome"])
	pt.add_theme_font_size_override("font_size", 15)
	pt.add_theme_color_override("font_color", Color(0.56, 0.98, 0.52))
	pv.add_child(pt)

	var pd := Label.new()
	pd.text = "%s
Custo: %d Frag. Espirituais + %d Jade (Você tem %d Jade)" % [String(cur_inf["desc"]), int(cur_inf["custo_frag"]), int(cur_inf["custo_jade"]), jade_amt]
	pd.autowrap_mode = TextServer.AUTOWRAP_WORD
	pd.add_theme_font_size_override("font_size", 12)
	pd.add_theme_color_override("font_color", Color(0.88, 0.86, 0.98))
	pv.add_child(pd)

	var sbtn := Button.new()
	sbtn.text = "◈  INFUNDIR ESPÍRITO EM %s" % String(sel_item.get("nome", "ITEM")).to_upper()
	sbtn.custom_minimum_size = Vector2(0, 44)
	var sbs := StyleBoxFlat.new()
	sbs.bg_color = Color(0.24, 0.12, 0.46, 0.52)
	sbs.border_color = Color(0.46, 0.96, 0.98, 0.98)
	sbs.set_border_width_all(2)
	sbs.set_corner_radius_all(9)
	var sbsh := sbs.duplicate() as StyleBoxFlat
	sbsh.bg_color = Color(0.32, 0.18, 0.58, 0.98)
	sbtn.add_theme_stylebox_override("normal", sbs)
	sbtn.add_theme_stylebox_override("hover", sbsh)
	sbtn.add_theme_stylebox_override("pressed", sbs)
	sbtn.add_theme_color_override("font_color", Color(0.88, 0.99, 1.0))
	sbtn.pressed.connect(func() -> void: _do_spirit_infusion(_selected_spirit_idx, cur_inf, panel))
	vbox.add_child(sbtn)

	if _last_spirit_feedback != "":
		var fb := Label.new()
		fb.text = _last_spirit_feedback
		fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fb.add_theme_font_size_override("font_size", 14)
		fb.add_theme_color_override("font_color", Color(0.54, 0.98, 0.52))
		vbox.add_child(fb)

	return panel


func _do_spirit_infusion(idx: int, inf: Dictionary, panel: PanelContainer) -> void:
	if not has_node("/root/SaveManager"):
		return
	var save := get_node("/root/SaveManager")
	var sd: Dictionary = save.get("save_data")
	var inv: Array = sd.get("inv", [])
	if idx < 0 or idx >= inv.size():
		return
	var mat: Dictionary = sd.get("mat", {})
	var need_f := int(inf["custo_frag"])
	var need_j := int(inf["custo_jade"])
	if int(mat.get("frag", 0)) < need_f or int(sd.get("jade", 0)) < need_j:
		_last_spirit_feedback = "✕ Fragmentos ou Jade insuficientes!"
		_play_panel_vfx(panel, Color(1.0, 0.34, 0.56), false)
		call_deferred("_refresh_current")
		return
	mat["frag"] = int(mat.get("frag", 0)) - need_f
	sd["jade"] = int(sd.get("jade", 0)) - need_j
	var item: Dictionary = inv[idx]
	item["spirit_infusion"] = String(inf["nome"])
	if not item.has("stats"):
		item["stats"] = {}
	var st: Dictionary = item["stats"]
	var sk := String(inf["bonus_stat"])
	st[sk] = int(st.get(sk, 0)) + int(inf["bonus_val"])
	save.call("store")
	_last_spirit_feedback = "◈ Infusão '%s' despertada com sucesso!" % String(inf["nome"])
	_play_panel_vfx(panel, Color(0.46, 0.96, 0.98), true)
	call_deferred("_refresh_current")


# ============================================================================
# 5. JANELA MISSÕES (DailyMissions REAIS + MISSÕES PLACEHOLDER)
# ============================================================================
func _build_missions_window() -> PanelContainer:
	var shell := _make_window_shell("✦ MISSÕES & CONTRATOS", Vector2(746, 66), Vector2(398, 468), Color(0.07, 0.06, 0.14, 0.93), Color(0.94, 0.78, 0.38, 0.46), Color(1.0, 0.90, 0.54))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	# Abas de categoria
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	vbox.add_child(tabs)
	for td in [["todas", "Todas"], ["diarias", "Diárias"], ["historia", "História & Contratos"]]:
		var tb := Button.new()
		tb.text = String(td[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 26)
		tb.add_theme_font_size_override("font_size", 11)
		var active := (_mission_filter == String(td[0]))
		tb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56) if active else Color(0.76, 0.80, 0.90))
		var tk := String(td[0])
		tb.pressed.connect(func():
			_mission_filter = tk
			_refresh_current()
		)
		tabs.add_child(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	# Ordena missões prontas para resgate no TOPO para destaque imediato
	var claimable_count := 0
	var ready_cards: Array = []
	var other_cards: Array = []

	for mi in range(_placeholder_missions_state.size()):
		var pm: Dictionary = _placeholder_missions_state[mi]
		var is_ready := int(pm["progresso"]) >= int(pm["alvo"]) and not bool(pm["resgatada"])
		if is_ready:
			claimable_count += 1
		var pcat := String(pm["categoria"]).to_lower()
		var show_it := (_mission_filter == "todas") or (_mission_filter == "diarias" and "diária" in pcat) or (_mission_filter == "historia" and not ("diária" in pcat))
		if show_it:
			var idx := mi
			var card := _make_mission_card(
				String(pm["categoria"]).replace(" (Placeholder)", ""),
				String(pm["titulo"]),
				String(pm["desc"]),
				int(pm["progresso"]),
				int(pm["alvo"]),
				int(pm["recompensa_ouro"]),
				int(pm["recompensa_cristais"]),
				int(pm["recompensa_essencia"]),
				int(pm["progresso"]) >= int(pm["alvo"]),
				bool(pm["resgatada"]),
				func() -> void: _claim_placeholder_mission(idx)
			)
			if is_ready:
				ready_cards.append(card)
			else:
				other_cards.append(card)

	if _mission_filter == "todas" or _mission_filter == "diarias":
		if has_node("/root/DailyMissions"):
			var dm: Array = get_node("/root/DailyMissions").get("missions")
			for m in dm:
				var dcard := _make_mission_card(
					"Diária",
					String(m.get("texto", "Missão")),
					"Progresso contínuo em Combate.",
					int(m.get("progresso", 0)),
					int(m.get("alvo", 1)),
					100, 3, 0,
					bool(m.get("concluida", false)),
					false,
					Callable()
				)
				if bool(m.get("concluida", false)):
					ready_cards.append(dcard)
				else:
					other_cards.append(dcard)

	for c in ready_cards:
		list.add_child(c)
	for c in other_cards:
		list.add_child(c)

	var claim_all := Button.new()
	claim_all.text = ("✦ RESGATAR TODAS (%d)" % claimable_count) if claimable_count > 0 else "✦ TODAS AS RECOMPENSAS RESGATADAS"
	claim_all.disabled = (claimable_count == 0)
	claim_all.custom_minimum_size = Vector2(0, 32)
	claim_all.add_theme_font_size_override("font_size", 12)
	claim_all.pressed.connect(func():
		for mi in range(_placeholder_missions_state.size()):
			var pm: Dictionary = _placeholder_missions_state[mi]
			if int(pm["progresso"]) >= int(pm["alvo"]) and not bool(pm["resgatada"]):
				_claim_placeholder_mission(mi)
	)
	vbox.add_child(claim_all)

	return panel


func _make_mission_card(cat: String, title: String, desc: String, prog: int, target: int, gold: int, crys: int, ess: int, done: bool, claimed: bool, on_claim: Callable) -> PanelContainer:
	var card := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.08, 0.16, 0.58)
	csb.border_color = Color(0.46, 0.92, 0.58, 0.85) if (done and not claimed) else Color(0.72, 0.60, 0.34, 0.65)
	csb.set_border_width_all(2 if (done and not claimed) else 1)
	csb.set_corner_radius_all(10)
	csb.content_margin_left = 12; csb.content_margin_right = 12; csb.content_margin_top = 8; csb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", csb)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	card.add_child(cv)

	var top := HBoxContainer.new()
	cv.add_child(top)
	var tl := Label.new()
	tl.text = "%s" % title
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_font_size_override("font_size", 15)
	tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66))
	top.add_child(tl)

	var cl := Label.new()
	cl.text = "[%s]" % cat
	cl.add_theme_font_size_override("font_size", 11)
	cl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.46))
	top.add_child(cl)

	var dl := Label.new()
	dl.text = desc
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD
	dl.add_theme_font_size_override("font_size", 12)
	dl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.78))
	cv.add_child(dl)

	var pb := ProgressBar.new()
	pb.min_value = 0; pb.max_value = maxf(1.0, float(target)); pb.value = float(prog)
	pb.custom_minimum_size = Vector2(0, 16)
	cv.add_child(pb)

	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 10)
	cv.add_child(bot)
	var rew_chips := HBoxContainer.new()
	rew_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rew_chips.add_theme_constant_override("separation", 8)
	bot.add_child(rew_chips)
	for rc in [["gold_coins", gold, Color(1.0, 0.86, 0.38)], ["gem_dragon", crys, Color(1.0, 0.56, 0.44)], ["spirit_essence", ess, Color(0.46, 0.96, 0.90)]]:
		var amt: int = int(rc[1])
		if amt <= 0: continue
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 3)
		var ric := TextureRect.new()
		ric.texture = _Data.get_icon(String(rc[0]))
		ric.custom_minimum_size = Vector2(18, 18)
		ric.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ric.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ch.add_child(ric)
		var rlb := Label.new()
		rlb.text = "+%d" % amt
		rlb.add_theme_font_size_override("font_size", 12)
		rlb.add_theme_color_override("font_color", rc[2] as Color)
		ch.add_child(rlb)
		rew_chips.add_child(ch)

	if claimed:
		var ok := Label.new()
		ok.text = "✓ RESGATADA"
		ok.add_theme_color_override("font_color", Color(0.54, 0.94, 0.62))
		bot.add_child(ok)
	elif done and on_claim.is_valid():
		var cb := Button.new()
		cb.text = "RESGATAR"
		cb.pressed.connect(on_claim)
		bot.add_child(cb)

	return card


func _claim_placeholder_mission(idx: int) -> void:
	_Sfx.play(self, "reward")
	if idx < 0 or idx >= _placeholder_missions_state.size():
		return
	var m := _placeholder_missions_state[idx]
	if bool(m["resgatada"]):
		return
	m["resgatada"] = true
	if _host != null:
		_Popup.show_rewards(_host, "✦ MISSÃO CONCLUÍDA! ✦", String(m.get("titulo", "Contrato do Santuário")), [
			{"icon": "gold_coins",     "label": "+%d Ouro" % int(m.get("recompensa_ouro", 100)), "col": Color(1.0, 0.88, 0.42)},
			{"icon": "gem_dragon",     "label": "+%d Cristais" % int(m.get("recompensa_cristais", 3)), "col": Color(1.0, 0.56, 0.42)},
			{"icon": "spirit_essence", "label": "+%d Jade" % int(m.get("recompensa_jade", 1)), "col": Color(0.46, 0.98, 0.94)},
		])
	if has_node("/root/SaveManager"):
		var save := get_node("/root/SaveManager")
		var sd: Dictionary = save.get("save_data")
		sd["ouro"] = int(sd.get("ouro", 0)) + int(m["recompensa_ouro"])
		sd["cristais"] = int(sd.get("cristais", 0)) + int(m["recompensa_cristais"])
		var mat: Dictionary = sd.get("mat", {})
		mat["essencia"] = int(mat.get("essencia", 0)) + int(m["recompensa_essencia"])
		save.call("store")
	_refresh_current()


# ============================================================================
# 6. JANELA LOJA DO REFÚGIO
# ============================================================================
func _build_shop_window() -> PanelContainer:
	var shell := _make_window_shell("✦ MERCADOR DO REFÚGIO", Vector2(136, 66), Vector2(398, 468), Color(0.06, 0.08, 0.12, 0.93), Color(0.94, 0.78, 0.36, 0.46), Color(1.0, 0.90, 0.54))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	if _last_shop_feedback != "":
		var fb := Label.new()
		fb.text = _last_shop_feedback
		fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fb.add_theme_font_size_override("font_size", 12)
		fb.add_theme_color_override("font_color", Color(0.46, 0.98, 0.66))
		vbox.add_child(fb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var stock := [
		{"nome": "Poção de Vida", "preco": 30, "icon": "potion_hp", "rar": "incomum", "desc": "Consumível • Restaura +50 HP.", "item": {"nome": "Poção de Vida", "efeito": "cura", "valor": 50, "forge": 0, "qualidade": "incomum", "icon": "potion_hp"}},
		{"nome": "Pedra +1 (Forja)", "preco": 100, "icon": "ore_stone", "rar": "raro", "desc": "Material • Aprimoramento na Forja.", "mat": "pedra"},
		{"nome": "Fragmento Espiritual", "preco": 120, "icon": "spirit_frag", "rar": "epico", "desc": "Material • Infusão na Forja Espiritual.", "mat": "frag"},
		{"nome": "Escudo Élfico", "preco": 240, "icon": "shield_elven", "rar": "raro", "desc": "Secundária • DEF +14 • VIDA +55", "item": {"nome": "Escudo Élfico", "slot": "secundaria", "stats": {"def": 14, "vida": 55}, "forge": 0, "qualidade": "raro", "icon": "shield_elven"}},
		{"nome": "Lâmina Astral", "preco": 280, "icon": "sword_astral", "rar": "epico", "desc": "Arma • ATK +22 • VEL +2", "item": {"nome": "Lâmina Astral", "slot": "arma", "stats": {"atk": 22, "vel": 2}, "forge": 0, "qualidade": "epico", "icon": "sword_astral"}},
		{"nome": "Pulseira Áurea", "preco": 290, "icon": "bracelet_gold", "rar": "epico", "desc": "Pulseira • ATK +9 • VEL +3", "item": {"nome": "Pulseira Áurea", "slot": "pulseira", "stats": {"atk": 9, "vel": 3}, "forge": 0, "qualidade": "epico", "icon": "bracelet_gold"}},
		{"nome": "Manto do Crepúsculo", "preco": 340, "icon": "cloak_dusk", "rar": "lendario", "desc": "Armadura • DEF +18 • VIDA +75", "item": {"nome": "Manto do Crepúsculo", "slot": "armadura", "stats": {"def": 18, "vida": 75}, "forge": 0, "qualidade": "lendario", "icon": "cloak_dusk"}},
		{"nome": "Placas Élficas Reais", "preco": 360, "icon": "armor_plate", "rar": "lendario", "desc": "Armadura • DEF +20 • VIDA +80", "item": {"nome": "Placas Élficas Reais", "slot": "armadura", "stats": {"def": 20, "vida": 80}, "forge": 0, "qualidade": "lendario", "icon": "armor_plate"}},
	]
	for st in stock:
		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.05, 0.08, 0.16, 0.56)
		csb.border_color = Color(0.84, 0.70, 0.34, 0.60)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(8)
		csb.content_margin_left = 8; csb.content_margin_right = 8
		csb.content_margin_top = 6; csb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", csb)
		list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var rcol_s: Color = _Data.RARITY_COLORS.get(String(st.get("rar", "comum")), _Data.RARITY_COLORS["comum"]) as Color
		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(50, 50)
		var icsb := StyleBoxFlat.new()
		icsb.bg_color = Color(0.06, 0.06, 0.14, 0.52)
		icsb.border_color = rcol_s
		icsb.set_border_width_all(2)
		icsb.set_corner_radius_all(8)
		icsb.content_margin_left = 3; icsb.content_margin_right = 3; icsb.content_margin_top = 3; icsb.content_margin_bottom = 3
		ic_box.add_theme_stylebox_override("panel", icsb)
		var ic := TextureRect.new()
		ic.texture = _Data.get_icon(String(st["icon"]))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_box.add_child(ic)
		row.add_child(ic_box)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nl := Label.new()
		nl.text = String(st["nome"])
		nl.add_theme_font_size_override("font_size", 13)
		nl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66))
		info.add_child(nl)
		var dl := Label.new()
		dl.text = String(st["desc"])
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.84, 0.84, 0.88))
		info.add_child(dl)

		var buy := Button.new()
		buy.text = "%d Ouro" % int(st["preco"])
		buy.custom_minimum_size = Vector2(84, 32)
		buy.add_theme_font_size_override("font_size", 11)
		var entry: Dictionary = st
		buy.pressed.connect(func() -> void: _buy_shop_entry(entry))
		row.add_child(buy)

	return panel


func _buy_shop_entry(entry: Dictionary) -> void:
	_Sfx.play(self, "reward")
	if not has_node("/root/SaveManager"):
		return
	var save := get_node("/root/SaveManager")
	var sd: Dictionary = save.get("save_data")
	var price := int(entry["preco"])
	if int(sd.get("ouro", 0)) < price:
		return
	sd["ouro"] = int(sd.get("ouro", 0)) - price
	if entry.has("mat"):
		var mat: Dictionary = sd.get("mat", {})
		var mk := String(entry["mat"])
		mat[mk] = int(mat.get(mk, 0)) + 1
	elif entry.has("item"):
		var inv: Array = sd.get("inv", [])
		inv.append((entry["item"] as Dictionary).duplicate(true))
	save.call("store")
	_last_shop_feedback = "✓ Comprado: %s!" % String(entry["nome"])
	_toast("✦ Comprado: %s!" % String(entry["nome"]), Color(0.48, 0.98, 0.72))
	_refresh_current()


func _make_labeled_slot(caption: String, item: Dictionary, sz: Vector2) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.add_child(_make_item_slot_button(item, not item.is_empty(), sz))
	var lbl := Label.new()
	lbl.text = caption
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	box.add_child(lbl)
	return box


func _make_material_slot(caption: String, icon_name: String, count: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(68, 68)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.16, 0.90)
	sb.border_color = Color(0.68, 0.62, 0.44, 0.80)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	holder.add_theme_stylebox_override("panel", sb)
	var ic := TextureRect.new()
	ic.texture = _Data.get_icon(icon_name)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	holder.add_child(ic)
	box.add_child(holder)
	var lbl := Label.new()
	lbl.text = "%s (x%d)" % [caption, count]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	box.add_child(lbl)
	return box


func _play_panel_vfx(panel: PanelContainer, flash_col: Color, success: bool) -> void:
	if panel != null and is_instance_valid(panel):
		var sparks := _Ornaments.SparkBurstControl.new(flash_col)
		panel.add_child(sparks)
	if panel == null or not is_instance_valid(panel):
		return
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(flash_col.r, flash_col.g, flash_col.b, 0.45)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(flash)
	var tw := flash.create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(flash.queue_free)
	if not success:
		var base_x := panel.position.x
		var sh := panel.create_tween()
		sh.tween_property(panel, "position:x", base_x - 8.0, 0.04)
		sh.tween_property(panel, "position:x", base_x + 8.0, 0.04)
		sh.tween_property(panel, "position:x", base_x, 0.04)


func _ensure_demo_equipped() -> void:
	if not has_node("/root/EquipSys"):
		return
	var eq_sys := get_node("/root/EquipSys")
	var eq: Dictionary = eq_sys.get("equipped")
	var has_any := false
	for k in eq:
		if eq[k] is Dictionary and not (eq[k] as Dictionary).is_empty():
			has_any = true
			break
	if not has_any:
		eq_sys.call("equip", "arma", {"nome": "Espada do Guardião", "slot": "arma", "stats": {"atk": 14}, "forge": 1, "qualidade": "raro", "icon": "sword_iron"})
		eq_sys.call("equip", "armadura", {"nome": "Armadura de Placas Élficas", "slot": "armadura", "stats": {"def": 12, "vida": 40}, "forge": 1, "qualidade": "epico", "icon": "armor_plate"})
		eq_sys.call("equip", "anel", {"nome": "Anel Rubi da Fenda", "slot": "anel", "stats": {"atk": 8, "vida": 20}, "forge": 0, "qualidade": "lendario", "icon": "ring_ruby"})


func _auto_equip_best() -> void:
	var inv := _get_inventory()
	if inv.is_empty() or not has_node("/root/EquipSys"):
		return
	var eq_sys := get_node("/root/EquipSys")
	var slots := ["capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira", "botas"]
	for sl in slots:
		var best_idx := -1
		var best_score := -1
		var cur: Dictionary = (eq_sys.get("equipped") as Dictionary).get(sl, {})
		var cur_score := _item_power(cur)
		for i in range(inv.size()):
			var it: Dictionary = inv[i]
			if String(it.get("slot", "")) == sl:
				var sc := _item_power(it)
				if sc > cur_score and sc > best_score:
					best_score = sc
					best_idx = i
		if best_idx >= 0:
			var chosen: Dictionary = inv[best_idx]
			inv.remove_at(best_idx)
			if not cur.is_empty():
				inv.append(cur)
			eq_sys.call("equip", sl, chosen)
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").call("store")
	_refresh_current()


func _item_power(item: Dictionary) -> int:
	if item.is_empty():
		return 0
	var p := int(item.get("forge", 0)) * 5
	var st: Dictionary = item.get("stats", {})
	for k in st:
		p += int(round(float(st[k])))
	return p
