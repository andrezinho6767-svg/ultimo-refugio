extends Control

const CLASS_PT_RANK := {"warrior": "Guerreiro", "trojan": "Troiano", "archer": "Arqueiro", "taoist": "Taoísta", "ninja": "Ninja"}
# Seleção de Fases — mostra desbloqueio, estrelas, melhor onda, Modo Infinito e Ranking local.

const STAGE_TITLES := {
	1: "Fase 1 — Floresta (5 ondas)",
	2: "Fase 2 — Caverna (10 ondas)",
	3: "Fase 3 — Ruínas (15 ondas)",
	4: "Fase 4 — Cidadela Sombria (20 ondas)",
}

var _stage_btns: Array[Button] = []
var _endless_btn: Button
var _ranking_lbl: Label


func _ready() -> void:
	_build_ui()
	_refresh()


func _build_ui() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := Panel.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -320.0
	panel.offset_right = 320.0
	panel.offset_top = -295.0
	panel.offset_bottom = 295.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.11, 0.15, 0.96)
	sb.border_color = Color(0.75, 0.60, 0.30, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var title := Label.new()
	title.text = "SELEÇÃO DE FASES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(20, 18)
	title.size = Vector2(600, 34)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	panel.add_child(title)

	_stage_btns.clear()
	for idx in 4:
		var st: int = idx + 1
		var b := Button.new()
		b.name = "Stage%d" % st
		b.position = Vector2(30, 64 + idx * 50)
		b.size = Vector2(580, 42)
		b.pressed.connect(func(): start(st))
		panel.add_child(b)
		_stage_btns.append(b)

	_endless_btn = Button.new()
	_endless_btn.name = "EndlessBtn"
	_endless_btn.text = "∞ Modo Infinito — Sobrevivência sem limite de ondas"
	_endless_btn.position = Vector2(30, 272)
	_endless_btn.size = Vector2(580, 46)
	_endless_btn.pressed.connect(start_endless)
	panel.add_child(_endless_btn)

	var rank_title := Label.new()
	rank_title.text = "Ranking Local — Modo Infinito (Top 5)"
	rank_title.position = Vector2(30, 330)
	rank_title.size = Vector2(580, 24)
	rank_title.add_theme_font_size_override("font_size", 15)
	rank_title.add_theme_color_override("font_color", Color(0.92, 0.82, 0.50))
	panel.add_child(rank_title)

	_ranking_lbl = Label.new()
	_ranking_lbl.name = "RankingLabel"
	_ranking_lbl.position = Vector2(30, 356)
	_ranking_lbl.size = Vector2(580, 168)
	_ranking_lbl.add_theme_font_size_override("font_size", 13)
	_ranking_lbl.add_theme_color_override("font_color", Color(0.80, 0.84, 0.90))
	panel.add_child(_ranking_lbl)

	var back := Button.new()
	back.name = "Back"
	back.text = "Voltar"
	back.position = Vector2(245, 534)
	back.size = Vector2(150, 40)
	back.pressed.connect(func():
		var target := "res://scenes/MainMenu.tscn"
		var flow := get_node_or_null("/root/GameFlow")
		if flow and flow.has_method("daily_back_target"):
			target = flow.daily_back_target()
		get_tree().change_scene_to_file(target))
	panel.add_child(back)


func _stars_str(n: int) -> String:
	var s := ""
	for i in 3:
		s += "★" if i < n else "☆"
	return s


func _refresh() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	for idx in 4:
		var st: int = idx + 1
		var b: Button = _stage_btns[idx]
		var unlocked: bool = true if flow == null else flow.is_stage_unlocked(st)
		var prog: Dictionary = flow.get_stage_progress(st) if flow and flow.has_method("get_stage_progress") else {}
		var stars := int(prog.get("estrelas", 0))
		var best := int(prog.get("melhor_onda", 0))
		if unlocked:
			b.disabled = false
			b.text = "%s  %s  (Melhor: %d)" % [STAGE_TITLES[st], _stars_str(stars), best]
		else:
			b.disabled = true
			b.text = "%s  [Bloqueada — conclua Fase %d]" % [STAGE_TITLES[st], st - 1]

	var ranking: Array = flow.get_endless_ranking() if flow and flow.has_method("get_endless_ranking") else []
	if ranking.is_empty():
		_ranking_lbl.text = "Nenhum recorde registrado ainda. Entre no Modo Infinito!"
	else:
		var lines: Array[String] = []
		for i in mini(5, ranking.size()):
			var r: Dictionary = ranking[i]
			lines.append("#%d  Onda %d  |  %d abates  |  %s (Nv.%d)  |  %d afixos" % [
				i + 1, int(r.get("onda", 1)), int(r.get("mortes", 0)),
				str(CLASS_PT_RANK.get(str(r.get("classe", "warrior")).to_lower(), str(r.get("classe", "Guerreiro")).capitalize())), int(r.get("nivel", 1)), int(r.get("afixos", 0))
			])
		_ranking_lbl.text = "\n".join(lines)


func start(n: int) -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("is_stage_unlocked") and not flow.is_stage_unlocked(n):
		return
	if flow:
		flow.endless_mode = false
		if flow.has_method("select_stage"):
			flow.select_stage(n)
	elif has_node("/root/SaveManager"):
		get_node("/root/SaveManager").save_data.fase = n
		get_node("/root/SaveManager").store()
	if flow and flow.has_method("go_to_scene"): flow.go_to_scene("res://scenes/combat/Combat.tscn", true)
	else: get_tree().change_scene_to_file("res://scenes/combat/Combat.tscn")


func start_endless() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("start_endless"):
		flow.start_endless()
	if flow and flow.has_method("go_to_scene"): flow.go_to_scene("res://scenes/combat/Combat.tscn", true)
	else: get_tree().change_scene_to_file("res://scenes/combat/Combat.tscn")
