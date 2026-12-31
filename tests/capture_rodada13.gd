extends SceneTree
# Captura TODAS as 14 telas da Rodada 12 em 1280x720 e 1920x1080 + audita Labels (.0) e botões fora da tela.

var out_dir: String = "/tmp/r12_shots"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	call_deferred("_run")

func frames(n: int = 8) -> void:
	for _i in n:
		await process_frame

func snap(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(out_dir.path_join(fname))
		print("SNAP: " + fname)

func _inside_scroll(n: Node) -> bool:
	var cur := n.get_parent()
	while cur != null:
		if cur is ScrollContainer:
			return true
		cur = cur.get_parent()
	return false

func audit_screen(tag: String) -> Array[int]:
	var bad_float := 0
	var bad_clip := 0
	var rx := RegEx.new()
	rx.compile("\\d\\.0(?:\\b|[^0-9])")
	var vp_sz := root.get_visible_rect().size
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Label and n.is_visible_in_tree():
			var txt: String = (n as Label).text
			if rx.search(txt) != null:
				bad_float += 1
				print("FLOAT_ZERO [%s]: %s" % [tag, txt.strip_edges()])
		elif n is Button and n.is_visible_in_tree() and not _inside_scroll(n):
			var rect: Rect2 = (n as Control).get_global_rect()
			if rect.size.x > 0 and rect.size.y > 0:
				if rect.position.x < -2 or rect.position.y < -2 or rect.end.x > vp_sz.x + 2 or rect.end.y > vp_sz.y + 2:
					bad_clip += 1
					print("CLIPPED_BTN [%s]: %s rect=%s vp=%s" % [tag, n.name, str(rect), str(vp_sz)])
	return [bad_float, bad_clip]

func _run() -> void:
	var save := root.get_node("SaveManager")
	save.save_data["tutorial_visto"] = true
	save.save_data["ouro"] = 1850
	save.save_data["cristais"] = 45
	save.save_data["nivel"] = 10
	save.save_data["melhor_onda"] = 15
	save.save_data["fases_desbloqueadas"] = [1, 2, 3, 4]
	save.save_data["fases_progresso"]["1"] = {"estrelas": 3, "melhor_onda": 5, "concluida": true}
	save.save_data["fases_progresso"]["2"] = {"estrelas": 3, "melhor_onda": 10, "concluida": true}
	save.save_data["fases_progresso"]["3"] = {"estrelas": 2, "melhor_onda": 15, "concluida": true}
	save.save_data["estatisticas"]["kills_total"] = 240
	save.save_data["estatisticas"]["bosses_total"] = 6
	save.save_data["estatisticas"]["elites_total"] = 18
	save.save_data["estatisticas"]["esquivas_total"] = 62
	save.save_data["estatisticas"]["esquivas_perfeitas"] = 9
	save.save_data["estatisticas"]["max_combo"] = 28
	save.save_data["estatisticas"]["ondas_total"] = 42
	save.save_data["estatisticas"]["skill_kills"] = 96
	save.save_data["estatisticas"]["forges_total"] = 7
	save.save_data["estatisticas"]["compras_total"] = 11
	save.save_data["endless_ranking"] = [
		{"onda": 15, "mortes": 92, "classe": "warrior", "nivel": 10, "afixos": 5},
		{"onda": 12, "mortes": 68, "classe": "archer", "nivel": 8, "afixos": 4},
		{"onda": 9, "mortes": 47, "classe": "ninja", "nivel": 7, "afixos": 3},
	]
	save.store()

	var bad_f := 0
	var bad_c := 0
	var scenes := [
		["res://scenes/MainMenu.tscn", "01_menu.png"],
		["res://scenes/lobby/Lobby.tscn", "02_lobby.png"],
		["res://scenes/ui/StageSelect.tscn", "03_fases_infinito.png"],
		["res://scenes/ui/CareerStats.tscn", "04_estatisticas.png"],
		["res://scenes/forge/Forge.tscn", "05_forja.png"],
		["res://scenes/ui/Settings.tscn", "06_configuracoes.png"],
		["res://scenes/ui/Shop.tscn", "07_loja.png"],
		["res://scenes/ui/Bag.tscn", "08_bolsa.png"],
		["res://scenes/ui/Equipment.tscn", "09_equipamentos.png"],
		["res://scenes/ui/Talents.tscn", "10_talentos.png"],
		["res://scenes/ui/Achievements.tscn", "11_conquistas.png"],
		["res://scenes/ui/Daily.tscn", "12_missoes.png"],
	]
	for item in scenes:
		change_scene_to_file(item[0])
		await frames(10)
		var res := audit_screen(item[1])
		bad_f += res[0]
		bad_c += res[1]
		await snap(item[1])

	# Combate Infinito com Afixo + Elite + Loot Rarity + Dano Crítico
	var flow := root.get_node("GameFlow")
	flow.endless_mode = true
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(18)
	var wms := get_nodes_in_group("wave_manager")
	if not wms.is_empty():
		wms[0].roll_endless_affix(18)
		wms[0].spawn_enemy(false, true)
	await frames(6)
	var players := get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0]
		var fb := root.get_node_or_null("FeedbackService")
		if fb:
			var es := get_nodes_in_group("enemies")
			fb.show_damage(es[0] if not es.is_empty() else p, 84, true)
			fb.show_loot(p, "Lâmina Épica", "epico")
	await frames(4)
	var res13 := audit_screen("13_combate_elite_infinito.png")
	bad_f += res13[0]
	bad_c += res13[1]
	await snap("13_combate_elite_infinito.png")

	# Combate na Fase 4 com Chefe Imperador Sombrio + Telégrafo de Golpe em Área + Boss Zoom
	flow.endless_mode = false
	flow.start_stage(4)
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(18)
	players = get_nodes_in_group("player")
	if root.has_node("BossSpawner"):
		var boss = root.get_node("BossSpawner").spawn_boss(20)
		await frames(12)
		if boss != null and is_instance_valid(boss) and not players.is_empty():
			boss.global_position = players[0].global_position + Vector3(0, 0, -4.5)
			if boss.has_method("_start_aoe_telegraph"):
				boss.call("_start_aoe_telegraph", players[0].global_position + Vector3(0, 0, -1.5), true)
	await frames(8)
	var res14 := audit_screen("14_combate_imperador_sombrio.png")
	bad_f += res14[0]
	bad_c += res14[1]
	await snap("14_combate_imperador_sombrio.png")

	# 15. Modal de Diagnóstico do Sistema em Configurações
	change_scene_to_file("res://scenes/ui/Settings.tscn")
	for _i in 6: await process_frame
	var dbtn := current_scene.find_child("DiagnosticoBtn", true, false) as Button
	if dbtn != null:
		dbtn.emit_signal("pressed")
		for _i in 6: await process_frame
		await snap("15_diagnostico.png")
	print("AUDIT_R13: float_zero=%d clipped_btn=%d" % [bad_f, bad_c])
	quit(0 if (bad_f == 0 and bad_c == 0) else 1)
