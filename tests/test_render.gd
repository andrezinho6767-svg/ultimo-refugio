extends SceneTree
# Driver de validação renderizada real (X11 + OpenGL3) — percorre todas as telas,
# captura screenshots PNG e audita geometria/limites dos nós de UI em 1280x720 e 1920x1080.

var out_dir: String = "/workspace/ur3d-absoluto/screenshots/1280x720"
var issues: Array[String] = []

func frames(n: int = 8) -> void:
	for _i in n:
		await process_frame

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("_run")

func audit_ui(tag: String) -> void:
	var vp := root.get_visible_rect().size
	var stack: Array[Node] = [current_scene]
	var out_count := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control and n.visible and n.is_visible_in_tree():
			var r: Rect2 = n.get_global_rect()
			if r.size.x > 1.0 and r.size.y > 1.0:
				if r.position.x < -4.0 or r.position.y < -4.0 or r.end.x > vp.x + 4.0 or r.end.y > vp.y + 4.0:
					out_count += 1
					if out_count <= 5:
						issues.append("[%s %dx%d] OUT_OF_BOUNDS %s rect=%s" % [tag, int(vp.x), int(vp.y), str(n.get_path()), str(r)])
			if n is Label or n is Button:
				var txt := str(n.get("text"))
				if NumberFormat.has_trailing_dot_zero(txt):
					issues.append("[%s %dx%d] DOT_ZERO %s text=%s" % [tag, int(vp.x), int(vp.y), str(n.get_path()), txt.replace("\n", " | ")])
		if n is ScrollContainer:
			continue
		for c in n.get_children():
			stack.append(c)

func snap(filename: String) -> void:
	await frames(6)
	audit_ui(filename)
	var img: Image = root.get_texture().get_image()
	if img != null:
		var p := out_dir.path_join(filename)
		var err := img.save_png(p)
		print("SNAP: %s (%dx%d) err=%d" % [filename, img.get_width(), img.get_height(), err])
	else:
		issues.append("[%s] get_image() returned null" % filename)

func _run() -> void:
	var save := root.get_node("SaveManager")
	save.save_data["nivel"] = 4
	save.save_data["ouro"] = 850
	save.save_data["tutorial_visto"] = false
	save.save_data["endless_ranking"] = [
		{"onda": 12, "mortes": 64, "classe": "warrior", "nivel": 5},
		{"onda": 8, "mortes": 41, "classe": "ninja", "nivel": 4},
	]
	if root.has_node("Progression"):
		root.get_node("Progression").level = 4
	save.store()

	# 1. MainMenu
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await snap("01_main_menu.png")

	# 2. Lobby
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await frames(10)
	await snap("02_lobby.png")

	# 3. Fases
	var flow := root.get_node("GameFlow")
	flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	change_scene_to_file("res://scenes/ui/StageSelect.tscn")
	await snap("03_fases.png")

	# 4. Loja
	change_scene_to_file("res://scenes/ui/Shop.tscn")
	await snap("04_loja.png")

	# 5. Forja
	change_scene_to_file("res://scenes/forge/Forge.tscn")
	await snap("05_forja.png")

	# 6. Bolsa
	change_scene_to_file("res://scenes/ui/Bag.tscn")
	await snap("06_bolsa.png")

	# 7. Equipamentos
	change_scene_to_file("res://scenes/ui/Equipment.tscn")
	await snap("07_equipamentos.png")

	# 8. Missões
	change_scene_to_file("res://scenes/ui/Daily.tscn")
	await snap("08_missoes.png")

	# 9. Conquistas
	change_scene_to_file("res://scenes/ui/Achievements.tscn")
	await snap("09_conquistas.png")

	# 10. Talentos
	change_scene_to_file("res://scenes/ui/Talents.tscn")
	await snap("10_talentos.png")

	# 11. Configurações
	change_scene_to_file("res://scenes/ui/Settings.tscn")
	await snap("11_configuracoes.png")

	# 12. Combate — Tutorial inicial
	flow.endless_mode = false
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(15)
	await snap("12_combate_tutorial.png")

	# 13. Combate — Ação (fechar tutorial, mover, atacar, habilidade, poção, esquiva)
	var dirs := get_nodes_in_group("combat_director")
	if not dirs.is_empty() and dirs[0].has_method("dismiss_tutorial"):
		dirs[0].dismiss_tutorial()
	var players := get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0]
		p.velocity = Vector3(4, 0, 2)
		p.move_and_slide()
		if p.has_method("basic_attack"):
			p.basic_attack()
		if p.has_method("use_class_skill"):
			p.use_class_skill(0)
		if p.has_method("try_dodge"):
			p.try_dodge()
		if "health" in p:
			p.health = maxf(10.0, p.max_health * 0.72)
		if root.has_node("Consumables"):
			root.get_node("Consumables").use_health_potion()
	if not players.is_empty() and players[0].has_method("show_floating_text"):
		players[0].show_floating_text("+45 VIDA", Color(0.35, 1.0, 0.45))
	await frames(6)
	await snap("13_combate_acao.png")

	# 14. Combate — Menu de Pausa
	if not dirs.is_empty() and dirs[0].has_method("pause_game"):
		dirs[0].pause_game()
	await snap("14_combate_pausa.png")
	if not dirs.is_empty() and dirs[0].has_method("resume_game"):
		dirs[0].resume_game()
	await frames(4)

	# 15. Combate — Tela de Resultado (Vitória)
	if not dirs.is_empty() and dirs[0].has_method("finish"):
		dirs[0].finish("vitoria")
	await snap("15_combate_resultado.png")

	print("RENDER_AUDIT_ISSUES: %d" % issues.size())
	for iss in issues:
		print("ISSUE: " + iss)
	quit(0)
