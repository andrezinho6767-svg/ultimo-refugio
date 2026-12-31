extends SceneTree
# Captura telas-chave da Rodada 11 em 1280x720 e 1920x1080 + audita Labels (.0) e limites de tela.

var out_dir: String = "/tmp/r11_shots"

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

func audit_labels(tag: String) -> int:
	var bad := 0
	var rx := RegEx.new()
	rx.compile("\\d\\.0(?:\\b|[^0-9])")
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Label and n.is_visible_in_tree():
			var txt: String = (n as Label).text
			if rx.search(txt) != null:
				bad += 1
				print("FLOAT_ZERO [%s]: %s" % [tag, txt.strip_edges()])
	return bad

func _run() -> void:
	var save := root.get_node("SaveManager")
	save.save_data["tutorial_visto"] = true
	save.save_data["ouro"] = 1200
	save.save_data["nivel"] = 6
	save.save_data["fases_desbloqueadas"] = [1, 2, 3]
	save.save_data["endless_ranking"] = [
		{"onda": 12, "mortes": 64, "classe": "warrior", "nivel": 8},
		{"onda": 9, "mortes": 48, "classe": "archer", "nivel": 6},
	]
	save.store()

	var bad_total := 0
	var scenes := [
		["res://scenes/lobby/Lobby.tscn", "01_lobby.png"],
		["res://scenes/ui/StageSelect.tscn", "02_fases_infinito.png"],
		["res://scenes/forge/Forge.tscn", "03_forja.png"],
		["res://scenes/ui/Settings.tscn", "04_configuracoes.png"],
		["res://scenes/ui/Shop.tscn", "05_loja.png"],
		["res://scenes/ui/Bag.tscn", "06_bolsa.png"],
		["res://scenes/ui/Talents.tscn", "07_talentos.png"],
		["res://scenes/ui/Achievements.tscn", "08_conquistas.png"],
		["res://scenes/ui/Daily.tscn", "09_missoes.png"],
	]
	for item in scenes:
		change_scene_to_file(item[0])
		await frames(10)
		bad_total += audit_labels(item[1])
		await snap(item[1])

	# Combate com ação + números flutuantes + boss zoom
	var flow := root.get_node("GameFlow")
	flow.endless_mode = true
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(18)
	var wms := get_nodes_in_group("wave_manager")
	if not wms.is_empty() and wms[0].has_method("roll_endless_affix"):
		wms[0].roll_endless_affix(3)
	var players := get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0]
		var fb := root.get_node_or_null("FeedbackService")
		if fb:
			if fb.has_method("show_damage"):
				var es := get_nodes_in_group("enemies")
				fb.show_damage(es[0] if not es.is_empty() else p, 48, true)
			if fb.has_method("show_heal"):
				fb.show_heal(p, 25)
	await frames(6)
	bad_total += audit_labels("10_combate_infinito.png")
	await snap("10_combate_infinito.png")

	# Combate com Chefe
	if root.has_node("BossSpawner"):
		root.get_node("BossSpawner").spawn_boss(5)
	await frames(18)
	bad_total += audit_labels("11_combate_chefe.png")
	await snap("11_combate_chefe.png")
	flow.endless_mode = false

	print("AUDIT_FLOAT_ZERO_TOTAL: %d" % bad_total)
	quit(0 if bad_total == 0 else 1)
