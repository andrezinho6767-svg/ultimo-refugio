extends Control
## Painel AR completo de Missões: Diárias, História e Semanais.
## Diárias/História seguem o mapa v99 §7. Semanais usam DailyMissions.
## Resgate real: DailyMissions.claim / claim_weekly. História em preview/TODO.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Catalog := preload("res://ui/missions/missions_catalog.gd")
const Icons := preload("res://ui/missions/mission_icons.gd")
const V99 := preload("res://ui/missions/missions_v99.gd")
const HoldScript := preload("res://ui/quantity/hold_button.gd")
const QtyScene := preload("res://scenes/ui/QuantityPanel.tscn")

var _overlay_host: Node = null
var _mode: String = "diarias"
var _list: VBoxContainer
var _status: Label
var _tab_btns: Dictionary = {}
var _claim_all_btn: Button
var _qty: QuantityPanel
var _pending_claim_all: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = preload("res://scripts/ui/PainelTema.gd").shared_theme()
	_build()
	refresh()
	var dm := get_node_or_null("/root/DailyMissions")
	if dm != null and dm.has_signal("missions_changed") and not dm.missions_changed.is_connected(refresh):
		dm.missions_changed.connect(refresh)


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func current_mode() -> String:
	return _mode


func set_mode(mode: String) -> void:
	if mode in ["diarias", "historia", "semanais"]:
		_mode = mode
		refresh()


func card_count() -> int:
	if _list == null:
		return 0
	return _list.get_child_count()


func claimable_on_tab() -> int:
	match _mode:
		"diarias":
			return Catalog.claimable_daily(self)
		"semanais":
			return Catalog.claimable_weekly(self)
		_:
			return Catalog.claimable_story(self)


func try_claim_all() -> int:
	return _claim_all(claimable_on_tab())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _qty != null and _qty.visible:
			_qty.cancel()
		else:
			_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = ThemeKit.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "Shell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 18
	shell.offset_top = 64
	shell.offset_right = -18
	shell.offset_bottom = -12
	shell.add_theme_stylebox_override("panel", preload("res://scripts/ui/PainelTema.gd").panel_box())
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.name = "Title"
	title.text = "Missões"
	ThemeKit.style_label(title, true)
	head.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var back := Button.new()
	back.name = "CloseBtn"
	back.text = "Fechar"
	ThemeKit.style_button(back)
	back.pressed.connect(_go_back)
	head.add_child(back)

	var tabs := HBoxContainer.new()
	tabs.name = "MissionTabs"
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	_add_tab(tabs, "diarias", "Diárias", "TabDiarias")
	_add_tab(tabs, "historia", "História", "TabHistoria")
	_add_tab(tabs, "semanais", "Semanais", "TabSemanais")

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "MissionCards"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	root.add_child(foot)
	_claim_all_btn = Button.new()
	_claim_all_btn.name = "ClaimAllBtn"
	_claim_all_btn.text = "Resgatar Todas"
	_claim_all_btn.custom_minimum_size = Vector2(180, 40)
	ThemeKit.style_button(_claim_all_btn)
	foot.add_child(_claim_all_btn)
	_wire_hold(_claim_all_btn)
	_status = Label.new()
	_status.name = "StatusLabel"
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	foot.add_child(_status)

	_qty = QtyScene.instantiate() as QuantityPanel
	_qty.name = "QuantityPanel"
	_qty.confirmed.connect(_on_qty_confirmed)
	add_child(_qty)


func _add_tab(tabs: HBoxContainer, mode: String, label: String, node_name: String) -> void:
	var btn := Button.new()
	btn.name = node_name
	btn.text = label
	btn.custom_minimum_size = Vector2(140, 36)
	ThemeKit.style_button(btn, false)
	btn.pressed.connect(set_mode.bind(mode))
	tabs.add_child(btn)
	_tab_btns[mode] = btn


func refresh() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	match _mode:
		"historia":
			_fill_story()
		"semanais":
			_fill_weekly()
		_:
			_fill_daily()
	for mode in _tab_btns.keys():
		ThemeKit.style_button(_tab_btns[mode] as Button, str(mode) == _mode)
	var n := claimable_on_tab()
	_claim_all_btn.disabled = n <= 0
	_claim_all_btn.text = "Resgatar Todas"
	if _status != null and _status.text == "":
		_status.text = "ESC ou Voltar fecha o painel."


func _fill_daily() -> void:
	_list.add_child(_section("Missões diárias do mapa v99 §7.1"))
	for row in V99.DAILY_MIS:
		_list.add_child(_map_card(row, "TODO: DailyMissions não usa os IDs do mapa v99. Sem API claim_mis(id)."))
	_list.add_child(_section("Progresso real (DailyMissions)"))
	var missions := Catalog.daily_missions(self)
	if missions.is_empty():
		_list.add_child(_note("DailyMissions indisponível."))
	for i in missions.size():
		if missions[i] is Dictionary:
			_list.add_child(_live_card(missions[i], i, false))
	_list.add_child(_section("Catálogo data/quests.json — diárias"))
	for q in Catalog.catalog_daily():
		if q is Dictionary:
			_list.add_child(_quest_json_card(q, "TODO: QuestManager não lê data/quests.json."))
	_status.text = "Aba Diárias: resgate real só em DailyMissions.claim. Mapa v99 §7.1."


func _fill_story() -> void:
	_list.add_child(_section("Crônicas — mapa v99 §7.3"))
	var stats := Catalog.save_stats(self)
	var level := _account_level()
	for row in V99.CHRONICLES:
		_list.add_child(_chronicle_card(row, stats, level))
	_list.add_child(_section("Extras permanentes — mapa v99 §7.1"))
	for row in V99.DAILY_EXTRAS:
		_list.add_child(_map_card(row, "TODO: extras permanentes sem API de resgate."))
	_list.add_child(_section("Missões por nível (ESC) — mapa v99 §7.2"))
	for row in V99.ESC_ROWS:
		_list.add_child(_esc_card(row, level))
	_list.add_child(_section("Marcos (PB) — mapa v99 §7.4"))
	for row in V99.MARCOS:
		_list.add_child(_marco_card(row))
	_list.add_child(_section("Catálogo data/quests.json — permanentes"))
	for q in Catalog.catalog_story():
		if q is Dictionary:
			_list.add_child(_quest_json_card(q, "TODO: falta API de resgate das permanentes."))
	var qm := Catalog.quest_manager_state(self)
	_list.add_child(_note("QuestManager ativas: %s · completas: %s" % [str(qm.get("active", [])), str(qm.get("completed", []))]))
	_status.text = "Aba História: leitura do mapa v99 §7.2–7.4. Resgate TODO, save intacto."


func _fill_weekly() -> void:
	_list.add_child(_section("Desafios semanais (DailyMissions.weekly_challenges)"))
	_list.add_child(_note("O mapa v99 §7 não traz tabela semanal. Esta aba usa os dados semanais existentes."))
	var weekly := Catalog.weekly_challenges(self)
	if weekly.is_empty():
		_list.add_child(_note("DailyMissions.weekly_challenges indisponível."))
	for i in weekly.size():
		if weekly[i] is Dictionary:
			_list.add_child(_live_card(weekly[i], i, true))
	_status.text = "Aba Semanais: resgate via DailyMissions.claim_weekly."


func _live_card(m: Dictionary, index: int, weekly: bool) -> PanelContainer:
	var card := _card()
	var box := card.get_child(0) as VBoxContainer
	box.add_child(_label(str(m.get("texto", "?")), false))
	var prog := int(m.get("progresso", 0))
	var alvo := maxi(1, int(m.get("alvo", 1)))
	box.add_child(_label("%d / %d" % [prog, alvo], false))
	box.add_child(_progress(float(prog), float(alvo)))
	var rewards: Array = Catalog.reward_entries_weekly(m) if weekly else Catalog.reward_entries_daily(m)
	var reward_scroll := ScrollContainer.new()
	reward_scroll.custom_minimum_size = Vector2(0, 56)
	reward_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reward_scroll.add_child(_reward_row(rewards))
	box.add_child(reward_scroll)
	var claim := Button.new()
	claim.name = ("WeeklyClaim_%d" if weekly else "DailyClaim_%d") % index
	claim.custom_minimum_size = Vector2(160, 36)
	var done := bool(m.get("concluida", false))
	var taken := bool(m.get("coletada", false))
	if taken:
		claim.text = "Coletada"
		claim.disabled = true
	elif not done:
		claim.text = "Em progresso"
		claim.disabled = true
	else:
		claim.text = "Resgatar"
		claim.disabled = false
	ThemeKit.style_button(claim)
	claim.pressed.connect(_claim_one.bind(index, weekly))
	box.add_child(claim)
	return card


func _map_card(row: Dictionary, todo: String) -> PanelContainer:
	var card := _card()
	var box := card.get_child(0) as VBoxContainer
	box.add_child(_label(str(row.get("texto", row.get("id", "?"))), false))
	box.add_child(_label("Meta: %s    Progresso: —" % str(row.get("meta", "—")), false))
	box.add_child(_progress(0.0, float(maxi(1, int(row.get("meta", 1))))))
	var premio: Dictionary = row.get("premio", {})
	box.add_child(_reward_row(V99.reward_entries(premio)))
	var btn := Button.new()
	btn.text = "Resgatar"
	btn.disabled = true
	ThemeKit.style_button(btn)
	box.add_child(btn)
	box.add_child(_note(todo))
	return card


func _quest_json_card(q: Dictionary, todo: String) -> PanelContainer:
	var card := _card()
	var box := card.get_child(0) as VBoxContainer
	box.add_child(_label(str(q.get("texto", q.get("id", "?"))), false))
	var meta: Variant = q.get("meta", q.get("niveis", "—"))
	box.add_child(_label("Meta: %s    Progresso: —" % str(meta), false))
	box.add_child(_progress(0.0, 1.0))
	box.add_child(_reward_row(Catalog.reward_entries_catalog(q)))
	var btn := Button.new()
	btn.text = "Resgatar"
	btn.disabled = true
	ThemeKit.style_button(btn)
	box.add_child(btn)
	box.add_child(_note(todo))
	return card


func _chronicle_card(row: Dictionary, stats: Dictionary, level: int) -> PanelContainer:
	var card := _card()
	var box := card.get_child(0) as VBoxContainer
	box.add_child(_label("%d. %s" % [int(row.get("n", 0)), str(row.get("titulo", "?"))], false))
	var req := int(row.get("nivel", 1))
	var meta := int(row.get("meta", 1))
	var tipo := str(row.get("tipo", ""))
	var prog := _story_progress(tipo, stats)
	box.add_child(_label("Nível req. %d (conta %d) · %s · %d / %d" % [req, level, tipo, prog, meta], false))
	box.add_child(_progress(float(mini(prog, meta)), float(maxi(1, meta))))
	box.add_child(_reward_row(V99.reward_entries(row.get("premio", {}))))
	var btn := Button.new()
	btn.text = "Resgatar"
	btn.disabled = true
	ThemeKit.style_button(btn)
	box.add_child(btn)
	box.add_child(_note("TODO: sem API de resgate das Crônicas. Save intacto."))
	return card


func _esc_card(row: Dictionary, level: int) -> PanelContainer:
	var card := _card()
	var box := card.get_child(0) as VBoxContainer
	var base := int(row.get("base", 1))
	var meta := V99.esc_meta(base, level)
	box.add_child(_label("%s · meta no nível %d: %d" % [str(row.get("nome", "?")), level, meta], false))
	box.add_child(_progress(0.0, float(maxi(1, meta))))
	box.add_child(_reward_row(V99.reward_entries(V99.esc_reward(level))))
	var btn := Button.new()
	btn.text = "Resgatar"
	btn.disabled = true
	ThemeKit.style_button(btn)
	box.add_child(btn)
	box.add_child(_note("TODO: ESC sem progresso/API no runtime. Fórmula do mapa v99 §7.2."))
	return card


func _marco_card(row: Dictionary) -> PanelContainer:
	var card := _card()
	var box := card.get_child(0) as VBoxContainer
	box.add_child(_label(str(row.get("nome", "?")), false))
	box.add_child(_label("Metas: %s" % str(row.get("metas", [])), false))
	box.add_child(_label("Prêmio por marco: 10×(i+1) PB", false))
	box.add_child(_reward_row([{"id": "pb", "qtd": "10×(i+1)", "label": "PB"}]))
	var btn := Button.new()
	btn.text = "Resgatar"
	btn.disabled = true
	ThemeKit.style_button(btn)
	box.add_child(btn)
	box.add_child(_note("TODO: Marcos sem API de resgate."))
	return card


func _reward_row(entries: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for e in entries:
		if not (e is Dictionary):
			continue
		var icon := TextureRect.new()
		icon.custom_minimum_size = Icons.slot_size()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = Icons.texture_for_reward(str(e.get("id", "")))
		row.add_child(icon)
		var lbl := _label("+%s %s" % [str(e.get("qtd", "—")), str(e.get("label", "—"))], false)
		lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		lbl.custom_minimum_size = Vector2(140, 24)
		row.add_child(lbl)
	return row


func _claim_one(index: int, weekly: bool) -> void:
	var dm := get_node_or_null("/root/DailyMissions")
	if dm == null:
		_status.text = "DailyMissions indisponível."
		return
	if weekly and dm.has_method("claim_weekly"):
		_status.text = str(dm.call("claim_weekly", index))
	elif not weekly and dm.has_method("claim"):
		_status.text = str(dm.call("claim", index))
	else:
		_status.text = "API de resgate indisponível."
	refresh()


func _claim_all(amount: int) -> int:
	var done := 0
	var last := ""
	for _i in amount:
		var step := _claim_next_on_tab()
		if not bool(step.get("ok", false)):
			last = str(step.get("msg", ""))
			break
		done += 1
		last = str(step.get("msg", ""))
	_status.text = last if done <= 1 else "%s (%d resgates)" % [last, done]
	refresh()
	return done


func _claim_next_on_tab() -> Dictionary:
	var dm := get_node_or_null("/root/DailyMissions")
	if dm == null:
		return {"ok": false, "msg": "DailyMissions indisponível."}
	if _mode == "diarias":
		var missions := Catalog.daily_missions(self)
		for i in missions.size():
			var m: Dictionary = missions[i]
			if bool(m.get("concluida", false)) and not bool(m.get("coletada", false)):
				var msg := str(dm.call("claim", i)) if dm.has_method("claim") else "API claim ausente"
				return {"ok": msg.begins_with("Recompensa"), "msg": msg}
	elif _mode == "semanais":
		var weekly := Catalog.weekly_challenges(self)
		for i in weekly.size():
			var w: Dictionary = weekly[i]
			if bool(w.get("concluida", false)) and not bool(w.get("coletada", false)):
				var msg := str(dm.call("claim_weekly", i)) if dm.has_method("claim_weekly") else "API claim_weekly ausente"
				return {"ok": msg.begins_with("Desafio"), "msg": msg}
	return {"ok": false, "msg": "Nada a resgatar nesta aba."}


func _wire_hold(btn: Button) -> void:
	var hold: Node = HoldScript.new()
	btn.add_child(hold)
	hold.call("attach", btn)
	hold.connect("unit_requested", _on_claim_all_click)
	hold.connect("quantity_requested", _on_claim_all_hold)


func _on_claim_all_click() -> void:
	_claim_all(claimable_on_tab())


func _on_claim_all_hold() -> void:
	_pending_claim_all = true
	_qty.open_for("Resgatar Todas", func() -> int: return claimable_on_tab(), func(n: int) -> int: return n, 0, "resgates")


func _on_qty_confirmed(amount: int) -> void:
	if _pending_claim_all:
		_pending_claim_all = false
		_claim_all(amount)


func _story_progress(tipo: String, stats: Dictionary) -> int:
	match tipo:
		"kills":
			return int(stats.get("kills_total", stats.get("inimigos_total", 0)))
		"boss":
			return int(stats.get("bosses_total", 0))
		_:
			return 0


func _account_level() -> int:
	var prog := get_node_or_null("/root/Progression")
	if prog != null and "level" in prog:
		return maxi(1, int(prog.level))
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		return maxi(1, int(save.save_data.get("nivel", 1)))
	return 1


func _card() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeKit.slot_box(ThemeKit.GOLD, false))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	return card


func _section(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	ThemeKit.style_label(lbl, true)
	return lbl


func _label(text: String, title: bool) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(lbl, title)
	return lbl


func _note(text: String) -> Label:
	return _label(text, false)


func _progress(value: float, maximum: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.name = "MissionProgress"
	bar.min_value = 0
	bar.max_value = maxf(1.0, maximum)
	bar.value = clampf(value, 0.0, bar.max_value)
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false
	return bar


func _go_back() -> void:
	closed.emit()
	if _overlay_host != null and is_instance_valid(_overlay_host) and _overlay_host.has_method("close_tab"):
		_overlay_host.call("close_tab")
		queue_free()
		return
	if _overlay_host != null and is_instance_valid(_overlay_host):
		queue_free()
		return
	var target := "res://scenes/lobby/Lobby.tscn"
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", target, false)
	else:
		get_tree().change_scene_to_file(target)
