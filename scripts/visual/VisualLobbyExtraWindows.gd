class_name VisualLobbyExtraWindows
extends RefCounted

# ============================================================================
# Último Refúgio 3D — 5 Novas Janelas AR-Glasses do Lobby (v21)
# 1) Fases (Seleção de Fases com estrelas, bloqueios, Modo Infinito e CTA)
# 2) Talentos (Árvore real de TalentSystem.gd por classe + Reset com confirmação)
# 3) Conquistas (Catálogo real de Achievements.gd com barras e recompensas)
# 4) Estatísticas (Códice de Atributos + Carreira do Herói)
# 5) Configurações (3 abas: Gráficos, Áudio, Controles)
# ============================================================================

const _Data := preload("res://scripts/visual/VisualPlaceholderData.gd")
const _Sfx := preload("res://scripts/visual/VisualUISound.gd")
const _Popup := preload("res://scripts/visual/VisualRewardPopup.gd")

const STAGE_DEFS := [
	{"id": 1, "nome": "Fase 1 — Floresta Outonal",  "ondas": 5,  "desc": "Estrada Dourada da Cidadela. Sentinelas e esqueletos invasores.", "rew": "Ouro +150 • Pedra +1 • Pérola"},
	{"id": 2, "nome": "Fase 2 — Caverna Cristalina", "ondas": 10, "desc": "Galerias subterrâneas com elites encouraçados e cristais.", "rew": "Ouro +320 • Frag. Espiritual • Raro"},
	{"id": 3, "nome": "Fase 3 — Ruínas Élficas",     "ondas": 15, "desc": "Templo antigo tomado pela Fenda. Ondas intensas de magia.", "rew": "Ouro +520 • Essência Astral • Épico"},
	{"id": 4, "nome": "Fase 4 — Cidadela Sombria",   "ondas": 20, "desc": "Fortaleza da Fenda Crepuscular. Desafio máximo de Chefes.", "rew": "Ouro +900 • Gema Dragão • Lendário"},
]


static func _make_glass_card(border_col: Color, bg_alpha: float = 0.44) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.16, bg_alpha)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 10; sb.content_margin_right = 10
	sb.content_margin_top = 7; sb.content_margin_bottom = 7
	return sb


static func _make_holo_btn(txt: String, primary: bool, accent: Color = Color(0.46, 0.94, 0.98)) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80) if primary else Color(0.92, 0.96, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.40, 0.26, 0.10, 0.88) if primary else Color(0.08, 0.14, 0.26, 0.72)
	sb.border_color = Color(1.0, 0.86, 0.44, 0.98) if primary else Color(accent.r, accent.g, accent.b, 0.82)
	sb.set_border_width_all(2 if primary else 1)
	sb.set_corner_radius_all(8)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.52, 0.34, 0.14, 0.95) if primary else Color(0.14, 0.24, 0.38, 0.86)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sb)
	return b


# ============================================================================
# 7. FASES (SELEÇÃO DE FASES COM ESTRELAS, BLOQUEIOS & MODO INFINITO)
# ============================================================================
static func build_stages_window(wc: Node) -> PanelContainer:
	var shell: Array = wc.call("_make_window_shell", "✦ SELEÇÃO DE FASES", Vector2(130, 68), Vector2(436, 486), Color(0.05, 0.08, 0.16, 0.54), Color(0.46, 0.94, 0.98, 0.94), Color(0.98, 0.90, 0.56))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var flow := wc.get_node_or_null("/root/GameFlow")
	var cur_stage := 1
	if flow != null and flow.has_method("current_stage"):
		cur_stage = int(flow.call("current_stage"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for sd in STAGE_DEFS:
		var sid: int = int(sd["id"])
		var unlocked := (sid == 1)
		var stars := 0
		var best_wave := 0
		if flow != null:
			if flow.has_method("is_stage_unlocked"):
				unlocked = bool(flow.call("is_stage_unlocked", sid))
			if flow.has_method("get_stage_progress"):
				var pr: Dictionary = flow.call("get_stage_progress", sid)
				stars = int(pr.get("estrelas", 0))
				best_wave = int(pr.get("melhor_onda", 0))

		var is_cur := (sid == cur_stage)
		var card := PanelContainer.new()
		var bcol := Color(1.0, 0.86, 0.42, 0.96) if is_cur else (Color(0.46, 0.90, 0.96, 0.68) if unlocked else Color(0.42, 0.44, 0.52, 0.46))
		card.add_theme_stylebox_override("panel", _make_glass_card(bcol, 0.62 if is_cur else 0.48))
		list.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		var top := HBoxContainer.new()
		cv.add_child(top)
		var tl := Label.new()
		tl.text = ("%s" if unlocked else "🔒 %s") % String(sd["nome"])
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.add_theme_font_size_override("font_size", 14)
		tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44) if unlocked else Color(0.62, 0.64, 0.72))
		top.add_child(tl)

		var star_s := ""
		for k in range(3):
			star_s += "★" if k < stars else "☆"
		var sl := Label.new()
		sl.text = star_s if unlocked else "Bloqueada"
		sl.add_theme_font_size_override("font_size", 14 if unlocked else 11)
		sl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32) if unlocked else Color(0.65, 0.52, 0.56))
		top.add_child(sl)

		var dl := Label.new()
		dl.text = String(sd["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96) if unlocked else Color(0.56, 0.58, 0.64))
		cv.add_child(dl)

		var bot := HBoxContainer.new()
		bot.add_theme_constant_override("separation", 8)
		cv.add_child(bot)
		var rl := Label.new()
		rl.text = "%d ondas • Melhor: %d • %s" % [int(sd["ondas"]), best_wave, String(sd["rew"])]
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.add_theme_font_size_override("font_size", 10)
		rl.add_theme_color_override("font_color", Color(0.66, 0.94, 0.96) if unlocked else Color(0.50, 0.52, 0.44))
		bot.add_child(rl)

		var sbtn := _make_holo_btn("SELECIONADA" if is_cur else ("SELECIONAR" if unlocked else "BLOQUEADA"), is_cur)
		sbtn.disabled = not unlocked
		sbtn.custom_minimum_size = Vector2(96, 26)
		var pick_id := sid
		var pick_name := String(sd["nome"])
		sbtn.pressed.connect(func() -> void:
			_Sfx.play(wc, "click")
			if flow != null and flow.has_method("select_stage"):
				flow.call("select_stage", pick_id)
			if wc.has_method("_toast"):
				wc.call("_toast", "✦ Fase selecionada: %s" % pick_name, Color(0.56, 0.98, 0.94))
			wc.call("_refresh_current")
		)
		bot.add_child(sbtn)

	# Rodapé: Modo Infinito + Iniciar Fase Selecionada
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	vbox.add_child(act_row)

	var end_btn := _make_holo_btn("∞ MODO INFINITO", false, Color(0.76, 0.52, 1.0))
	end_btn.custom_minimum_size = Vector2(142, 38)
	end_btn.pressed.connect(func() -> void:
		_Sfx.play(wc, "click")
		if flow != null:
			flow.set("endless_mode", true)
		var hub: Node = wc.get("_hub")
		if hub != null and hub.has_method("_transition"):
			hub.call("_transition", "res://scenes/combat/Combat.tscn", "Modo Infinito")
	)
	act_row.add_child(end_btn)

	var go_btn := _make_holo_btn("⚔  INICIAR FASE %d" % cur_stage, true)
	go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_btn.custom_minimum_size = Vector2(0, 38)
	go_btn.pressed.connect(func() -> void:
		_Sfx.play(wc, "click")
		if flow != null:
			flow.set("endless_mode", false)
		var hub: Node = wc.get("_hub")
		if hub != null and hub.has_method("_transition"):
			hub.call("_transition", "res://scenes/combat/Combat.tscn", "Fase %d" % cur_stage)
	)
	act_row.add_child(go_btn)

	return panel


# ============================================================================
# 8. TALENTOS (ÁRVORE REAL DE TalentSystem.gd POR CLASSE)
# ============================================================================
static func build_talents_window(wc: Node) -> PanelContainer:
	var shell: Array = wc.call("_make_window_shell", "✦ ÁRVORE DE TALENTOS", Vector2(130, 68), Vector2(424, 480), Color(0.05, 0.08, 0.16, 0.54), Color(0.54, 0.86, 1.0, 0.94), Color(1.0, 0.90, 0.56))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var cls_key := "warrior"
	if wc.has_node("/root/SaveManager"):
		cls_key = String(wc.get_node("/root/SaveManager").get("save_data").get("classe", "warrior")).to_lower()
	var pt_map := {"warrior": "Guerreiro", "archer": "Arqueiro", "ninja": "Ninja", "taoist": "Taoísta", "trojan": "Troiano"}
	var cls_pt := String(pt_map.get(cls_key, cls_key.capitalize()))

	var tal := wc.get_node_or_null("/root/Talents")
	var avail := 0
	var spent := 0
	var tree_list: Array = []
	if tal != null:
		if tal.has_method("available_points"):
			avail = int(tal.call("available_points", cls_key))
		if tal.has_method("spent_points"):
			spent = int(tal.call("spent_points", cls_key))
		var trees_d = tal.get("TREES")
		if trees_d is Dictionary and trees_d.has(cls_key):
			tree_list = trees_d[cls_key] as Array

	var hdr_info := PanelContainer.new()
	hdr_info.add_theme_stylebox_override("panel", _make_glass_card(Color(0.98, 0.84, 0.42, 0.72), 0.44))
	vbox.add_child(hdr_info)
	var hi_lbl := Label.new()
	hi_lbl.text = "Classe: %s   •   Pontos Disponíveis: %d   •   Investidos: %d" % [cls_pt, avail, spent]
	hi_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hi_lbl.add_theme_font_size_override("font_size", 12)
	hi_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	hdr_info.add_child(hi_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	if tree_list.is_empty():
		var emp := Label.new()
		emp.text = "Sistema de Talentos não detectado nesta base."
		list.add_child(emp)
	else:
		for entry in tree_list:
			var tid := String(entry["id"])
			var rk := int(tal.call("get_rank", tid, cls_key)) if tal != null and tal.has_method("get_rank") else 0
			var max_rk := 3
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _make_glass_card(Color(0.48, 0.94, 0.98, 0.85) if rk > 0 else Color(0.56, 0.64, 0.78, 0.55), 0.54))
			list.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			card.add_child(row)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 3)
			row.add_child(info)

			var nl := Label.new()
			nl.text = "◈ %s   (%d / %d)" % [String(entry["nome"]), rk, max_rk]
			nl.add_theme_font_size_override("font_size", 14)
			nl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.46) if rk > 0 else Color(0.92, 0.96, 1.0))
			info.add_child(nl)

			var dl := Label.new()
			dl.text = String(entry["desc"])
			dl.add_theme_font_size_override("font_size", 11)
			dl.add_theme_color_override("font_color", Color(0.80, 0.92, 0.98))
			info.add_child(dl)

			var pbar := ProgressBar.new()
			pbar.min_value = 0; pbar.max_value = max_rk; pbar.value = rk
			pbar.show_percentage = false
			pbar.custom_minimum_size = Vector2(0, 7)
			info.add_child(pbar)

			var inv_btn := _make_holo_btn("MÁX" if rk >= max_rk else "+ INVESTIR", avail > 0 and rk < max_rk)
			inv_btn.disabled = (avail <= 0 or rk >= max_rk)
			inv_btn.custom_minimum_size = Vector2(88, 34)
			var t_id := tid
			var t_nm := String(entry["nome"])
			inv_btn.pressed.connect(func() -> void:
				if tal != null and tal.has_method("invest") and bool(tal.call("invest", t_id, cls_key)):
					_Sfx.play(wc, "reward")
					if wc.has_method("_toast"):
						wc.call("_toast", "✦ Talento aprimorado: %s!" % t_nm, Color(0.54, 0.98, 0.86))
					wc.call("_refresh_current")
			)
			row.add_child(inv_btn)

	var reset_btn := _make_holo_btn("↺  RESETAR TALENTOS DE %s" % cls_pt.to_upper(), false, Color(1.0, 0.56, 0.44))
	reset_btn.disabled = (spent == 0)
	reset_btn.custom_minimum_size = Vector2(0, 34)
	reset_btn.pressed.connect(func() -> void:
		if wc.has_method("show_confirm"):
			wc.call("show_confirm", "Resetar Talentos?", "Todos os %d pontos investidos em %s serão devolvidos." % [spent, cls_pt], func() -> void:
				if tal != null and tal.has_method("reset_class"):
					tal.call("reset_class", cls_key)
				_Sfx.play(wc, "close")
				if wc.has_method("_toast"):
					wc.call("_toast", "↺ Pontos de talento devolvidos!", Color(1.0, 0.86, 0.46))
				wc.call("_refresh_current")
			)
	)
	vbox.add_child(reset_btn)

	return panel


# ============================================================================
# 9. CONQUISTAS (CATÁLOGO REAL DE Achievements.gd)
# ============================================================================
static func build_achievements_window(wc: Node) -> PanelContainer:
	var shell: Array = wc.call("_make_window_shell", "✦ CONQUISTAS DO REFÚGIO", Vector2(726, 68), Vector2(420, 480), Color(0.05, 0.08, 0.16, 0.54), Color(0.98, 0.84, 0.40, 0.94), Color(1.0, 0.92, 0.56))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var ach := wc.get_node_or_null("/root/Achievements")
	var items: Array = []
	if ach != null:
		if ach.has_method("check_all"):
			ach.call("check_all")
		if ach.has_method("get_all"):
			items = ach.call("get_all") as Array

	var done_cnt := 0
	for it in items:
		if bool(it.get("desbloqueada", false)):
			done_cnt += 1

	var sum_lbl := Label.new()
	sum_lbl.text = "Desbloqueadas: %d / %d" % [done_cnt, items.size()]
	sum_lbl.add_theme_font_size_override("font_size", 12)
	sum_lbl.add_theme_color_override("font_color", Color(0.74, 0.96, 1.0))
	vbox.add_child(sum_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	if items.is_empty():
		var emp := Label.new()
		emp.text = "Nenhuma conquista registrada ainda."
		list.add_child(emp)
	else:
		# Ordena desbloqueadas primeiro
		var sorted_items: Array = []
		for it in items:
			if bool(it.get("desbloqueada", false)):
				sorted_items.append(it)
		for it in items:
			if not bool(it.get("desbloqueada", false)):
				sorted_items.append(it)

		for a in sorted_items:
			var unl := bool(a.get("desbloqueada", false))
			var col_done := bool(a.get("coletada", false))
			var prog := int(a.get("progresso", 0))
			var tgt := maxi(int(a.get("alvo", 1)), 1)
			var card := PanelContainer.new()
			var bcol := Color(0.46, 0.96, 0.64, 0.90) if (unl and not col_done) else (Color(0.98, 0.84, 0.42, 0.78) if unl else Color(0.48, 0.60, 0.76, 0.50))
			card.add_theme_stylebox_override("panel", _make_glass_card(bcol, 0.56))
			list.add_child(card)

			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 4)
			card.add_child(cv)

			var top := HBoxContainer.new()
			cv.add_child(top)
			var nl := Label.new()
			nl.text = ("★ " if unl else "◇ ") + String(a.get("nome", "Conquista"))
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.add_theme_font_size_override("font_size", 13)
			nl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44) if unl else Color(0.86, 0.90, 0.96))
			top.add_child(nl)

			var st := Label.new()
			st.text = "✓ Concluída" if unl else ("%d/%d" % [mini(prog, tgt), tgt])
			st.add_theme_font_size_override("font_size", 11)
			st.add_theme_color_override("font_color", Color(0.46, 0.98, 0.66) if unl else Color(0.70, 0.82, 0.94))
			top.add_child(st)

			var dl := Label.new()
			dl.text = "%s  •  Recompensa: +%d Ouro" % [String(a.get("desc", "")), int(a.get("ouro", 0))]
			dl.add_theme_font_size_override("font_size", 11)
			dl.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92))
			cv.add_child(dl)

			var pb := ProgressBar.new()
			pb.min_value = 0; pb.max_value = tgt; pb.value = mini(prog, tgt)
			pb.show_percentage = false
			pb.custom_minimum_size = Vector2(0, 7)
			cv.add_child(pb)

	return panel


# ============================================================================
# 10. ESTATÍSTICAS & CÓDICE DE CARREIRA
# ============================================================================
static func build_stats_window(wc: Node) -> PanelContainer:
	var shell: Array = wc.call("_make_window_shell", "✦ CÓDICE & ESTATÍSTICAS", Vector2(726, 68), Vector2(420, 480), Color(0.05, 0.08, 0.16, 0.54), Color(0.50, 0.88, 1.0, 0.94), Color(1.0, 0.90, 0.56))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var sd: Dictionary = {}
	if wc.has_node("/root/SaveManager"):
		sd = wc.get_node("/root/SaveManager").get("save_data")
	var eq_stats := {"atk": 0, "def": 0, "vida": 0, "vel": 0}
	if wc.has_node("/root/EquipSys"):
		eq_stats = wc.get_node("/root/EquipSys").call("get_total_stats")

	var cls_key := String(sd.get("classe", "warrior")).to_lower()
	var pt_map := {"warrior": "Guerreiro", "archer": "Arqueiro", "ninja": "Ninja", "taoist": "Taoísta", "trojan": "Troiano"}
	var cls_pt := String(pt_map.get(cls_key, cls_key.capitalize()))
	var lvl := int(sd.get("nivel", 1))
	var xp := int(sd.get("xp", 0))
	var pwr := int(eq_stats.get("atk", 0)) + int(eq_stats.get("def", 0)) + int(eq_stats.get("vida", 0)) / 5 + int(eq_stats.get("vel", 0)) * 10

	var hero_card := PanelContainer.new()
	hero_card.add_theme_stylebox_override("panel", _make_glass_card(Color(0.98, 0.84, 0.42, 0.82), 0.46))
	vbox.add_child(hero_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 3)
	hero_card.add_child(hv)
	var hl := Label.new()
	hl.text = "✦ %s  •  Nível %d  •  XP %d" % [cls_pt, lvl, xp]
	hl.add_theme_font_size_override("font_size", 15)
	hl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	hv.add_child(hl)
	var pl := Label.new()
	pl.text = "Poder de Combate Estimado: %s" % String(wc.call("_fmt_num", pwr))
	pl.add_theme_font_size_override("font_size", 13)
	pl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.96))
	hv.add_child(pl)

	var make_section := func(sec_title: String, rows: Array) -> void:
		var st := Label.new()
		st.text = sec_title
		st.add_theme_font_size_override("font_size", 13)
		st.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
		vbox.add_child(st)
		var sc := PanelContainer.new()
		sc.add_theme_stylebox_override("panel", _make_glass_card(Color(0.46, 0.86, 0.96, 0.44), 0.50))
		vbox.add_child(sc)
		var gv := GridContainer.new()
		gv.columns = 2
		gv.add_theme_constant_override("h_separation", 14)
		gv.add_theme_constant_override("v_separation", 6)
		sc.add_child(gv)
		for r in rows:
			var kl := Label.new()
			kl.text = String(r[0])
			kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			kl.add_theme_font_size_override("font_size", 12)
			kl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.95))
			gv.add_child(kl)
			var vl := Label.new()
			vl.text = String(r[1])
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			vl.add_theme_font_size_override("font_size", 12)
			vl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
			gv.add_child(vl)

	make_section.call("ATRIBUTOS DE EQUIPAMENTO", [
		["Ataque (ATK)", "+" + String(wc.call("_fmt_num", int(eq_stats.get("atk", 0))))],
		["Defesa (DEF)", "+" + String(wc.call("_fmt_num", int(eq_stats.get("def", 0))))],
		["Vida Máxima (HP)", "+" + String(wc.call("_fmt_num", int(eq_stats.get("vida", 0))))],
		["Velocidade (VEL)", "+" + String(wc.call("_fmt_num", int(eq_stats.get("vel", 0))))],
	])

	var est: Dictionary = sd.get("estatisticas", {})
	make_section.call("MARCOS DE CARREIRA", [
		["Inimigos Derrotados", String(wc.call("_fmt_num", int(est.get("kills_total", 0))))],
		["Chefes Abatidos", String(wc.call("_fmt_num", int(est.get("bosses_total", 0))))],
		["Maior Combo", "x%d" % int(est.get("max_combo", 0))],
		["Forjas Realizadas", String(wc.call("_fmt_num", int(est.get("forges_total", 0))))],
		["Compras na Loja", String(wc.call("_fmt_num", int(est.get("compras_total", 0))))],
		["Itens na Bolsa", str((sd.get("inv", []) as Array).size())],
	])

	return panel


# ============================================================================
# 11. CONFIGURAÇÕES AR (NO LOBBY — GRÁFICOS, ÁUDIO & CONTROLES)
# ============================================================================
static func build_settings_window(wc: Node) -> PanelContainer:
	var shell: Array = wc.call("_make_window_shell", "✦ CONFIGURAÇÕES", Vector2(726, 68), Vector2(420, 440), Color(0.05, 0.08, 0.16, 0.54), Color(0.76, 0.88, 0.98, 0.92), Color(1.0, 0.90, 0.56))
	var panel: PanelContainer = shell[0]
	var vbox: VBoxContainer = shell[1]

	var ql := Label.new()
	ql.text = "Qualidade Gráfica (tempo real):"
	ql.add_theme_font_size_override("font_size", 13)
	ql.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	vbox.add_child(ql)

	var cur_q := 2
	if wc.has_node("/root/VisualAutoBoot"):
		cur_q = int(wc.get_node("/root/VisualAutoBoot").call("get_quality"))
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 8)
	vbox.add_child(qrow)
	for qi in [[0, "LOW"], [1, "MED"], [2, "HIGH"]]:
		var qv := int(qi[0])
		var qb := _make_holo_btn(String(qi[1]), qv == cur_q)
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 36)
		qb.pressed.connect(func() -> void:
			if wc.has_node("/root/VisualAutoBoot"):
				wc.get_node("/root/VisualAutoBoot").call("set_quality", qv)
			_Sfx.play(wc, "click")
			if wc.has_method("_toast"):
				wc.call("_toast", "✦ Qualidade visual ajustada para %s" % String(qi[1]), Color(0.56, 0.98, 0.94))
			wc.call("_refresh_current")
		)
		qrow.add_child(qb)

	var vl := Label.new()
	vl.text = "Volume de Interface (SFX): 80%"
	vl.add_theme_font_size_override("font_size", 13)
	vl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	vbox.add_child(vl)
	var sl := HSlider.new()
	sl.min_value = 0.0; sl.max_value = 100.0; sl.value = 80.0
	sl.value_changed.connect(func(v: float) -> void:
		vl.text = "Volume de Interface (SFX): %d%%" % int(v)
		_Sfx.set_volume_linear(v / 100.0)
	)
	vbox.add_child(sl)

	var ct := Label.new()
	ct.text = "ATALHOS & CONTROLES"
	ct.add_theme_font_size_override("font_size", 13)
	ct.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	vbox.add_child(ct)

	var ccard := PanelContainer.new()
	ccard.add_theme_stylebox_override("panel", _make_glass_card(Color(0.46, 0.88, 0.96, 0.44), 0.50))
	vbox.add_child(ccard)
	var cl := Label.new()
	cl.text = "• WASD / Setas — Mover Herói
• Clique / [1] — Ataque Básico
• [2] [3] [4] — Habilidades da Classe
• Espaço / Shift — Esquiva
• [Q] / [E] — Poção de Vida / Mana
• ESC — Fechar Janela AR / Pausar Combate"
	cl.add_theme_font_size_override("font_size", 12)
	cl.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	ccard.add_child(cl)

	return panel


# ============================================================================
# 6) RECOMPENSA DIÁRIA — 7 DIAS DO SANTUÁRIO (AR HOLOGRÁFICO)
# ============================================================================
static var _daily_claimed_days: Array[int] = [1, 2]
static var _daily_today_claimed: bool = false

static func build_daily_login_window(wc: Node) -> PanelContainer:
	var sh: Array = wc.call("_make_window_shell", "✦ RECOMPENSA DIÁRIA (7 DIAS)", Vector2(126, 72), Vector2(408, 490), Color(0.04, 0.09, 0.17, 0.24), Color(1.0, 0.84, 0.36, 0.96), Color(1.0, 0.92, 0.56))
	var panel: PanelContainer = sh[0]
	var vb: VBoxContainer = sh[1]

	var sub := Label.new()
	sub.text = "Conecte-se diariamente ao Santuário para despertar relíquias da Fenda."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
	vb.add_child(sub)

	var days := [
		{"day": 1, "icon": "gold_coins",     "name": "+150 Ouro",       "key": "ouro", "amt": 150, "col": Color(1.0, 0.88, 0.42)},
		{"day": 2, "icon": "potion_hp",      "name": "3x Poção Vida",   "key": "ouro", "amt": 90,  "col": Color(1.0, 0.56, 0.56)},
		{"day": 3, "icon": "forge_stone",    "name": "2x Pedra +1",     "key": "pedra1", "amt": 2, "col": Color(0.64, 0.88, 1.0)},
		{"day": 4, "icon": "gem_dragon",     "name": "+10 Cristais",    "key": "cristais", "amt": 10, "col": Color(1.0, 0.56, 0.42)},
		{"day": 5, "icon": "spirit_frag",    "name": "3x Frag. Espir.", "key": "frag", "amt": 3,   "col": Color(0.82, 0.56, 1.0)},
		{"day": 6, "icon": "spirit_essence", "name": "+20 Jade Astral", "key": "jade", "amt": 20,  "col": Color(0.46, 0.98, 0.94)},
		{"day": 7, "icon": "ring_gold",      "name": "Baú Épico +500",  "key": "ouro", "amt": 500, "col": Color(1.0, 0.84, 0.34)},
	]

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)

	var current_day := 3
	for d in days:
		var dn: int = int(d["day"])
		var is_claimed := (dn in _daily_claimed_days) or (dn == current_day and _daily_today_claimed)
		var is_today := (dn == current_day and not _daily_today_claimed)
		var ccol: Color = d["col"] as Color

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bcol := Color(1.0, 0.86, 0.38, 0.98) if is_today else (Color(0.36, 0.86, 0.58, 0.82) if is_claimed else Color(0.44, 0.78, 0.90, 0.42))
		card.add_theme_stylebox_override("panel", _make_glass_card(bcol, 0.50 if is_today else 0.38))
		grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 3)
		card.add_child(cv)

		var hdr := Label.new()
		hdr.text = ("★ DIA %d" % dn) if is_today else (("✓ DIA %d" % dn) if is_claimed else ("DIA %d" % dn))
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 11)
		hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52) if is_today else (Color(0.56, 0.98, 0.72) if is_claimed else Color(0.76, 0.84, 0.92)))
		cv.add_child(hdr)

		var cc := CenterContainer.new()
		var ic := TextureRect.new()
		ic.texture = _Data.get_icon(String(d["icon"]))
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color(0.65, 0.72, 0.78, 0.75) if is_claimed else Color.WHITE
		cc.add_child(ic)
		cv.add_child(cc)

		var nl := Label.new()
		nl.text = String(d["name"])
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.add_theme_font_size_override("font_size", 11)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD
		nl.add_theme_color_override("font_color", ccol if not is_claimed else Color(0.66, 0.86, 0.74))
		cv.add_child(nl)

	var claim_btn := _make_holo_btn("✓ RECOMPENSA DE HOJE RESGATADA" if _daily_today_claimed else "✦ RESGATAR DIA 3 (2x PEDRA +1)", not _daily_today_claimed, Color(1.0, 0.86, 0.38))
	claim_btn.disabled = _daily_today_claimed
	claim_btn.custom_minimum_size = Vector2(0, 36)
	claim_btn.pressed.connect(func() -> void:
		_daily_today_claimed = true
		if not (3 in _daily_claimed_days):
			_daily_claimed_days.append(3)
		var sm := wc.get_node_or_null("/root/SaveManager")
		if sm != null:
			var sd: Dictionary = sm.get("save_data")
			var mt: Dictionary = sd.get("mat", {})
			mt["pedra1"] = int(mt.get("pedra1", 0)) + 2
			sd["mat"] = mt
			sd["ouro"] = int(sd.get("ouro", 0)) + 150
			if sm.has_method("save_game"):
				sm.call("save_game")
		wc.call("_toast", "✦ Recompensa Diária (Dia 3) resgatada!")
		wc.call("_refresh_current")
		var host_c: Control = wc.get("_host") as Control
		if host_c != null:
			_Popup.show_rewards(host_c, "✦ RECOMPENSA DIÁRIA! ✦", "Dia 3 do Santuário concluído!", [
				{"icon": "forge_stone", "label": "+2 Pedra +1", "col": Color(0.64, 0.88, 1.0)},
				{"icon": "gold_coins",  "label": "+150 Ouro",   "col": Color(1.0, 0.88, 0.42)},
			])
	)
	vb.add_child(claim_btn)
	return panel
