extends Control
# Tela de Estatísticas & Carreira — resumo completo de progresso, combate e Modo Infinito.

const CLASS_PT := {
	"warrior": "Guerreiro",
	"trojan": "Troiano",
	"archer": "Arqueiro",
	"taoist": "Taoísta",
	"ninja": "Ninja",
}


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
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
	panel.custom_minimum_size = Vector2(680, 520)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.10, 0.14, 0.96)
	sb.border_color = Color(0.78, 0.63, 0.30, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "ESTATÍSTICAS E CARREIRA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	vb.add_child(title)

	var s := get_node_or_null("/root/SaveManager")
	var sd: Dictionary = s.save_data if s != null else {}
	var st: Dictionary = sd.get("estatisticas", {})
	var cls_key := str(sd.get("classe", "warrior")).to_lower()
	var cls_pt := str(CLASS_PT.get(cls_key, cls_key.capitalize()))

	var total_stars := 0
	var stages_done := 0
	var fp: Dictionary = sd.get("fases_progresso", {})
	for k in ["1", "2", "3", "4"]:
		if fp.has(k) and fp[k] is Dictionary:
			total_stars += int(fp[k].get("estrelas", 0))
			if bool(fp[k].get("concluida", false)):
				stages_done += 1

	var unlocked: Array = sd.get("fases_desbloqueadas", [1])
	var header := Label.new()
	header.name = "HeroHeader"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
	header.text = "%s  ·  %s  ·  Nível %d  ·  Ouro: %d  ·  Cristais: %d" % [
		str(sd.get("nome", "Herói")), cls_pt, int(sd.get("nivel", 1)),
		int(sd.get("ouro", 0)), int(sd.get("cristais", 0))
	]
	vb.add_child(header)

	vb.add_child(HSeparator.new())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	var rows := [
		["Fases Desbloqueadas", "%d / 4" % unlocked.size()],
		["Fases Concluídas", "%d / 4" % stages_done],
		["Estrelas Totais", "%d / 12 ★" % total_stars],
		["Melhor Onda", str(int(sd.get("melhor_onda", 0)))],
		["Abates Totais", str(int(st.get("kills_total", 0)))],
		["Abates com Habilidade", str(int(st.get("skill_kills", 0)))],
		["Chefes Derrotados", str(int(st.get("bosses_total", 0)))],
		["Elites Derrotados", str(int(st.get("elites_total", 0)))],
		["Ondas Concluídas", str(int(st.get("ondas_total", 0)))],
		["Maior Combo", "x%d" % int(st.get("max_combo", 0))],
		["Esquivas / Perfeitas", "%d / %d" % [int(st.get("esquivas_total", 0)), int(st.get("esquivas_perfeitas", 0))]],
		["Forjas / Compras", "%d / %d" % [int(st.get("forges_total", 0)), int(st.get("compras_total", 0))]],
	]
	for r in rows:
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k_lbl := Label.new()
		k_lbl.text = str(r[0])
		k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k_lbl.add_theme_font_size_override("font_size", 14)
		k_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88))
		var v_lbl := Label.new()
		v_lbl.text = str(r[1])
		v_lbl.add_theme_font_size_override("font_size", 15)
		v_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
		cell.add_child(k_lbl)
		cell.add_child(v_lbl)
		grid.add_child(cell)

	vb.add_child(HSeparator.new())

	var ranking: Array = sd.get("endless_ranking", [])
	var end_lbl := Label.new()
	end_lbl.name = "EndlessRecord"
	end_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_lbl.add_theme_font_size_override("font_size", 14)
	end_lbl.add_theme_color_override("font_color", Color(0.70, 0.88, 1.0))
	if ranking.is_empty():
		end_lbl.text = "Modo Infinito: nenhum recorde registrado ainda."
	else:
		var lines_r: Array[String] = []
		for ri in mini(3, ranking.size()):
			var top: Dictionary = ranking[ri]
			lines_r.append("#%d  Onda %d · %d abates · %s (Nv.%d) · %d afixos" % [
				ri + 1, int(top.get("onda", 1)), int(top.get("mortes", 0)),
				str(CLASS_PT.get(str(top.get("classe", "warrior")).to_lower(), str(top.get("classe", "Guerreiro")).capitalize())),
				int(top.get("nivel", 1)), int(top.get("afixos", 0))
			])
		end_lbl.text = "Ranking do Infinito\n" + "\n".join(lines_r)
	vb.add_child(end_lbl)

	var back := Button.new()
	back.name = "Back"
	back.text = "Voltar"
	back.custom_minimum_size = Vector2(160, 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func():
		var target := "res://scenes/lobby/Lobby.tscn"
		var flow := get_node_or_null("/root/GameFlow")
		if flow and flow.has_method("daily_back_target"):
			target = flow.daily_back_target()
		get_tree().change_scene_to_file(target))
	vb.add_child(back)
	back.grab_focus()
