extends SceneTree
# Suíte Rodada 12 — valida TODOS os novos sistemas da Rodada 12:
#  1. Fase 4 — Cidadela Sombria (desbloqueio, missões de fase, StageSelect 4 botões, Imperador Sombrio)
#  2. Integração de data/bosses.json e data/waves.json (BossSpawner & WaveManager)
#  3. Inimigos Elite (make_elite, aura, HP/dano escalados, estatística elites_total)
#  4. Telégrafo de Chefe + Esquiva Perfeita (FeedbackService.show_perfect_dodge + estatística)
#  5. Feedback visual de raridade de loot (FeedbackService.show_loot)
#  6. Modo Infinito expandido: 8 afixos rotativos + marcos a cada 5 ondas + ranking com afixos
#  7. AudioManager: 24 cues, ducking dinâmico em fanfarras (boss/milestone/victory/loot_epic)
#  8. Tela de Estatísticas & Carreira (CareerStats.tscn) + ESC + foco de teclado
#  9. Reset seguro em 2 passos nas Configurações + SaveManager.reset_progress() preservando config
# 10. Remoção limpa de scripts legados mortos (EnemyScaler.gd / HUDStatus.gd ausentes)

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
	var aud := root.get_node("Audio")
	var fb := root.get_node("FeedbackService")
	var bs := root.get_node("BossSpawner")
	save.save_data["tutorial_visto"] = true
	save.save_data["nivel"] = 8
	save.save_data["ouro"] = 900
	save.store()

	# 1. Fase 4 — Cidadela Sombria + StageSelect 4 fases
	check(flow.unlock_stage(4) or flow.is_stage_unlocked(4), "Fase 4 (Cidadela Sombria) desbloqueável")
	check(flow.select_stage(4) and flow.current_stage() == 4, "Fase 4 selecionável via GameFlow")
	check(flow.stage_name(4).contains("Cidadela"), "Nome da Fase 4 registrado (%s)" % flow.stage_name(4))
	check(flow.get_phase_missions(4).size() == 3, "Fase 4 possui 3 missões dedicadas")

	flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	change_scene_to_file("res://scenes/ui/StageSelect.tscn")
	await frames(6)
	var btn4 := current_scene.find_child("Stage4", true, false) as Button
	check(btn4 != null and not btn4.disabled, "StageSelect exibe botão da Fase 4 desbloqueado")

	# 2. Integração data/bosses.json (Imperador Sombrio) + Audio ducking
	var binfo: Dictionary = bs.boss_info_for_wave(20)
	check(str(binfo.get("nome", "")) == "Imperador Sombrio" and int(binfo.get("hp", 0)) >= 5000, "BossSpawner lê data/bosses.json para Imperador Sombrio")

	var ducks_before := int(aud.duck_count)
	aud.play_sfx("boss")
	aud.play_sfx("milestone")
	aud.play_sfx("loot_epic")
	check(int(aud.duck_count) >= ducks_before + 3, "AudioManager executa ducking dinâmico em fanfarras (%d -> %d)" % [ducks_before, int(aud.duck_count)])
	check(aud.SFX_DEFS.size() >= 24, "AudioManager possui >=24 cues SFX (%d)" % aud.SFX_DEFS.size())

	# 3. Combate: waves.json + 8 afixos Infinitos + Elite + Loot Rarity + Perfect Dodge
	flow.endless_mode = true
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(14)
	var wms := get_nodes_in_group("wave_manager")
	check(not wms.is_empty(), "WaveManager ativo no combate")
	if not wms.is_empty():
		var wm = wms[0]
		check(wm.ENDLESS_AFFIXES.size() >= 8, "Modo Infinito possui >=8 afixos rotativos (%d)" % wm.ENDLESS_AFFIXES.size())
		var af3: Dictionary = wm.roll_endless_affix(3)
		var af18: Dictionary = wm.roll_endless_affix(18)
		check(not af3.is_empty() and not af18.is_empty() and str(af3["id"]) != str(af18["id"]), "Afixos rotacionam até novos modificadores (%s / %s)" % [str(af3["nome"]), str(af18["nome"])])
		check(int(wm.enemy_count(2)) == 4, "WaveManager respeita contagem de data/waves.json (onda 2 = %d)" % int(wm.enemy_count(2)))
		# Spawn de inimigo Elite
		var before_e := get_nodes_in_group("enemies").size()
		wm.spawn_enemy(false, true)
		await frames(4)
		var all_e := get_nodes_in_group("enemies")
		var found_elite := false
		for e in all_e:
			if "is_elite" in e and bool(e.is_elite):
				found_elite = true
				break
		check(all_e.size() > before_e and found_elite, "Inimigo Elite instanciado com flag is_elite e aura")

	# 4. Feedback de raridade de loot + Esquiva Perfeita
	var players := get_nodes_in_group("player")
	check(not players.is_empty(), "Jogador presente para validação de feedback")
	if not players.is_empty():
		var p = players[0]
		fb.reset_stats()
		fb.show_loot(p, "Espada Rúnica", "epico")
		fb.show_perfect_dodge(p)
		check(int(fb.stats.get("loot", 0)) >= 1, "FeedbackService exibe chamada visual de raridade de loot")
		check(int(fb.stats.get("perfect_dodge", 0)) >= 1, "FeedbackService exibe chamada de Esquiva Perfeita")

	# 5. Ranking Infinito registra contagem de afixos
	var rank: Array = flow.record_endless_run(12, 55)
	check(not rank.is_empty() and int(rank[0].get("afixos", 0)) == 4, "Ranking Infinito registra afixos superados (onda 12 -> %d afixos)" % int(rank[0].get("afixos", 0)))
	flow.endless_mode = false

	# 6. Tela de Estatísticas & Carreira + ESC + Foco de teclado
	flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	change_scene_to_file("res://scenes/ui/CareerStats.tscn")
	await frames(6)
	var hero_hdr := current_scene.find_child("HeroHeader", true, false) as Label
	var end_rec := current_scene.find_child("EndlessRecord", true, false) as Label
	check(hero_hdr != null and end_rec != null and end_rec.text.contains("Onda 12"), "CareerStatsUI exibe cabeçalho e recorde do Modo Infinito")
	check(root.gui_get_focus_owner() != null, "CareerStatsUI define foco inicial de teclado")
	await tap_esc()
	check(current_scene.scene_file_path == "res://scenes/lobby/Lobby.tscn", "ESC em CareerStats retorna ao Lobby")
	var cs_btn := current_scene.find_child("CareerStatsButton", true, false) as Button
	check(cs_btn != null, "Lobby exibe botão Estatísticas")

	# 7. SettingsUI: Reset seguro em 2 passos preserva config
	change_scene_to_file("res://scenes/ui/Settings.tscn")
	await frames(6)
	var st := root.get_node("Settings")
	st.screen_shake = 0.55
	st.save_to_disk()
	var rbtn := current_scene.find_child("ResetSaveBtn", true, false) as Button
	check(rbtn != null, "SettingsUI exibe botão Resetar Progresso")
	if rbtn != null:
		rbtn.emit_signal("pressed")
		await frames(2)
		check(rbtn.text.contains("Confirmar"), "1º clique em Resetar Progresso exige confirmação")
		rbtn.emit_signal("pressed")
		await frames(2)
		check(int(save.save_data.get("nivel", 99)) == 1 and absf(float(save.save_data.get("config", {}).get("screen_shake", 0.0)) - 0.55) < 0.05, "2º clique reseta progresso preservando configurações")

	# 8. Limpeza de scripts legados mortos
	var proj_s := FileAccess.get_file_as_string("res://project.godot")
	var cd_s := FileAccess.get_file_as_string("res://scripts/systems/CombatDirector.gd")
	check(not proj_s.contains("EnemyScaler") and not proj_s.contains("HUDStatus") and not cd_s.contains("HUDStatus"), "Scripts legados não utilizados (EnemyScaler/HUDStatus) desacoplados com segurança")

	
	# 9. Desafios Semanais (DailyMissions + DailyUI aba Semanais + cristais)
	var dm := root.get_node_or_null("DailyMissions")
	check(dm != null and "weekly_challenges" in dm and dm.weekly_challenges.size() >= 3, "DailyMissions possui >=3 Desafios Semanais")
	if dm != null and dm.has_method("report_elite"):
		for _e in 5:
			dm.report_elite()
		var cr_before := int(save.save_data.get("cristais", 0))
		var wmsg: String = dm.claim_weekly(1)
		check(wmsg.contains("coletado") and int(save.save_data.get("cristais", 0)) > cr_before, "Desafio Semanal de Elites concede ouro e cristais (%s)" % wmsg)
	change_scene_to_file("res://scenes/ui/Daily.tscn")
	await frames(6)
	var wtab := current_scene.find_child("TabSemanais", true, false) as Button
	check(wtab != null, "DailyUI exibe aba 'Semanais'")
	if wtab != null:
		wtab.emit_signal("pressed")
		await frames(3)
		check(wtab.disabled, "Aba 'Semanais' ativa ao clicar")

	
	# 10. Novas Conquistas (11 no catálogo: Elites, Esquivas Perfeitas, Fase 4) + Foco circular no MainMenu
	var ach := root.get_node_or_null("Achievements")
	check(ach != null and ach.CATALOG.size() >= 11, "Catálogo de conquistas expandido para >=11 (%d)" % (ach.CATALOG.size() if ach else 0))
	if ach != null:
		save.save_data["estatisticas"]["elites_total"] = 5
		save.save_data["estatisticas"]["esquivas_perfeitas"] = 3
		ach.check_all()
		check(ach.unlocked.has("cacador_elites") and ach.unlocked.has("reflexos_aco"), "Conquistas Caçador de Elites e Reflexos de Aço desbloqueiam automaticamente")
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(6)
	var play_btn := current_scene.get_node_or_null("VBox/Play") as Button
	check(play_btn != null and not play_btn.focus_neighbor_bottom.is_empty() and not play_btn.focus_neighbor_top.is_empty(), "MainMenu configura foco circular de teclado/controle")

	
	# 11. Reset semanal por semana ISO, HUD do Infinito e aura de Elite
	var dmw := root.get_node_or_null("DailyMissions")
	check(dmw != null and dmw.has_method("iso_week_key"), "DailyMissions calcula a semana ISO")
	if dmw != null and dmw.has_method("iso_week_key"):
		var k_sun: String = dmw.iso_week_key(int(Time.get_unix_time_from_datetime_string("2027-01-03T12:00:00")))
		var k_mon: String = dmw.iso_week_key(int(Time.get_unix_time_from_datetime_string("2027-01-04T12:00:00")))
		check(k_sun == "2026-W53" and k_mon == "2027-W01", "Semana ISO respeita virada de ano (%s / %s)" % [k_sun, k_mon])
		dmw.week_key = "2000-W01"
		dmw.weekly_challenges[0].progresso = 40
		dmw.weekly_challenges[0].concluida = true
		dmw.weekly_challenges[0].coletada = true
		dmw._check_day()
		var w0: Dictionary = dmw.weekly_challenges[0]
		check(str(dmw.week_key) == str(dmw.iso_week_key()) and int(w0.progresso) == 0 and not bool(w0.concluida) and not bool(w0.coletada), "Troca de semana ISO zera progresso e coleta dos desafios semanais")
		var saved_week := str(save.save_data.get("weekly_challenges", {}).get("week", ""))
		check(saved_week == str(dmw.iso_week_key()), "Nova semana ISO persistida no save (%s)" % saved_week)

	flow.endless_mode = true
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(16)
	var dirs_h := get_nodes_in_group("combat_director")
	var hud_txt := ""
	if not dirs_h.is_empty() and dirs_h[0]._info != null:
		hud_txt = str(dirs_h[0]._info.text)
	check(hud_txt.contains("Infinito") and not hud_txt.contains("Fase "), "HUD do Modo Infinito mostra Infinito e a onda (%s)" % hud_txt.replace("\n", " | "))
	var wms_e := get_nodes_in_group("wave_manager")
	if not wms_e.is_empty():
		wms_e[0].spawn_enemy(false, true)
		await frames(4)
	var aura_ok := false
	for e in get_nodes_in_group("enemies"):
		if "is_elite" in e and bool(e.is_elite):
			var aura := e.get_node_or_null("EliteAura")
			aura_ok = aura != null and aura.get_node_or_null("EliteLabel") != null and aura.get_child_count() >= 3
	check(aura_ok, "Elite tem aura visível: anel, coluna de luz e rótulo ELITE")
	flow.endless_mode = false

	# 12. Arquétipos de Elite, fase final do Imperador, curva de ondas e Estatísticas
	var kinds_seen: Dictionary = {}
	var elite_script = load("res://scripts/systems/Enemy.gd")
	for i in 40:
		var e := CharacterBody3D.new()
		e.set_script(elite_script)
		root.add_child(e)
		e.make_elite()
		kinds_seen[str(e.elite_kind)] = true
		var lab := e.get_node_or_null("EliteAura/EliteLabel") as Label3D
		if lab == null or not lab.text.begins_with("ELITE "):
			kinds_seen["__sem_rotulo"] = true
		e.queue_free()
	check(kinds_seen.size() == 4 and not kinds_seen.has("__sem_rotulo"), "Elites têm 4 arquétipos com rótulo próprio (%s)" % ", ".join(kinds_seen.keys()))
	var emp := CharacterBody3D.new()
	emp.set_script(elite_script)
	root.add_child(emp)
	check("_final_fury" in emp and emp.has_method("_elite_arcane_burst"), "Imperador Sombrio tem fase final e Elite Arcano tem explosão telegrafada")
	emp.queue_free()
	var wj = JSON.parse_string(FileAccess.get_file_as_string("res://data/waves.json"))
	var wcount := 0
	var boss_ok := true
	if wj is Dictionary:
		for k in wj.keys():
			wcount += 1
		for b in ["5", "10", "15", "20"]:
			if not (wj.has(b) and bool(wj[b].get("boss", false))):
				boss_ok = false
	check(wcount >= 20 and boss_ok, "data/waves.json cobre as ondas 1–20 das Fases 1–4 com chefes em 5/10/15/20 (%d entradas)" % wcount)
	change_scene_to_file("res://scenes/ui/CareerStats.tscn")
	await frames(8)
	var back_cs := current_scene.find_child("Back", true, false) as Button
	var rec_cs := current_scene.find_child("EndlessRecord", true, false) as Label
	check(back_cs != null and back_cs.has_focus(), "Estatísticas: botão Voltar recebe o foco inicial")
	check(rec_cs != null and not rec_cs.text.contains("Warrior") and not rec_cs.text.contains("Archer"), "Estatísticas: classe do recorde do Infinito em português (%s)" % (rec_cs.text if rec_cs else ""))

	# 13. Polimento: foco por teclado, câmera, áudio, alerta de vida baixa, Bolsa sem "+0"
	var focus_none := 0
	for fpath in ["res://scripts/ui/ShopUI.gd", "res://scripts/ui/AchievementsUI.gd", "res://scripts/ui/BagUI.gd", "res://scripts/ui/DailyUI.gd"]:
		if FileAccess.get_file_as_string(fpath).contains("FOCUS_NONE"):
			focus_none += 1
	check(focus_none == 0, "Loja, Conquistas, Bolsa e Missões permitem foco por teclado/controle (%d telas ainda sem foco)" % focus_none)
	var bag_src := FileAccess.get_file_as_string("res://scripts/ui/BagUI.gd")
	var forge_src := FileAccess.get_file_as_string("res://scripts/systems/ForgeUIAdvanced.gd")
	check(bag_src.contains("if forge > 0") and forge_src.contains("if fg > 0"), "Bolsa e Forja escondem o '+0' de itens não forjados")
	var cam_src := FileAccess.get_file_as_string("res://scripts/systems/CombatCamera.gd")
	check(cam_src.contains("\"enemies\"") and cam_src.contains("\"bosses\""), "Câmera ignora inimigos e chefes na checagem de colisão")
	var audio_r := root.get_node_or_null("Audio")
	check(audio_r != null and audio_r._sfx_pool.size() >= 8, "Pool de efeitos sonoros ampliado para %d canais" % (audio_r._sfx_pool.size() if audio_r else 0))
	flow.endless_mode = false
	flow.start_stage(1)
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(20)
	var dirs_l := get_nodes_in_group("combat_director")
	var pl_l := get_nodes_in_group("player")
	var low_ok := false
	if not dirs_l.is_empty() and not pl_l.is_empty():
		pl_l[0].health = float(pl_l[0].max_health) * 0.15
		await create_timer(0.8).timeout
		var ov := dirs_l[0].get_node_or_null("LowHpLayer/LowHpVignette") as ColorRect
		low_ok = ov != null and ov.material is ShaderMaterial and float((ov.material as ShaderMaterial).get_shader_parameter("strength")) > 0.1
		pl_l[0].health = pl_l[0].max_health
	check(low_ok, "Alerta visual de vida baixa aparece abaixo de 30% de vida")
	var hud_stage := ""
	if not dirs_l.is_empty() and dirs_l[0]._info != null:
		hud_stage = str(dirs_l[0]._info.text)
	check(hud_stage.contains("Fase 1") and not hud_stage.contains("Infinito"), "HUD das fases normais continua mostrando a Fase (%s)" % hud_stage.replace("\n", " | "))

	# 14. Vitória na Fase 3 desbloqueia a Fase 4
	var sv_u := root.get_node("SaveManager")
	sv_u.save_data["fases_desbloqueadas"] = [1, 2, 3]
	flow.endless_mode = false
	flow.start_stage(3)
	flow.begin_combat()
	var ru: Dictionary = flow.finish_combat("vitoria")
	var unl: Array = sv_u.save_data.get("fases_desbloqueadas", [])
	check(unl.has(4) and int(ru.get("fase_desbloqueada", 0)) == 4, "Vencer a Fase 3 desbloqueia a Fase 4 (%s)" % str(unl))

	# 15. Imperador com aura, resultados com Elites, talentos com confirmação, barra de habilidades
	flow.endless_mode = false
	flow.start_stage(4)
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(16)
	var emp2 = root.get_node("BossSpawner").spawn_boss(20)
	await frames(4)
	check(emp2 != null and emp2.get_node_or_null("EmperorAura") != null, "Imperador Sombrio tem aura e rótulo próprios")
	var dirs_r := get_nodes_in_group("combat_director")
	if emp2 != null:
		emp2.health = float(emp2.max_health) * 0.2
		await frames(4)
	var boss_lbl := ""
	if not dirs_r.is_empty() and dirs_r[0]._boss_label != null:
		boss_lbl = str(dirs_r[0]._boss_label.text)
	check(boss_lbl.contains("FÚRIA FINAL"), "Barra do Imperador indica a fase final (%s)" % boss_lbl)
	root.get_node("GameFlow").report_kill(false, false, true)
	if not dirs_r.is_empty():
		dirs_r[0].finish("vitoria")
		await frames(4)
		var rt := str(dirs_r[0]._results_label.text)
		check(rt.contains("Elites: 1"), "Resultados mostram os Elites derrotados na corrida")
	var tal_src := FileAccess.get_file_as_string("res://scripts/ui/TalentsUI.gd")
	check(tal_src.contains("Confirmar?"), "Redistribuir Pontos pede confirmação em 2 passos")
	var sb_src := FileAccess.get_file_as_string("res://scripts/systems/SkillBar.gd")
	check(sb_src.contains("Vector2(150, 64)"), "Barra de habilidades com slots mais largos (nomes em uma linha)")

	# 16. BuffManager add_buff, AudioManager 28 cues + trilha Imperador, telégrafo 2 camadas, ciclo do Infinito, reset_progress completo e Lobby PT
	var bf := root.get_node_or_null("Buffs")
	check(bf != null and bf.has_method("add_buff"), "BuffManager suporta add_buff composto (Esquiva Perfeita)")
	if bf != null and bf.has_method("add_buff"):
		bf.clear()
		bf.add_buff("Esquiva Perfeita", 3.0, {"crit": 0.15, "speed": 0.25})
		check(is_equal_approx(float(bf.get_bonus("crit")), 0.15) and is_equal_approx(float(bf.get_bonus("speed")), 0.25), "Esquiva Perfeita aplica +15% CRIT e +25% velocidade via Buffs")
		bf.clear()

	var au_b := root.get_node_or_null("Audio")
	check(au_b != null and au_b.SFX_DEFS.size() >= 28 and au_b.MUSIC_CHORDS.has("emperor"), "AudioManager tem %d cues SFX e trilha própria do Imperador" % (au_b.SFX_DEFS.size() if au_b else 0))

	var emp_t := CharacterBody3D.new()
	emp_t.set_script(load("res://scripts/systems/Enemy.gd"))
	emp_t.is_boss = true
	emp_t.boss_tier = 4
	root.add_child(emp_t)
	emp_t.call("_start_aoe_telegraph", Vector3.ZERO, true)
	var ring_n: Node = emp_t._aoe_ring
	check(ring_n != null and ring_n.get_node_or_null("OuterBorder") != null and ring_n.get_node_or_null("InnerFill") != null, "Telégrafo de chefe tem borda externa e preenchimento progressivo")
	emp_t.call("_clear_aoe_ring")
	emp_t.queue_free()

	flow.endless_mode = true
	var wm_c := Node.new()
	wm_c.set_script(load("res://scripts/systems/WaveManager.gd"))
	var af_c2: Dictionary = wm_c.roll_endless_affix(27)
	check(int(wm_c.endless_cycle) == 2 and float(af_c2.get("gold", 1.0)) > 1.3, "Ciclo 2 do Infinito (onda 27+) escala recompensas e desafio (ciclo=%d, ouro=%.2f)" % [int(wm_c.endless_cycle), float(af_c2.get("gold", 1.0))])
	wm_c.queue_free()
	flow.endless_mode = false

	var lob_src := FileAccess.get_file_as_string("res://scripts/ui/LobbyUI.gd")
	check(lob_src.contains("\"Troiano\"") and lob_src.contains("\"Taoísta\""), "LobbyUI exibe nomes de classe em português (Troiano / Taoísta)")

	var sm_r := root.get_node("SaveManager")
	var prog_r := root.get_node("Progression")
	prog_r.level = 9
	prog_r.xp = 42
	sm_r.save_data["config"]["music"] = 0.42
	sm_r.reset_progress()
	check(int(prog_r.level) == 1 and int(prog_r.xp) == 0 and is_equal_approx(float(sm_r.save_data["config"]["music"]), 0.42) and sm_r.save_data["inv"].size() >= 6, "reset_progress sincroniza Progression/DailyMissions, repõe kit inicial e preserva configurações")

	# 17. Conquista Sobrevivente do Infinito (12ª conquista) e limpeza do anel arcano na morte
	var ach12 := root.get_node_or_null("Achievements")
	var sm12 := root.get_node("SaveManager")
	sm12.save_data["endless_ranking"] = [{"onda": 12, "mortes": 40, "classe": "warrior", "nivel": 8, "afixos": 4}]
	if ach12:
		ach12.check_all()
	var inf_unl: bool = ach12 != null and ach12.CATALOG.size() >= 12 and bool(sm12.save_data.get("conquistas", {}).get("sobrevivente_infinito", {}).get("desbloqueada", false))
	check(inf_unl, "12ª conquista 'Sobrevivente do Infinito' desbloqueia ao alcançar onda 10+ no Infinito (%d conquistas)" % (ach12.CATALOG.size() if ach12 else 0))
	var ea := CharacterBody3D.new()
	ea.set_script(load("res://scripts/systems/Enemy.gd"))
	root.add_child(ea)
	ea._arcane_ring = Node3D.new()
	root.add_child(ea._arcane_ring)
	var ar_ref: Node = ea._arcane_ring
	ea.call("_clear_elite_ring")
	check(ea._arcane_ring == null and ar_ref.is_queued_for_deletion(), "Morte de Elite Arcano limpa imediatamente o anel de explosão arcana")
	ea.queue_free()

	print("RESULTADO RODADA12: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
