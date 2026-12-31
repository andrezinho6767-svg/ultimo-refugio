extends Control
## Missões do lobby: abas Diárias/História, cards com progresso e resgate.

signal closed

const Chrome := preload("res://ui/lobby/ar_panel_chrome.gd")
const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

var _mode: String = "diarias"
var _list: VBoxContainer
var _status: Label
var _tab_daily: Button
var _tab_story: Button


func _ready() -> void:
	name = "LobbyMissionsPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	refresh()
	var dm := get_node_or_null("/root/DailyMissions")
	if dm != null and dm.has_signal("missions_changed") and not dm.missions_changed.is_connected(refresh):
		dm.missions_changed.connect(refresh)


func _unhandled_input(event: InputEvent) -> void:
	Chrome.handle_escape(self, event)


func refresh() -> void:
	if _list == null:
		return
	Chrome.clear_children(_list)
	if _mode == "diarias":
		_fill_daily()
	else:
		_fill_story()
	_refresh_tabs()


func _build() -> void:
	var shell := PanelContainer.new()
	shell.name = "MissionsShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel", Chrome.panel_box())
	add_child(shell)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	head.add_child(Chrome.make_icon("⚑", Color(0.98, 0.84, 0.42), Color(0.52, 0.94, 0.96)))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(Chrome.label("Missões", 22, Chrome.GOLD))
	titles.add_child(Chrome.label("Diárias do sistema e catálogo de história.", 13, Chrome.MUTED))
	var back := Chrome.make_button("Voltar")
	back.name = "PanelBack"
	back.pressed.connect(_on_back)
	head.add_child(back)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	_tab_daily = Chrome.make_button("Diárias")
	_tab_daily.name = "TabDiarias"
	_tab_daily.pressed.connect(func() -> void:
		_mode = "diarias"
		refresh()
	)
	tabs.add_child(_tab_daily)
	_tab_story = Chrome.make_button("História")
	_tab_story.name = "TabHistoria"
	_tab_story.pressed.connect(func() -> void:
		_mode = "historia"
		refresh()
	)
	tabs.add_child(_tab_story)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "MissionCards"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	_status = Chrome.label("", 13, Chrome.OK)
	_status.name = "MissionStatus"
	root.add_child(_status)


func _refresh_tabs() -> void:
	if _tab_daily != null:
		_tab_daily.modulate = Color(1.08, 1.06, 1.02, 1.0) if _mode == "diarias" else Color(1, 1, 1, 0.80)
	if _tab_story != null:
		_tab_story.modulate = Color(1.08, 1.06, 1.02, 1.0) if _mode == "historia" else Color(1, 1, 1, 0.80)


func _fill_daily() -> void:
	var dm := get_node_or_null("/root/DailyMissions")
	_list.add_child(Chrome.label("Missões diárias (DailyMissions)", 16, Chrome.GOLD))
	if dm != null and dm.get("missions") is Array:
		var missions: Array = dm.get("missions")
		for i in missions.size():
			if missions[i] is Dictionary:
				_list.add_child(_mission_card(missions[i], i, false))
	else:
		_list.add_child(Chrome.label("DailyMissions indisponível.", 13, Chrome.WARN))

	_list.add_child(Chrome.label("Desafios semanais", 16, Chrome.GOLD))
	if dm != null and dm.get("weekly_challenges") is Array:
		var weekly: Array = dm.get("weekly_challenges")
		for i in weekly.size():
			if weekly[i] is Dictionary:
				_list.add_child(_mission_card(weekly[i], i, true))

	_list.add_child(Chrome.label("Catálogo data/quests.json — diárias", 16, Chrome.GOLD))
	var quests: Variant = Catalog.load_json("res://data/quests.json")
	if quests is Dictionary:
		for q in quests.get("diarias", []):
			if q is Dictionary:
				_list.add_child(_catalog_card(q, "TODO: QuestManager não lê data/quests.json. Sem API claim_quest(id)."))
	_list.add_child(Chrome.label("Variantes data/quest_variants.json", 16, Chrome.GOLD))
	var variants: Variant = Catalog.load_json("res://data/quest_variants.json")
	if variants is Dictionary:
		for k in (variants as Dictionary).keys():
			var v: Dictionary = variants[k]
			_list.add_child(_catalog_card({
				"id": k,
				"texto": str(v.get("texto", k)),
				"meta": v.get("meta", 0),
			}, "TODO: variantes de missão ainda sem progresso no sistema."))


func _fill_story() -> void:
	_list.add_child(Chrome.label("Missões permanentes / história", 16, Chrome.GOLD))
	var quests: Variant = Catalog.load_json("res://data/quests.json")
	var sd := Chrome.save_data(self)
	var stats: Dictionary = sd.get("estatisticas", {})
	if quests is Dictionary:
		for q in quests.get("permanentes", []):
			if q is Dictionary:
				_list.add_child(_story_card(q, stats))
	var qm := get_node_or_null("/root/Quests")
	_list.add_child(Chrome.label("QuestManager (ativas / completas)", 16, Chrome.GOLD))
	if qm != null:
		var active: Variant = qm.get("active")
		var completed: Variant = qm.get("completed")
		_list.add_child(Chrome.label("Ativas: %s" % str(active), 13, Chrome.TEXT))
		_list.add_child(Chrome.label("Completas: %s" % str(completed), 13, Chrome.TEXT))
	else:
		_list.add_child(Chrome.label("QuestManager indisponível.", 13, Chrome.WARN))
	var tracker: Variant = Catalog.load_json("res://data/quest_tracker.json")
	if tracker is Dictionary:
		_list.add_child(Chrome.label("Tracker JSON: ativas %s · completas %s · pendentes %s" % [
			str(tracker.get("ativas", [])), str(tracker.get("completas", [])), str(tracker.get("recompensas_pendentes", []))
		], 12, Chrome.MUTED))
	_list.add_child(Chrome.label("TODO: resgate de história exige QuestManager.claim alinhado a data/quests.json. O QuestManager atual só completa ao progresso >= 5 e concede 100 ouro fixo.", 12, Chrome.WARN))


func _mission_card(m: Dictionary, index: int, weekly: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Chrome.card_box())
	Chrome.bind_card_hover(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	row.add_child(Chrome.make_icon("⚑" if not weekly else "▣", Color(0.98, 0.84, 0.42)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(Chrome.label(str(m.get("texto", "?")), 14, Chrome.TEXT))
	var prog := int(m.get("progresso", 0))
	var alvo := maxi(1, int(m.get("alvo", 1)))
	info.add_child(Chrome.label("%d / %d" % [prog, alvo], 12, Chrome.MUTED))
	var reward := ""
	if weekly:
		reward = "+%s ouro  +%s cristais" % [str(m.get("ouro", 0)), str(m.get("cristais", 0))]
	else:
		reward = "+%s ouro" % str(m.get("recompensa", 0))
	info.add_child(Chrome.label("Recompensa: %s" % reward, 12, Chrome.GOLD))
	box.add_child(Chrome.make_progress(float(prog), float(alvo)))
	var foot := HBoxContainer.new()
	box.add_child(foot)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	var claim := Chrome.make_button("Resgatar")
	claim.name = ("WeeklyClaim_%d" if weekly else "DailyClaim_%d") % index
	claim.custom_minimum_size = Vector2(140, 32)
	var done := bool(m.get("concluida", false))
	var taken := bool(m.get("coletada", false))
	claim.disabled = not done or taken
	if taken:
		claim.text = "Coletada"
	elif not done:
		claim.text = "Em progresso"
	var idx := index
	var is_weekly := weekly
	claim.pressed.connect(func() -> void:
		_claim(idx, is_weekly)
	)
	foot.add_child(claim)
	return card


func _catalog_card(q: Dictionary, todo: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Chrome.card_box())
	Chrome.bind_card_hover(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(Chrome.label(str(q.get("texto", q.get("id", "?"))), 14, Chrome.TEXT))
	box.add_child(Chrome.label("Meta: %s" % str(q.get("meta", "-")), 12, Chrome.MUTED))
	if q.get("recompensa") is Dictionary:
		box.add_child(Chrome.label("Recompensa: %s" % str(q.get("recompensa")), 12, Chrome.GOLD))
	box.add_child(Chrome.make_progress(0.0, 1.0))
	var btn := Chrome.make_button("Resgatar")
	btn.disabled = true
	box.add_child(btn)
	box.add_child(Chrome.label(todo, 11, Chrome.WARN))
	return card


func _story_card(q: Dictionary, stats: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Chrome.card_box())
	Chrome.bind_card_hover(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	box.add_child(Chrome.label(str(q.get("texto", "?")), 14, Chrome.TEXT))
	var niveis: Array = q.get("niveis", [])
	var bosses := int(stats.get("bosses_total", 0))
	box.add_child(Chrome.label("Chefes derrotados: %d    Marcos: %s" % [bosses, str(niveis)], 12, Chrome.MUTED))
	var next_goal := 1
	if not niveis.is_empty():
		next_goal = int(niveis[niveis.size() - 1])
		for n in niveis:
			if bosses < int(n):
				next_goal = int(n)
				break
	box.add_child(Chrome.make_progress(float(mini(bosses, next_goal)), float(maxi(1, next_goal))))
	if q.get("recompensa") is Dictionary:
		box.add_child(Chrome.label("Recompensa: %s" % str(q.get("recompensa")), 12, Chrome.GOLD))
	var btn := Chrome.make_button("Resgatar")
	btn.disabled = true
	box.add_child(btn)
	box.add_child(Chrome.label("TODO: falta API de resgate das permanentes de data/quests.json.", 11, Chrome.WARN))
	return card


func _claim(index: int, weekly: bool) -> void:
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


func _on_back() -> void:
	closed.emit()
	Chrome.request_close(self)
