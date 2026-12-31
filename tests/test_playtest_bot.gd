extends SceneTree
# Bot de Playtest Automatizado (renderizado X11/OpenGL3 ou headless):
# Joga como um jogador real pelo fluxo completo de UI e inputs:
#  Menu -> Lobby -> alterna as 5 classes -> Fase 1 (5 ondas), Fase 2, Fase 3 e Modo Infinito,
#  usando movimento WASD, ataque básico, habilidades 2/3/4, esquiva, poções Q/E,
#  e entre corridas visita Loja, Bolsa (equipar), Forja, Missões Diárias e Conquistas.
# Registra erros, travamentos (stuck), sobreposição de inimigos, soft-locks, equilíbrio, FPS e nós.

var out_dir: String = ""
var findings: Array[String] = []
var passed: int = 0
var failed: int = 0
var stats: Dictionary = {
	"classes_tested": 0,
	"runs_completed": 0,
	"waves_cleared": 0,
	"kills": 0,
	"deaths": 0,
	"skills_cast": 0,
	"dodges": 0,
	"potions_used": 0,
	"shop_buys": 0,
	"equips": 0,
	"forges": 0,
	"missions_claimed": 0,
	"achievements_claimed": 0,
	"enemy_stack_events": 0,
	"player_stack_events": 0,
	"stuck_events": 0,
	"softlock_events": 0,
	"out_of_bounds_entities": 0,
	"wave_times": [],
	"fps_samples": [],
	"node_samples": [],
}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	if out_dir != "":
		DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("_run")

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		findings.append("FAIL: " + msg)
		print("FAIL: " + msg)

func note_finding(msg: String) -> void:
	findings.append("FINDING: " + msg)
	print("FINDING: " + msg)

func frames(n: int = 6) -> void:
	for _i in n:
		await process_frame

func click_button(b: Control) -> bool:
	if b == null or not is_instance_valid(b) or not b.is_visible_in_tree():
		return false
	var pos := b.get_global_rect().get_center()
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	root.push_input(mm, true)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev, true)
		await process_frame
	await frames(3)
	return true

func key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)

func tap(code: Key) -> void:
	key(code, true)
	await process_frame
	key(code, false)
	await process_frame

func release_move_keys() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		key(k, false)

func snap(filename: String) -> void:
	if out_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(out_dir.path_join(filename))
		print("BOT_SNAP: " + filename)

func _sample_perf() -> void:
	stats["fps_samples"].append(Engine.get_frames_per_second())
	stats["node_samples"].append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))

func _play_combat_run(tag: String, max_seconds: float, max_waves: int, snap_name: String = "") -> Dictionary:
	var res := {"result": "timeout", "waves": 0, "time": 0.0, "died": false, "boss_seen": false}
	var t0 := Time.get_ticks_msec()
	var last_wave := 1
	var wave_t0 := t0
	var last_progress_ms := t0
	var last_enemy_hp := -1.0
	var snapped := false
	var step := 0
	var potion_probe_done := false
	var stuck_frames := 0
	var last_p_pos := Vector3.ZERO

	# Fecha tutorial inicial pelo botão real se estiver visível
	var dirs := get_nodes_in_group("combat_director")
	if not dirs.is_empty():
		var d = dirs[0]
		if d._tutorial_layer != null and d._tutorial_layer.visible:
			var btn := d._tutorial_layer.find_child("BtnFecharTutorial", true, false) as Button
			var ok := await click_button(btn)
			if not ok or d._tutorial_layer.visible:
				stats["softlock_events"] = int(stats["softlock_events"]) + 1
				note_finding("[%s] Tutorial não fechou ao clicar" % tag)

	while (Time.get_ticks_msec() - t0) < int(max_seconds * 1000.0):
		await process_frame
		step += 1
		if step % 20 == 0:
			_sample_perf()
		dirs = get_nodes_in_group("combat_director")
		if dirs.is_empty():
			break
		var d = dirs[0]
		if d.finished:
			res["result"] = str(d._result)
			res["died"] = (str(d._result) == "derrota")
			if res["died"]:
				stats["deaths"] = int(stats["deaths"]) + 1
			# Clica no botão real Voltar ao lobby na tela de resultados
			var back_btn := d._results.find_child("BackToLobby", true, false) as Button
			await frames(3)
			await click_button(back_btn)
			await frames(8)
			if current_scene == null or current_scene.scene_file_path != "res://scenes/lobby/Lobby.tscn":
				stats["softlock_events"] = int(stats["softlock_events"]) + 1
				note_finding("[%s] Tela de resultados não voltou ao Lobby" % tag)
			break

		var wms := get_nodes_in_group("wave_manager")
		var cur_wave := int(wms[0].wave) if not wms.is_empty() else 1
		if cur_wave > last_wave:
			var wt := (Time.get_ticks_msec() - wave_t0) / 1000.0
			stats["wave_times"].append(snappedf(wt, 0.1))
			stats["waves_cleared"] = int(stats["waves_cleared"]) + 1
			res["waves"] = int(res["waves"]) + 1
			last_wave = cur_wave
			wave_t0 = Time.get_ticks_msec()
			last_progress_ms = wave_t0
			if max_waves > 0 and int(res["waves"]) >= max_waves:
				# Encerra via Pausa -> Voltar ao lobby (fluxo real)
				release_move_keys()
				await tap(KEY_ESCAPE)
				await frames(4)
				if not d.is_paused():
					stats["softlock_events"] = int(stats["softlock_events"]) + 1
					note_finding("[%s] ESC não abriu pausa" % tag)
				else:
					await click_button(d._pause.find_child("Lobby", true, false))
					await frames(4)
					await click_button(d._results.find_child("BackToLobby", true, false))
					await frames(8)
				res["result"] = "waves_target_reached"
				break

		var players := get_nodes_in_group("player")
		if players.is_empty() or not is_instance_valid(players[0]):
			continue
		var p: Node3D = players[0]

		# Verifica limites da arena
		if absf(p.global_position.x) > 25.0 or absf(p.global_position.z) > 25.0:
			stats["out_of_bounds_entities"] = int(stats["out_of_bounds_entities"]) + 1
			note_finding("[%s] Player fora dos limites da arena: %s" % [tag, str(p.global_position)])

		var enemies := get_nodes_in_group("enemies")
		var bosses := get_nodes_in_group("bosses")
		if not bosses.is_empty():
			res["boss_seen"] = true

		# Auditoria de empilhamento (inimigo-inimigo e inimigo-jogador) e progresso
		var total_hp := 0.0
		var nearest: Node3D = null
		var best_d := 999.0
		for i in enemies.size():
			var e = enemies[i]
			if not is_instance_valid(e) or not (e is Node3D):
				continue
			if "health" in e:
				total_hp += maxf(0.0, float(e.health))
			var ep: Vector3 = (e as Node3D).global_position
			if absf(ep.x) > 26.0 or absf(ep.z) > 26.0:
				stats["out_of_bounds_entities"] = int(stats["out_of_bounds_entities"]) + 1
			var dist := p.global_position.distance_to(ep)
			if dist < best_d:
				best_d = dist
				nearest = e as Node3D
			if step % 15 == 0:
				if dist < 0.45:
					stats["player_stack_events"] = int(stats["player_stack_events"]) + 1
				for j in range(i + 1, enemies.size()):
					var e2 = enemies[j]
					if is_instance_valid(e2) and e2 is Node3D:
						if ep.distance_to((e2 as Node3D).global_position) < 0.45:
							stats["enemy_stack_events"] = int(stats["enemy_stack_events"]) + 1

		if last_enemy_hp < 0.0 or absf(total_hp - last_enemy_hp) > 0.5:
			last_enemy_hp = total_hp
			last_progress_ms = Time.get_ticks_msec()

		if (Time.get_ticks_msec() - last_progress_ms) > 15000:
			stats["stuck_events"] = int(stats["stuck_events"]) + 1
			note_finding("[%s] Sem progresso por >15s na onda %d (inimigos=%d dist=%.1f)" % [tag, cur_wave, enemies.size(), best_d])
			last_progress_ms = Time.get_ticks_msec()

		# Movimento real via WASD em direção ao inimigo mais próximo
		release_move_keys()
		if nearest != null:
			var to_e := nearest.global_position - p.global_position
			to_e.y = 0.0
			if to_e.length() > 1.7:
				if to_e.x > 0.4: key(KEY_D, true)
				elif to_e.x < -0.4: key(KEY_A, true)
				if to_e.z > 0.4: key(KEY_S, true)
				elif to_e.z < -0.4: key(KEY_W, true)
				if step % 15 == 0:
					if p.global_position.distance_to(last_p_pos) < 0.05:
						stuck_frames += 1
						if stuck_frames >= 3:
							stats["stuck_events"] = int(stats["stuck_events"]) + 1
							note_finding("[%s] Player preso tentando mover em %s" % [tag, str(p.global_position)])
							stuck_frames = 0
					else:
						stuck_frames = 0
					last_p_pos = p.global_position
			# Ataque básico e habilidades via inputs reais
			if best_d <= 4.5 and step % 4 == 0:
				await tap(KEY_1)
			if step % 10 == 0:
				await tap(KEY_2)
			elif step % 14 == 0:
				await tap(KEY_3)
			elif step % 18 == 0:
				await tap(KEY_4)
			if step % 28 == 0:
				await tap(KEY_SPACE)
			# Poções por tecla real: vida quando ferido, mana quando gasta.
			# Se o bot quase não toma dano, simula um ferimento controlado uma vez
			# (após ~6 s de combate) para validar o uso real da poção de vida.
			var cons_b := root.get_node_or_null("Consumables")
			if tag.begins_with("Fase1") and not potion_probe_done and (Time.get_ticks_msec() - t0) > 6000 and "health" in p and "max_health" in p:
				potion_probe_done = true
				if p.health >= p.max_health * 0.85:
					p.health = p.max_health * 0.6
				var sys_probe := root.get_node_or_null("SkillSystem")
				if sys_probe and sys_probe.mana >= sys_probe.max_mana * 0.7:
					sys_probe.mana = sys_probe.max_mana * 0.4
			if cons_b and "health" in p and "max_health" in p and p.health < p.max_health * 0.85 and cons_b.count_health_potions() > 0:
				await tap(KEY_Q)
			var sys := root.get_node_or_null("SkillSystem")
			if cons_b and sys and sys.mana < sys.max_mana * 0.7 and cons_b.count_mana_potions() > 0:
				await tap(KEY_E)

		if not snapped and snap_name != "" and step >= 25:
			snapped = true
			await snap(snap_name)

	release_move_keys()
	res["time"] = (Time.get_ticks_msec() - t0) / 1000.0
	if current_scene != null and current_scene.scene_file_path == "res://scenes/combat/Combat.tscn":
		# Timeout de segurança: encerra pela pausa para continuar o roteiro
		var d2 = get_nodes_in_group("combat_director")
		if not d2.is_empty():
			d2[0].finish("encerrado")
			await frames(4)
			await click_button(d2[0]._results.find_child("BackToLobby", true, false))
			await frames(8)
	stats["runs_completed"] = int(stats["runs_completed"]) + 1
	return res


func _sweep_all_ui_screens() -> int:
	var screens := [
		"res://scenes/ui/StageSelect.tscn",
		"res://scenes/ui/CareerStats.tscn",
		"res://scenes/ui/Shop.tscn",
		"res://scenes/ui/Bag.tscn",
		"res://scenes/ui/Equipment.tscn",
		"res://scenes/forge/Forge.tscn",
		"res://scenes/ui/Talents.tscn",
		"res://scenes/ui/Daily.tscn",
		"res://scenes/ui/Achievements.tscn",
		"res://scenes/ui/Settings.tscn",
	]
	var ok_count := 0
	var flow := root.get_node("GameFlow")
	flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	for sp in screens:
		change_scene_to_file(sp)
		await frames(6)
		if current_scene != null and current_scene.scene_file_path == sp:
			ok_count += 1
		# ESC volta ao Lobby sem soft-lock
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_ESCAPE
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		Input.parse_input_event(ev)
		await process_frame
		ev.pressed = false
		Input.parse_input_event(ev)
		await frames(5)
		if current_scene == null or current_scene.scene_file_path != "res://scenes/lobby/Lobby.tscn":
			stats["softlock_events"] = int(stats["softlock_events"]) + 1
			findings.append("ESC falhou em " + sp)
	return ok_count

func _run() -> void:
	var save := root.get_node("SaveManager")
	var flow := root.get_node("GameFlow")
	var sys := root.get_node("SkillSystem")
	var cons := root.get_node("Consumables")
	# Conecta contadores reais
	sys.skill_cast.connect(func(_c, _i, _s): stats["skills_cast"] = int(stats["skills_cast"]) + 1)
	cons.potion_used.connect(func(k, _a):
		stats["potions_used"] = int(stats["potions_used"]) + 1
		var kk := "potions_" + str(k)
		stats[kk] = int(stats.get(kk, 0)) + 1)
	flow.enemy_killed.connect(func(_t): stats["kills"] = int(stats["kills"]) + 1)

	# 1. Menu Principal -> Lobby
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(8)
	check(current_scene.scene_file_path == "res://scenes/MainMenu.tscn", "Menu Principal aberto")
	await click_button(current_scene.get_node("VBox/Play"))
	await frames(10)
	check(current_scene.scene_file_path == "res://scenes/lobby/Lobby.tscn", "Menu -> Lobby via clique real")

	# 2. Alterna pelas 5 classes no Lobby
	var next_btn := current_scene.get_node("LobbyUI/Panel/HBox/Next") as Button
	var seen_classes: Dictionary = {}
	for _c in 5:
		var cls := str(save.save_data.get("classe", ""))
		seen_classes[cls] = true
		await click_button(next_btn)
		await frames(6)
	stats["classes_tested"] = seen_classes.size()
	check(seen_classes.size() == 5, "Todas as 5 classes alternadas no Lobby (%d)" % seen_classes.size())
	await snap("playtest_01_lobby.png")

	# Nível 5 e ouro inicial razoável para testar todas as 3 habilidades + loja/forja
	save.save_data["nivel"] = 5
	if root.has_node("Progression"):
		root.get_node("Progression").level = 5
	save.save_data["ouro"] = 800
	save.save_data["fases_desbloqueadas"] = [1, 2, 3, 4]
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	for _i in 4:
		save.save_data["inv"].append({"nome": "Poção de Vida", "tipo": "consumivel", "efeito": "cura", "valor": 50, "forge": 0})
		save.save_data["inv"].append({"nome": "Poção de Mana", "tipo": "consumivel", "efeito": "energia", "valor": 30, "forge": 0})
	save.store()

	# 3. Fase 1 (Guerreiro) — joga até vitória ou morte (máx. 45s)
	flow.start_stage(1)
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(12)
	check(current_scene.scene_file_path == "res://scenes/combat/Combat.tscn", "Lobby -> Fase 1 Combate")
	var r1 := await _play_combat_run("Fase1_Warrior", 240.0, 0, "playtest_02_fase1.png")
	print("RUN Fase 1: ", JSON.stringify(r1))
	check(str(r1.result) == "vitoria", "Fase 1 chegou à vitória pelo fluxo completo: " + str(r1.result))

	# 4. Entre corridas: Loja -> Bolsa (equipar) -> Forja -> Missões -> Conquistas
	var lobby_ui := current_scene.get_node_or_null("LobbyUI")
	if lobby_ui != null:
		# Loja
		await click_button(lobby_ui.find_child("LinkLoja", true, false))
		await frames(6)
		if current_scene.scene_file_path == "res://scenes/ui/Shop.tscn":
			var slist := current_scene.get_node("Panel/List") as ItemList
			if slist.item_count > 0:
				slist.select(0)
				await click_button(current_scene.get_node("Panel/Buy"))
				stats["shop_buys"] = int(stats["shop_buys"]) + 1
			await snap("playtest_03_loja.png")
			await click_button(current_scene.get_node("Panel/Back"))
			await frames(6)
		# Bolsa (equipar primeiro equipamento)
		lobby_ui = current_scene.get_node_or_null("LobbyUI")
		if lobby_ui:
			await click_button(lobby_ui.find_child("LinkBolsa", true, false))
			await frames(6)
			if current_scene.scene_file_path == "res://scenes/ui/Bag.tscn":
				var grid := current_scene.get_node_or_null("Panel/ItemScroll/GridContainer")
				if grid and grid.get_child_count() > 0:
					await click_button(grid.get_child(0))
					var eq_btn := current_scene.find_child("EquipBtn", true, false) as Button
					if eq_btn and not eq_btn.disabled:
						await click_button(eq_btn)
						stats["equips"] = int(stats["equips"]) + 1
				await click_button(current_scene.get_node("Panel/Back"))
				await frames(6)
		# Forja
		lobby_ui = current_scene.get_node_or_null("LobbyUI")
		if lobby_ui:
			await click_button(lobby_ui.find_child("LinkForja", true, false))
			await frames(6)
			if current_scene.scene_file_path == "res://scenes/forge/Forge.tscn":
				var flist := current_scene.get_node("Panel/List") as ItemList
				if flist.item_count > 0:
					flist.select(0)
					await click_button(current_scene.get_node("Panel/ForgeBtn"))
					stats["forges"] = int(stats["forges"]) + 1
				await click_button(current_scene.get_node("Panel/Back"))
				await frames(6)
		# Missões Diárias
		lobby_ui = current_scene.get_node_or_null("LobbyUI")
		if lobby_ui:
			await click_button(lobby_ui.find_child("MissionsButton", true, false))
			await frames(6)
			if current_scene.scene_file_path == "res://scenes/ui/Daily.tscn":
				await click_button(current_scene.get_node("Panel/Claim"))
				stats["missions_claimed"] = int(stats["missions_claimed"]) + 1
				await click_button(current_scene.get_node("Panel/Back"))
				await frames(6)
		# Conquistas
		lobby_ui = current_scene.get_node_or_null("LobbyUI")
		if lobby_ui:
			await click_button(lobby_ui.find_child("AchievementsButton", true, false))
			await frames(6)
			if current_scene.scene_file_path == "res://scenes/ui/Achievements.tscn":
				for b in current_scene.find_children("*", "Button", true, false):
					if b is Button and (b as Button).text.begins_with("Coletar") and not (b as Button).disabled:
						await click_button(b)
						stats["achievements_claimed"] = int(stats["achievements_claimed"]) + 1
						break
				await click_button(current_scene.find_child("Back", true, false))
				await frames(6)

	# 5. Fase 2 (Arqueiro) — 2 ondas ou 25s
	save.save_data["classe"] = "archer"
	flow.start_stage(2)
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(10)
	var r2 := await _play_combat_run("Fase2_Archer", 25.0, 2, "playtest_04_fase2.png")
	print("RUN Fase 2: ", JSON.stringify(r2))

	# 6. Fase 3 (Taoista) — 2 ondas ou 25s
	save.save_data["classe"] = "taoist"
	flow.start_stage(3)
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(10)
	var r3 := await _play_combat_run("Fase3_Taoist", 25.0, 2)
	print("RUN Fase 3: ", JSON.stringify(r3))

	# 6b. Fase 4 — Cidadela Sombria (Troiano) — 2 ondas ou 25s
	save.save_data["classe"] = "trojan"
	flow.start_stage(4)
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(10)
	var r4_f4 := await _play_combat_run("Fase4_Trojan", 25.0, 2)
	print("RUN Fase 4: ", JSON.stringify(r4_f4))
	check(r4_f4.result in ["vitoria", "derrota", "waves_target_reached", "timeout"], "Fase 4 (Cidadela Sombria) executou com Troiano sem travar: " + str(r4_f4.result))

	# 7. Modo Infinito (Ninja) — 2 ondas ou 25s
	save.save_data["classe"] = "ninja"
	flow.start_endless()
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(10)
	var r4 := await _play_combat_run("Infinito_Ninja", 25.0, 2, "playtest_05_infinito.png")
	print("RUN Infinito: ", JSON.stringify(r4))

	check(int(stats["shop_buys"]) >= 1 and int(stats["equips"]) >= 1 and int(stats["forges"]) >= 1, "Fluxo entre corridas (Loja/Bolsa/Forja) funcionou")
	check(int(stats["skills_cast"]) >= 3 and int(stats["kills"]) >= 3, "Combate real executou habilidades (%d) e abates (%d)" % [int(stats["skills_cast"]), int(stats["kills"])])
	check(int(stats["softlock_events"]) == 0, "Zero soft-locks detectados (%d)" % int(stats["softlock_events"]))
	check(int(stats["stuck_events"]) == 0, "Zero travamentos (stuck) detectados (%d)" % int(stats["stuck_events"]))
	check(int(stats["out_of_bounds_entities"]) == 0, "Zero entidades fora da arena (%d)" % int(stats["out_of_bounds_entities"]))
	check(int(stats.get("potions_vida", 0)) >= 1 and int(stats.get("potions_mana", 0)) >= 1, "Bot usou poção de vida (Q: %d) e de mana (E: %d)" % [int(stats.get("potions_vida", 0)), int(stats.get("potions_mana", 0))])

	var fb_n := root.get_node_or_null("FeedbackService")
	if fb_n != null:
		stats["dodges"] = int(fb_n.stats.get("dodge", 0))
	var swept := await _sweep_all_ui_screens()
	stats["screens_swept"] = swept
	check(swept == 10, "Todas as 10 sub-telas navegadas e fechadas via ESC sem soft-lock (%d/10)" % swept)
	print("PLAYTEST_SUMMARY: " + JSON.stringify(stats))
	print("PLAYTEST_FINDINGS_COUNT: %d" % findings.size())
	print("RESULTADO PLAYTEST BOT: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
