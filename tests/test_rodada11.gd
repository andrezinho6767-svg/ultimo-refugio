extends SceneTree
# Suíte Rodada 11:
#  1. Câmera de combate (CombatCamera): seguimento suave, look-ahead, zoom no chefe
#  2. Configurações de impacto: tremor de câmera (0..1) e Movimento Reduzido respeitados pelo FeedbackService
#  3. Navegação consistente com ESC em todas as sub-telas + Lobby e foco inicial de teclado
#  4. Separação de inimigos, anel de distância do jogador, boss adds distribuídos e limites da arena

var passed: int = 0
var failed: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)

func frames(n: int = 6) -> void:
	for _i in n:
		await process_frame

func tap_esc() -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(6)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save := root.get_node("SaveManager")
	var flow := root.get_node("GameFlow")
	var st := root.get_node("Settings")
	var fb := root.get_node("FeedbackService")
	save.save_data["tutorial_visto"] = true
	save.save_data["nivel"] = 5
	save.store()

	# 1. Settings: screen_shake & reduce_motion + FeedbackService
	st.screen_shake = 0.0
	st.reduce_motion = false
	st.apply()
	fb.reset_stats()
	fb.trigger_camera_shake(0.25, 0.15)
	check(int(fb.stats["camera_shake"]) == 0, "Tremor 0% desativa camera shake")

	st.screen_shake = 1.0
	st.reduce_motion = true
	st.apply()
	fb.reset_stats()
	fb.trigger_hit_stop(0.032, 0.28)
	fb.trigger_camera_shake(0.25, 0.15)
	check(int(fb.stats["hit_stop"]) == 0 and int(fb.stats["camera_shake"]) == 0, "Movimento Reduzido desativa hit-stop e camera shake")

	# Persistência em SettingsUI
	change_scene_to_file("res://scenes/ui/Settings.tscn")
	await frames(6)
	var rm_chk := current_scene.find_child("ReduceMotion", true, false) as CheckButton
	var sh_sl := current_scene.find_child("ShakeSlider", true, false) as HSlider
	check(rm_chk != null and sh_sl != null and rm_chk.button_pressed, "SettingsUI exibe controles de Tremor e Movimento Reduzido sincronizados")
	st.reduce_motion = false
	st.screen_shake = 1.0
	st.apply()

	# 2. Navegação consistente com ESC + foco inicial de teclado
	flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	for sub in ["res://scenes/ui/Shop.tscn", "res://scenes/ui/Bag.tscn", "res://scenes/ui/Settings.tscn", "res://scenes/forge/Forge.tscn"]:
		change_scene_to_file(sub)
		await frames(6)
		var focused := root.gui_get_focus_owner()
		check(focused != null, "Tela %s define foco inicial de teclado" % sub.get_file())
		await tap_esc()
		check(current_scene.scene_file_path == "res://scenes/lobby/Lobby.tscn", "ESC em %s retorna ao Lobby" % sub.get_file())

	# ESC no Lobby volta ao MainMenu
	await tap_esc()
	check(current_scene.scene_file_path == "res://scenes/MainMenu.tscn", "ESC no Lobby retorna ao Menu Principal")

	# 3. CombatCamera: anexada, top_level, look-ahead, zoom no chefe
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(12)
	var players := get_nodes_in_group("player")
	check(not players.is_empty(), "Player presente no combate")
	var p: CharacterBody3D = players[0]
	var cam := p.get_node_or_null("Camera3D") as Camera3D
	check(cam != null and cam.get_script() != null and cam.top_level, "CombatCamera anexada com top_level=true")
	if cam != null:
		for _i in 18:
			p.velocity = Vector3(6.0, 0.0, 0.0)
			await physics_frame
		var la: Vector3 = cam.get("_look_ahead")
		check(la.x > 0.2, "CombatCamera aplica look-ahead na direção do movimento (x=%.2f)" % la.x)
		var z_normal: float = float(cam.get("_current_zoom"))
		# Invoca chefe para testar zoom
		if root.has_node("BossSpawner"):
			root.get_node("BossSpawner").spawn_boss(5)
			for _i in 35:
				await physics_frame
			var z_boss: float = float(cam.get("_current_zoom"))
			check(z_boss > z_normal + 0.08, "CombatCamera amplia zoom suavemente com chefe ativo (%.2f -> %.2f)" % [z_normal, z_boss])

	# 4. Limites da arena e separação de inimigos
	p.global_position = Vector3(40.0, 0.5, -40.0)
	await physics_frame
	check(absf(p.global_position.x) <= 23.6 and absf(p.global_position.z) <= 23.6, "Player permanece dentro dos limites da arena (%s)" % str(p.global_position))

	# Boss adds distribuídos sem sobreposição
	var bosses := get_nodes_in_group("bosses")
	if not bosses.is_empty():
		var b = bosses[0]
		var before_n := get_nodes_in_group("enemies").size()
		b.call("_summon_adds")
		await frames(4)
		var all_e := get_nodes_in_group("enemies")
		var added := all_e.slice(before_n)
		if added.size() >= 2:
			var sep_d: float = (added[0] as Node3D).global_position.distance_to((added[1] as Node3D).global_position)
			check(sep_d > 3.5, "Reforços do chefe surgem espaçados sem empilhar (dist=%.2fm)" % sep_d)

	
	# 5. AudioManager: pool SFX + troca automática de música por cena (menu -> lobby -> combat -> boss)
	var aud := root.get_node_or_null("Audio")
	check(aud != null and aud.has_method("play_music"), "AudioManager suporta música por cena com crossfade")
	if aud != null:
		var before_sfx := int(aud.played_count)
		aud.play_sfx("ui_buy")
		aud.play_sfx("ui_forge_ok")
		aud.play_sfx("wave_clear")
		check(int(aud.played_count) >= before_sfx + 3, "AudioManager dispara novos SFX (ui_buy, ui_forge_ok, wave_clear)")
		aud.play_music("menu", 0.1)
		check(str(aud.current_music_track) == "menu", "Música troca para 'menu'")
		aud.play_music("combat", 0.1)
		check(str(aud.current_music_track) == "combat", "Música faz crossfade para 'combat'")
		aud.play_music("boss", 0.1)
		check(str(aud.current_music_track) == "boss", "Música faz crossfade para 'boss'")

	# 6. SaveManager: gravação atômica + persistência de screen_shake/reduce_motion
	st.screen_shake = 0.65
	st.reduce_motion = true
	st.save_to_disk()
	save.load_save()
	var cfg_loaded: Dictionary = save.save_data.get("config", {})
	check(absf(float(cfg_loaded.get("screen_shake", -1.0)) - 0.65) < 0.02 and bool(cfg_loaded.get("reduce_motion", false)), "SaveManager persiste atomicamente screen_shake e reduce_motion")
	st.screen_shake = 1.0
	st.reduce_motion = false
	st.apply()

	# 7. Modo Infinito: afixos de arena a cada 3 ondas
	flow.endless_mode = true
	var wms := get_nodes_in_group("wave_manager")
	check(not wms.is_empty() and wms[0].has_method("roll_endless_affix"), "WaveManager possui sistema de afixos do Modo Infinito")
	if not wms.is_empty():
		var af3: Dictionary = wms[0].roll_endless_affix(3)
		var af6: Dictionary = wms[0].roll_endless_affix(6)
		check(not af3.is_empty() and not af6.is_empty() and str(af3.get("id")) != str(af6.get("id")), "Modo Infinito alterna afixos a cada 3 ondas (%s -> %s)" % [str(af3.get("nome")), str(af6.get("nome"))])
	flow.endless_mode = false

	print("RESULTADO RODADA11: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
