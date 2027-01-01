extends Control
## Painel AR de Ranking: Poder, recordes, patentes, marcos e ranking vazio.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Catalog := preload("res://ui/ranking/ranking_catalog.gd")

var _overlay_host: Node = null
var _standalone: bool = true
var _summary: Label
var _player_pos: Label
var _pb_table: VBoxContainer
var _rank_table: VBoxContainer
var _tier_table: VBoxContainer
var _reward_table: VBoxContainer
var _claim_btn: Button
var _empty: Label


func _ready() -> void:
	name = "RankingPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = preload("res://scripts/ui/PainelTema.gd").shared_theme()
	ThemeBoot.ensure(get_tree())
	_build()
	refresh()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func player_row_highlighted() -> bool:
	return find_child("PlayerPowerRow", true, false) != null


func remote_is_empty() -> bool:
	return Catalog.remote_rows().is_empty()


func refresh() -> void:
	var sd := Catalog.save_data(self)
	var pb := int(sd.get("pb", 0))
	var torre := int(sd.get("torre", 0))
	if _summary != null:
		_summary.text = "%s  ·  %s  ·  Nv. %d  ·  BP %d  ·  Torre %d  ·  Set: %s" % [
			str(sd.get("nome", "Herói")),
			Catalog.class_name_pt(sd),
			int(sd.get("nivel", 1)),
			pb,
			torre,
			Catalog.equipped_set_label(sd),
		]
	_fill_pb(sd)
	_fill_rank(sd)
	_fill_tiers(torre)
	var Vfx := load("res://ui/vfx/vfx_efeitos.gd")
	if Vfx != null and is_inside_tree() and not has_meta("vfx_ranking"):
		set_meta("vfx_ranking", true)
		Vfx.subir_ranking(self)
	if _claim_btn != null:
		_claim_btn.text = "Resgatar Recompensa"
		_claim_btn.disabled = true
		_claim_btn.tooltip_text = "TODO: falta API de resgate de recompensa de Ranking/Marcos."
		ThemeKit.style_button(_claim_btn, false)


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = ThemeKit.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "RankingShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 36
	shell.offset_top = 64
	shell.offset_right = -36
	shell.offset_bottom = -24
	shell.add_theme_stylebox_override("panel", preload("res://scripts/ui/PainelTema.gd").panel_box())
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	var title := Label.new()
	title.name = "Title"
	title.text = "Ranking"
	ThemeKit.style_label(title, true)
	titles.add_child(title)
	_player_pos = Label.new()
	_player_pos.name = "PlayerRank"
	ThemeKit.style_label(_player_pos, false)
	titles.add_child(_player_pos)
	_summary = Label.new()
	_summary.name = "RankingSummary"
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_summary, false)
	titles.add_child(_summary)
	var back := Button.new()
	back.name = "CloseBtn"
	back.text = "Fechar"
	back.pressed.connect(_go_back)
	ThemeKit.style_button(back, false)
	head.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	body.add_child(_column("Recordes de PB", "PbColumn", true))
	_pb_table = body.get_child(0).get_node("Scroll/List") as VBoxContainer
	body.add_child(_column("Ranking de Poder", "RankColumn", true))
	_rank_table = body.get_child(1).get_node("Scroll/List") as VBoxContainer
	body.add_child(_column("Faixas e recompensas", "TierColumn", true))
	_tier_table = body.get_child(2).get_node("Scroll/List") as VBoxContainer
	_reward_table = _tier_table

	_empty = Label.new()
	_empty.name = "RankingEmpty"
	_empty.visible = false
	root.add_child(_empty)

	_claim_btn = Button.new()
	_claim_btn.name = "ClaimReward"
	_claim_btn.text = "Resgatar Recompensa"
	_claim_btn.disabled = true
	ThemeKit.style_button(_claim_btn, false)
	root.add_child(_claim_btn)


func _column(title: String, col_name: String, expand: bool) -> Control:
	var wrap := VBoxContainer.new()
	wrap.name = col_name
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL if expand else Control.SIZE_FILL
	wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lbl := Label.new()
	lbl.text = title
	ThemeKit.style_label(lbl, true)
	wrap.add_child(lbl)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrap.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	return wrap


func _fill_pb(sd: Dictionary) -> void:
	_clear(_pb_table)
	_pb_table.add_child(_note(Catalog.MAP_FORMULA))
	_pb_table.add_child(_icon_row(Catalog.pb_texture(), "Poder salvo (BP)", str(int(sd.get("pb", 0))), true))
	_pb_table.add_child(_note("Teto v99: %d" % Catalog.POWER_CAP))
	_pb_table.add_child(_note("PB vitória %d · arena %d · chefe %d–%d" % [
		Catalog.PB_VITORIA, Catalog.PB_ARENA, Catalog.PB_CHEFE_MIN, Catalog.PB_CHEFE_MAX,
	]))
	_pb_table.add_child(_icon_row(Catalog.pb_texture(), "Torre", "andar %d" % int(sd.get("torre", 0)), false))
	_pb_table.add_child(_icon_row(Catalog.pb_texture(), "Modo Infinito", "melhor onda %d" % int(sd.get("melhor_onda", 0)), false))
	var progress: Variant = sd.get("fases_progresso", {})
	if progress is Dictionary:
		var keys: Array = (progress as Dictionary).keys()
		keys.sort()
		for key in keys:
			var row: Variant = progress[key]
			if not (row is Dictionary):
				continue
			var stage := int(str(key))
			var stage_name := "Fase %s" % str(key)
			var flow := get_node_or_null("/root/GameFlow")
			if flow != null and flow.has_method("stage_name"):
				stage_name = str(flow.call("stage_name", stage))
			_pb_table.add_child(_icon_row(
				Catalog.pb_texture(),
				stage_name,
				"melhor onda %d · estrelas %d" % [int(row.get("melhor_onda", 0)), int(row.get("estrelas", 0))],
				false
			))
	var modes: Variant = Catalog.load_json(Catalog.MODES_PATH)
	if modes is Dictionary:
		_pb_table.add_child(_note("Modos em data/modes.json (sem PB por modo no save):"))
		for mode_id in (modes as Dictionary).keys():
			var mode: Variant = modes[mode_id]
			var nome := str(mode_id)
			if mode is Dictionary:
				nome = str(mode.get("nome", mode_id))
			_pb_table.add_child(_note("%s — recorde de PB não gravado neste save" % nome))


func _fill_rank(sd: Dictionary) -> void:
	_clear(_rank_table)
	_rank_table.add_child(_note(Catalog.MAP_RANKING))
	_rank_table.add_child(_header_row())
	var player := _power_row(
		"1",
		str(sd.get("nome", "Herói")),
		Catalog.class_name_pt(sd),
		str(int(sd.get("nivel", 1))),
		str(int(sd.get("pb", 0))),
		str(int(sd.get("torre", 0))),
		Catalog.equipped_set_label(sd),
		true
	)
	player.name = "PlayerPowerRow"
	_rank_table.add_child(player)
	var remote := Catalog.remote_rows()
	if remote.is_empty():
		_player_pos.text = "Ranking global vazio. Só o seu registro local aparece."
		_empty.text = "data/ranking.json não tem linhas. Nenhuma posição inventada."
		_rank_table.add_child(_note("data/ranking.json não tem linhas. Nenhuma posição inventada."))
		_rank_table.add_child(_note("Sem outros heróis no ranking de Poder."))
	else:
		_empty.text = ""
		_player_pos.text = "Sua linha local está destacada."
		for i in remote.size():
			if not (remote[i] is Dictionary):
				continue
			var row: Dictionary = remote[i]
			_rank_table.add_child(_power_row(
				str(i + 1),
				str(row.get("nome", row.get("heroi", "?"))),
				str(row.get("classe", "?")),
				str(row.get("nivel", "?")),
				str(row.get("bp", row.get("pb", "?"))),
				str(row.get("torre", "?")),
				str(row.get("set", "?")),
				false
			))
	var endless: Array = sd.get("endless_ranking", [])
	_rank_table.add_child(_note("Modo Infinito (save)"))
	if endless.is_empty():
		_rank_table.add_child(_note("Nenhuma corrida registrada."))
	else:
		for i in endless.size():
			if not (endless[i] is Dictionary):
				continue
			var run: Dictionary = endless[i]
			var mine := str(run.get("classe", "")).to_lower() == str(sd.get("classe", "")).to_lower() and int(run.get("onda", 0)) == int(sd.get("melhor_onda", 0)) and int(sd.get("melhor_onda", 0)) > 0
			_rank_table.add_child(_note("%d. onda %s · %s · nv %s%s" % [
				i + 1, str(run.get("onda", 0)), str(run.get("classe", "?")), str(run.get("nivel", "?")),
				"  ← você" if mine else "",
			]))


func _fill_tiers(torre: int) -> void:
	_clear(_tier_table)
	_fill_rewards()
	_tier_table.add_child(_note(Catalog.MAP_TORRE))
	var current := Catalog.patente_for_floor(torre)
	for i in Catalog.TORRE_PATENTES.size():
		var nome := Catalog.TORRE_PATENTES[i]
		var mine := nome == current
		_tier_table.add_child(_icon_row(
			Catalog.pb_texture(),
			"%s%s" % [nome, "  ·  você" if mine else ""],
			"a partir do andar %d" % (i * 10),
			mine
		))
	_tier_table.add_child(_note("Faixas de data/ranking_tiers.json (protótipo, fora do mapa):"))
	var tiers := Catalog.prototype_tiers()
	var keys: Array = tiers.keys()
	keys.sort_custom(func(a, b) -> bool:
		return int(tiers[a].get("min_pb", 0)) < int(tiers[b].get("min_pb", 0))
	)
	var pb := int(Catalog.save_data(self).get("pb", 0))
	for k in keys:
		var t: Dictionary = tiers[k]
		var mn := int(t.get("min_pb", 0))
		_tier_table.add_child(_note("%s — PB mínimo %d · bônus %s%s" % [
			str(k).capitalize(), mn, str(t.get("bonus", 1)),
			"  ·  faixa do save" if pb >= mn else "",
		]))


func _fill_rewards() -> void:
	_reward_table.add_child(_note(Catalog.MAP_MARCOS))
	for marco in Catalog.MARCOS:
		var metas: Array = marco.get("metas", [])
		var bits: PackedStringArray = []
		for i in metas.size():
			bits.append("%s→%d PB" % [str(metas[i]), Catalog.marco_reward(i)])
		_reward_table.add_child(_icon_row(
			Catalog.pb_texture(),
			str(marco.get("nome", "Marco")),
			", ".join(bits),
			false
		))
	for line in Catalog.divergence_lines():
		_reward_table.add_child(_note(line))
	_reward_table.add_child(_note("TODO: falta API de resgate. O botão permanece desligado."))


func _header_row() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeKit.slot_box(ThemeKit.GOLD, false))
	var lbl := Label.new()
	lbl.text = "Herói · Classe · Nível · BP · Torre · Set equipado"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(lbl, false)
	card.add_child(lbl)
	return card


func _power_row(a: String, b: String, c: String, d: String, e: String, f: String, g: String, mine: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeKit.slot_box(ThemeKit.GOLD, mine))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	if mine:
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = Catalog.pb_texture()
		row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var top := Label.new()
	top.text = "%s  %s  ·  %s  ·  Nv. %s" % [a, b, c, d]
	top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(top, false)
	texts.add_child(top)
	var bot := Label.new()
	bot.text = "BP %s  ·  Torre %s  ·  Set: %s" % [e, f, g]
	bot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(bot, false)
	texts.add_child(bot)
	if mine:
		top.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
		bot.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	return card


func _icon_row(tex: Texture2D, title: String, detail: String, selected: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeKit.slot_box(ThemeKit.GOLD, selected))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = tex
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var name_lbl := Label.new()
	name_lbl.text = title
	ThemeKit.style_label(name_lbl, false)
	texts.add_child(name_lbl)
	var det := Label.new()
	det.text = detail
	det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(det, false)
	texts.add_child(det)
	return card


func _note(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(lbl, false)
	return lbl


func _go_back() -> void:
	closed.emit()
	if _standalone:
		var tree := get_tree()
		if tree != null:
			tree.change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		return
	queue_free()


func _clear(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		child.queue_free()
