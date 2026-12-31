extends Control
## Ranking do lobby: PB, faixas e tabela do modo infinito.

signal closed

const Chrome := preload("res://ui/lobby/ar_panel_chrome.gd")
const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

var _summary: RichTextLabel
var _tiers: VBoxContainer
var _table: VBoxContainer
var _player_pos: Label


func _ready() -> void:
	name = "LobbyRankingPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	Chrome.handle_escape(self, event)


func refresh() -> void:
	var sd := Chrome.save_data(self)
	var pb := int(sd.get("pb", 0))
	var tiers: Variant = Catalog.load_json("res://data/ranking_tiers.json")
	var rank_cfg: Variant = Catalog.load_json("res://data/ranking.json")
	var tier_name := _tier_for(pb, tiers)
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]  ·  %s  ·  Nv. %d" % [str(sd.get("nome", "Herói")), Catalog.class_name_pt(sd), int(sd.get("nivel", 1))])
	lines.append("Poder de Batalha: [b]%s[/b]    Faixa: [b]%s[/b]" % [Catalog.fmt_int(pb), tier_name.capitalize()])
	if rank_cfg is Dictionary:
		var pbdef: Dictionary = rank_cfg.get("poder_batalha", {})
		lines.append("Fórmula: %s" % str(pbdef.get("formula", "-")))
		var remote: Variant = pbdef.get("ranking", [])
		if remote is Array and (remote as Array).is_empty():
			lines.append("Ranking global de PB em data/ranking.json está vazio.")
			lines.append("[color=#f0c86a]TODO: falta API de ranking online de Poder de Batalha.[/color]")
	lines.append("Melhor onda: %s" % str(sd.get("melhor_onda", 0)))
	_summary.text = "\n".join(lines)
	_fill_tiers(pb, tiers)
	_fill_table(sd)


func _build() -> void:
	var shell := PanelContainer.new()
	shell.name = "RankingShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel", Chrome.panel_box())
	add_child(shell)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	head.add_child(Chrome.make_icon("▲", Color(1.00, 0.78, 0.36), Color(0.52, 0.94, 0.98)))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(Chrome.label("Ranking", 22, Chrome.GOLD))
	_player_pos = Chrome.label("", 13, Chrome.OK)
	_player_pos.name = "PlayerRank"
	titles.add_child(_player_pos)
	var back := Chrome.make_button("Voltar")
	back.name = "PanelBack"
	back.pressed.connect(_on_back)
	head.add_child(back)

	_summary = Chrome.rich()
	_summary.name = "RankingSummary"
	_summary.custom_minimum_size = Vector2(0, 128)
	_summary.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	root.add_child(_summary)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(260, 0)
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left_scroll)
	_tiers = VBoxContainer.new()
	_tiers.name = "TierList"
	_tiers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tiers.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_tiers)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right_scroll)
	_table = VBoxContainer.new()
	_table.name = "EndlessTable"
	_table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_table.add_theme_constant_override("separation", 6)
	right_scroll.add_child(_table)


func _tier_for(pb: int, tiers: Variant) -> String:
	var tier_name := "bronze"
	if tiers is Dictionary:
		var best_min := -1
		for k in (tiers as Dictionary).keys():
			var t: Dictionary = tiers[k]
			var mn := int(t.get("min_pb", 0))
			if pb >= mn and mn >= best_min:
				best_min = mn
				tier_name = str(k)
	return tier_name


func _fill_tiers(pb: int, tiers: Variant) -> void:
	Chrome.clear_children(_tiers)
	_tiers.add_child(Chrome.label("Faixas", 16, Chrome.GOLD))
	if not (tiers is Dictionary):
		_tiers.add_child(Chrome.label("data/ranking_tiers.json indisponível.", 13, Chrome.WARN))
		return
	var current := _tier_for(pb, tiers)
	var keys: Array = (tiers as Dictionary).keys()
	keys.sort_custom(func(a, b) -> bool:
		return int(tiers[a].get("min_pb", 0)) < int(tiers[b].get("min_pb", 0))
	)
	for k in keys:
		var t: Dictionary = tiers[k]
		var card := PanelContainer.new()
		var mine := str(k) == current
		card.add_theme_stylebox_override("panel", Chrome.card_box(mine, mine))
		Chrome.bind_card_hover(card)
		var box := VBoxContainer.new()
		card.add_child(box)
		box.add_child(Chrome.label("%s%s" % [str(k).capitalize(), "  ·  você" if mine else ""], 14, Chrome.GOLD if mine else Chrome.TEXT))
		box.add_child(Chrome.label("PB mínimo %s  ·  bônus %s" % [str(t.get("min_pb", 0)), str(t.get("bonus", 1))], 12, Chrome.MUTED))
		_tiers.add_child(card)


func _ranking_rows(sd: Dictionary) -> Array:
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("get_endless_ranking"):
		var r: Variant = flow.call("get_endless_ranking")
		if r is Array:
			return r
	var ranking: Variant = sd.get("endless_ranking", [])
	return ranking if ranking is Array else []


func _fill_table(sd: Dictionary) -> void:
	Chrome.clear_children(_table)
	_table.add_child(Chrome.label("Modo Infinito", 16, Chrome.GOLD))
	var ranking := _ranking_rows(sd)
	var player_class := Catalog.class_key(sd)
	var best_wave := int(sd.get("melhor_onda", 0))
	var highlight := -1
	for i in ranking.size():
		if not (ranking[i] is Dictionary):
			continue
		var row: Dictionary = ranking[i]
		var same_class := str(row.get("classe", "")).to_lower() == player_class or Catalog.class_name_pt({"classe": str(row.get("classe", ""))}) == Catalog.class_name_pt(sd)
		if same_class and int(row.get("onda", 0)) == best_wave and best_wave > 0:
			highlight = i
			break
		if highlight < 0 and same_class:
			highlight = i
	if ranking.is_empty():
		_player_pos.text = "Sem corridas no ranking do infinito."
		_table.add_child(Chrome.label("Nenhuma corrida registrada.", 13, Chrome.MUTED))
		return
	if highlight >= 0:
		_player_pos.text = "Sua posição destacada: #%d" % (highlight + 1)
	else:
		_player_pos.text = "Você ainda não aparece no ranking do infinito."
	_table.add_child(_rank_row("#", "Onda", "Abates", "Classe", "Nv.", "Afixos", false, true))
	for i in ranking.size():
		if not (ranking[i] is Dictionary):
			continue
		var r: Dictionary = ranking[i]
		var mine := i == highlight
		_table.add_child(_rank_row(
			str(i + 1),
			str(r.get("onda", 0)),
			str(r.get("mortes", 0)),
			str(r.get("classe", "?")),
			str(r.get("nivel", "-")),
			str(r.get("afixos", "-")) + ("  ← você" if mine else ""),
			mine,
			false
		))


func _rank_row(a: String, b: String, c: String, d: String, e: String, f: String, mine: bool, header: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Chrome.card_box(mine, mine) if not header else Chrome.card_box())
	if not header:
		Chrome.bind_card_hover(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var color := Chrome.MUTED if header else (Chrome.GOLD if mine else Chrome.TEXT)
	for pair in [[a, 36], [b, 70], [c, 80], [d, 110], [e, 50], [f, 120]]:
		var lab := Chrome.label(str(pair[0]), 13, color)
		lab.custom_minimum_size = Vector2(int(pair[1]), 0)
		lab.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(lab)
	return card


func _on_back() -> void:
	closed.emit()
	Chrome.request_close(self)
