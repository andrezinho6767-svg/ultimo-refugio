extends Control
const _NumFmt := preload("res://scripts/core/NumberFormat.gd")
const _Diag := preload("res://scripts/core/DiagnosticService.gd")
# SettingsUI — áudio (Master/SFX/Música), qualidade gráfica, tela cheia e guia de controles.

var _master_slider: HSlider
var _sfx_slider: HSlider
var _music_slider: HSlider
var _quality_opt: OptionButton
var _fullscreen_chk: CheckButton
var _shake_slider: HSlider
var _reduce_motion_chk: CheckButton
var _status_lbl: Label
var _reset_btn: Button
var _reset_armed: bool = false
var _diag_overlay: Control = null
var _diag_text: TextEdit = null
var _diag_badge: Label = null


func _ready() -> void:
	_build_ui()
	_sync_from_manager()


func _build_ui() -> void:
	# Limpa nós legados pequenos de Settings.tscn e monta layout responsivo centralizado.
	for c in get_children():
		remove_child(c)
		c.queue_free()

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(580, 590)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.11, 0.15, 0.96)
	sb.border_color = Color(0.70, 0.58, 0.32, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "CONFIGURAÇÕES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	vb.add_child(title)

	_master_slider = _add_slider_row(vb, "Volume Geral", func(v: float): _on_vol("master", v))
	_sfx_slider = _add_slider_row(vb, "Efeitos (SFX)", func(v: float): _on_vol("sfx", v))
	_music_slider = _add_slider_row(vb, "Música", func(v: float): _on_vol("music", v))

	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 12)
	vb.add_child(qrow)
	var qlbl := Label.new()
	qlbl.text = "Qualidade Gráfica"
	qlbl.custom_minimum_size = Vector2(180, 0)
	qrow.add_child(qlbl)
	_quality_opt = OptionButton.new()
	_quality_opt.name = "QualityOpt"
	_quality_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for q in ["Baixa", "Média", "Alta", "Ultra"]:
		_quality_opt.add_item(q)
	_quality_opt.item_selected.connect(_on_quality)
	qrow.add_child(_quality_opt)

	_fullscreen_chk = CheckButton.new()
	_fullscreen_chk.name = "Fullscreen"
	_fullscreen_chk.text = "Tela Cheia"
	_fullscreen_chk.toggled.connect(_on_full)
	vb.add_child(_fullscreen_chk)

	_shake_slider = _add_slider_row(vb, "Tremor de Câmera", func(v: float): _on_shake(v))
	_shake_slider.name = "ShakeSlider"

	_reduce_motion_chk = CheckButton.new()
	_reduce_motion_chk.name = "ReduceMotion"
	_reduce_motion_chk.text = "Movimento Reduzido (sem hit-stop / tremor)"
	_reduce_motion_chk.toggled.connect(_on_reduce_motion)
	vb.add_child(_reduce_motion_chk)

	var sep := HSeparator.new()
	vb.add_child(sep)

	var ctrl_title := Label.new()
	ctrl_title.text = "Controles"
	ctrl_title.add_theme_font_size_override("font_size", 16)
	ctrl_title.add_theme_color_override("font_color", Color(0.88, 0.82, 0.60))
	vb.add_child(ctrl_title)

	var ctrl_txt := Label.new()
	ctrl_txt.text = "WASD / Setas: Mover  |  [1]/Clique: Atacar  |  [2][3][4]: Habilidades\nEspaço/Shift: Esquiva  |  [Q] Poção Vida  |  [E] Poção Mana  |  ESC: Pausa\nControle: Analógico/Direcional: Mover  |  X: Atacar  |  A/B/Y: Habilidades\nRB: Esquiva  |  LB: Poção Vida  |  LT: Poção Mana"
	ctrl_txt.add_theme_font_size_override("font_size", 13)
	ctrl_txt.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	ctrl_txt.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(ctrl_txt)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	vb.add_child(_status_lbl)

	var save_row := HBoxContainer.new()
	save_row.alignment = BoxContainer.ALIGNMENT_CENTER
	save_row.add_theme_constant_override("separation", 16)
	vb.add_child(save_row)

	var save_info := Label.new()
	save_info.name = "SaveInfo"
	save_info.text = "Save v4 · Backup Atômico Ativo"
	save_info.add_theme_font_size_override("font_size", 13)
	save_info.add_theme_color_override("font_color", Color(0.70, 0.76, 0.84))
	save_row.add_child(save_info)

	_reset_btn = Button.new()
	_reset_btn.name = "ResetSaveBtn"
	_reset_btn.text = "Resetar Progresso"
	_reset_btn.custom_minimum_size = Vector2(180, 32)
	_reset_btn.pressed.connect(_on_reset_save)
	save_row.add_child(_reset_btn)

	var foot_row := HBoxContainer.new()
	foot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	foot_row.add_theme_constant_override("separation", 14)
	vb.add_child(foot_row)

	var diag_btn := Button.new()
	diag_btn.name = "DiagnosticoBtn"
	diag_btn.text = "Diagnóstico"
	diag_btn.custom_minimum_size = Vector2(150, 40)
	diag_btn.pressed.connect(_open_diagnostico)
	foot_row.add_child(diag_btn)

	var back := Button.new()
	back.name = "Back"
	back.text = "Voltar"
	back.custom_minimum_size = Vector2(150, 40)
	back.pressed.connect(_on_back)
	foot_row.add_child(back)

	_build_diag_modal()


func _add_slider_row(parent: VBoxContainer, label_text: String, cb: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	row.add_child(sl)
	return sl


func _sync_from_manager() -> void:
	var st := get_node_or_null("/root/Settings")
	if st == null:
		return
	_master_slider.set_value_no_signal(float(st.master))
	_sfx_slider.set_value_no_signal(float(st.sfx))
	_music_slider.set_value_no_signal(float(st.music))
	_quality_opt.select(clampi(int(st.graphics_quality), 0, 3))
	_fullscreen_chk.set_pressed_no_signal(bool(st.fullscreen))
	if _shake_slider:
		_shake_slider.set_value_no_signal(float(st.screen_shake))
	if _reduce_motion_chk:
		_reduce_motion_chk.set_pressed_no_signal(bool(st.reduce_motion))


func _on_vol(which: String, val: float) -> void:
	var st := get_node_or_null("/root/Settings")
	if st == null:
		return
	match which:
		"master": st.master = val
		"sfx": st.sfx = val
		"music": st.music = val
	st.apply()
	_status_lbl.text = "Configurações salvas."


func _on_quality(idx: int) -> void:
	var st := get_node_or_null("/root/Settings")
	if st:
		st.graphics_quality = idx
		st.apply()
		_status_lbl.text = "Qualidade gráfica atualizada."


func _on_shake(val: float) -> void:
	var st := get_node_or_null("/root/Settings")
	if st:
		st.screen_shake = val
		st.apply()
		_status_lbl.text = "Tremor de câmera: %s" % _NumFmt.fmt_pct(val)


func _on_reduce_motion(on: bool) -> void:
	var st := get_node_or_null("/root/Settings")
	if st:
		st.reduce_motion = on
		st.apply()
		_status_lbl.text = "Movimento reduzido: %s" % ("ativado" if on else "desativado")


func _on_full(on: bool) -> void:
	var st := get_node_or_null("/root/Settings")
	if st:
		st.fullscreen = on
		st.apply()
		_status_lbl.text = "Modo de tela atualizado."


func _on_back() -> void:
	var target := "res://scenes/MainMenu.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("daily_back_target"):
		target = flow.daily_back_target()
	get_tree().change_scene_to_file(target)


func _on_reset_save() -> void:
	if not _reset_armed:
		_reset_armed = true
		if _reset_btn != null:
			_reset_btn.text = "Confirmar Reset?"
		get_tree().create_timer(4.0).timeout.connect(func():
			if _reset_armed and is_instance_valid(_reset_btn):
				_reset_armed = false
				_reset_btn.text = "Resetar Progresso")
		_status_lbl.text = "Clique novamente para apagar o progresso (backup mantido)"
		return
	_reset_armed = false
	if _reset_btn != null:
		_reset_btn.text = "Resetar Progresso"
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("reset_progress"):
		sm.reset_progress()
		_status_lbl.text = "Progresso resetado com sucesso!"


func _build_diag_modal() -> void:
	_diag_overlay = ColorRect.new()
	_diag_overlay.name = "DiagnosticoOverlay"
	_diag_overlay.color = Color(0.02, 0.03, 0.06, 0.84)
	_diag_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_diag_overlay.visible = false
	add_child(_diag_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_diag_overlay.add_child(center)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(680, 460)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.14, 0.98)
	sb.border_color = Color(0.45, 0.72, 0.95, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	center.add_child(p)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)

	var ttl := Label.new()
	ttl.text = "DIAGNÓSTICO DO SISTEMA"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 20)
	ttl.add_theme_color_override("font_color", Color(0.70, 0.88, 1.0))
	vb.add_child(ttl)

	_diag_badge = Label.new()
	_diag_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diag_badge.add_theme_font_size_override("font_size", 14)
	vb.add_child(_diag_badge)

	_diag_text = TextEdit.new()
	_diag_text.name = "DiagnosticoText"
	_diag_text.editable = false
	_diag_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_diag_text.add_theme_font_size_override("font_size", 12)
	vb.add_child(_diag_text)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	var refresh_b := Button.new()
	refresh_b.text = "Atualizar & Salvar"
	refresh_b.custom_minimum_size = Vector2(180, 36)
	refresh_b.pressed.connect(_refresh_diagnostico)
	row.add_child(refresh_b)

	var close_b := Button.new()
	close_b.name = "CloseDiagBtn"
	close_b.text = "Fechar"
	close_b.custom_minimum_size = Vector2(140, 36)
	close_b.pressed.connect(func(): _diag_overlay.visible = false)
	row.add_child(close_b)


func _open_diagnostico() -> void:
	_refresh_diagnostico()
	if _diag_overlay:
		_diag_overlay.visible = true


func _refresh_diagnostico() -> void:
	var res := _Diag.run_and_save(get_tree(), "Consulta manual em Configurações")
	if _diag_text:
		_diag_text.text = str(res.get("text", ""))
	if _diag_badge:
		var ok := bool(res.get("ok", false))
		_diag_badge.text = "Status: %s" % str(res.get("status", ""))
		_diag_badge.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58) if ok else Color(1.0, 0.45, 0.42))
	if _status_lbl:
		_status_lbl.text = "Diagnóstico salvo em user://diagnostico.txt"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		if _diag_overlay != null and _diag_overlay.visible:
			_diag_overlay.visible = false
		else:
			_on_back()
