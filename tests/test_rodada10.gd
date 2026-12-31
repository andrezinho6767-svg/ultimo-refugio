extends SceneTree
# Suíte Rodada 10:
#  1. Formatação numérica (NumberFormat + auditoria sem ".0" em todas as telas)
#  2. Refinamento de animações (crossfade por par, stride real, hit não interrompe ataque, slerp, lobby)
#  3. FeedbackService unificado (pool, anti-sobreposição, todos tipos de evento, hit-stop, shake, flash/dissolve)
#  4. Fila de popups sem sobreposição (onda + level up + conquista)
#  5. Estabilidade / vazamento de nós órfãos em trocas repetidas de cena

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

func _initialize() -> void:
	call_deferred("_run")

func _audit_no_dot_zero(tag: String) -> Array[String]:
	var bad: Array[String] = []
	if current_scene == null:
		return bad
	var stack: Array[Node] = [current_scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control and n.visible and n.is_visible_in_tree():
			if n is Label or n is Button:
				var txt := str(n.get("text"))
				if NumberFormat.has_trailing_dot_zero(txt):
					bad.append("%s:%s='%s'" % [tag, n.name, txt.replace("\n", " ")])
		for c in n.get_children():
			stack.append(c)
	return bad

func _run() -> void:
	var save := root.get_node("SaveManager")
	save.save_data["tutorial_visto"] = true
	save.save_data["nivel"] = 5
	save.save_data["ouro"] = 900
	save.store()

	# ======================================================== 1. NumberFormat
	check(NumberFormat.fmt_int(18.0) == "18" and NumberFormat.fmt_int(18.6) == "19", "NumberFormat.fmt_int formata inteiros sem .0")
	check(NumberFormat.fmt_hp(100.0, 120.0) == "100/120", "NumberFormat.fmt_hp formata vida/mana sem .0")
	check(NumberFormat.fmt_pct(0.154) == "15%", "NumberFormat.fmt_pct formata porcentagem inteira")
	check(NumberFormat.fmt_cooldown(6.0) == "6s" and NumberFormat.fmt_cooldown(4.4) == "4.4s" and NumberFormat.fmt_cooldown(12.3) == "13s", "NumberFormat.fmt_cooldown (<10s sem .0, >=10s inteiro)")
	check(NumberFormat.fmt_mult(1.0) == "x1" and NumberFormat.fmt_mult(1.10) == "x1.1" and NumberFormat.fmt_mult(1.25) == "x1.25" and NumberFormat.fmt_mult(2.0) == "x2", "NumberFormat.fmt_mult sem zeros finais")
	check(NumberFormat.has_trailing_dot_zero("6.0s") and NumberFormat.has_trailing_dot_zero("x1.00") and not NumberFormat.has_trailing_dot_zero("4.4s") and not NumberFormat.has_trailing_dot_zero("x1.1"), "NumberFormat.has_trailing_dot_zero detecta .0 corretamente")

	# Auditoria sem ".0" nas telas principais
	var ui_scenes := [
		"res://scenes/MainMenu.tscn",
		"res://scenes/lobby/Lobby.tscn",
		"res://scenes/ui/StageSelect.tscn",
		"res://scenes/ui/Shop.tscn",
		"res://scenes/forge/Forge.tscn",
		"res://scenes/ui/Bag.tscn",
		"res://scenes/ui/Equipment.tscn",
		"res://scenes/ui/Daily.tscn",
		"res://scenes/ui/Achievements.tscn",
		"res://scenes/ui/Talents.tscn",
		"res://scenes/ui/Settings.tscn",
	]
	var dot_zero_hits: Array[String] = []
	for sp in ui_scenes:
		change_scene_to_file(sp)
		await frames(6)
		dot_zero_hits.append_array(_audit_no_dot_zero(sp.get_file()))
	check(dot_zero_hits.is_empty(), "Nenhuma tela de UI exibe '.0' (%s)" % str(dot_zero_hits))

	# ======================================================== 2. Lobby polish & troca de classe
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await frames(10)
	var hero := current_scene.get_node_or_null("Hero")
	check(hero != null, "Herói presente no pedestal do Lobby")
	if hero != null:
		hero.set_classe("mage" if false else "taoist")
		await frames(6)
		hero.set_classe("warrior")
		await frames(6)
		var skins := 0
		for c in hero.get_children():
			if c.name == "VisualCharacterSkin":
				skins += 1
		check(skins == 1, "Troca de classe no Lobby mantém exatamente 1 skin ativa (%d)" % skins)

	# ======================================================== 3. Combate: animações, stride, hit durante ataque, slerp
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(12)
	var players := get_nodes_in_group("player")
	check(not players.is_empty(), "Player presente no combate")
	var p: Node3D = players[0]
	var p_skin := p.get_node_or_null("VisualCharacterSkin")
	check(p_skin != null, "Player possui VisualCharacterSkin")
	if p_skin != null:
		var b_iw: float = p_skin.call("_blend_for", "idle", "walk")
		var b_wr: float = p_skin.call("_blend_for", "walk", "run")
		var b_ai: float = p_skin.call("_blend_for", "attack", "idle")
		check(b_iw >= 0.18 and b_wr >= 0.15 and b_ai >= 0.14, "Crossfades afinados por par (iw=%.2f wr=%.2f ai=%.2f)" % [b_iw, b_wr, b_ai])
		var sc_walk: float = p_skin.call("compute_locomotion_speed_scale", 1.8, "Walking_A")
		var sc_run: float = p_skin.call("compute_locomotion_speed_scale", 5.2, "Running_A")
		check(sc_walk > 1.2 and sc_run > 1.7 and sc_run > sc_walk, "Stride real ajustado ao modelo (walk=%.2f run=%.2f)" % [sc_walk, sc_run])
		# Hit durante ataque não interrompe/reseta o ataque
		p_skin.call("play_attack_swing")
		await frames(2)
		p_skin.call("play_hit")
		check(String(p_skin.get("current_state")) == "attack" and float(p_skin.get("_hit_recoil_tilt")) > 0.0, "Hit durante ataque usa recuo aditivo sem resetar ataque")

	# ======================================================== 4. FeedbackService unificado
	var fb := root.get_node_or_null("FeedbackService")
	check(fb != null, "Autoload FeedbackService ativo")
	if fb != null:
		fb.reset_stats()
		var enemies := get_nodes_in_group("enemies")
		if enemies.is_empty():
			var wm := get_nodes_in_group("wave_manager")
			if not wm.is_empty():
				wm[0].spawn_enemy(false)
				await frames(4)
				enemies = get_nodes_in_group("enemies")
		var target: Node3D = enemies[0] if not enemies.is_empty() else p
		var l1: Label3D = fb.spawn_floating(target, "25", Color.WHITE)
		var l2: Label3D = fb.spawn_floating(target, "30", Color.WHITE)
		var l3: Label3D = fb.spawn_floating(target, "35", Color.WHITE)
		check(l1 != null and l2 != null and l3 != null and l2.global_position.y > l1.global_position.y + 0.3 and l3.global_position.y > l2.global_position.y + 0.3, "Números flutuantes empilham verticalmente sem sobreposição")
		fb.show_damage(target, 42.6, false, false, false)
		fb.show_damage(target, 95.0, true, false, false)
		fb.show_damage(target, 30.0, false, true, false)
		fb.show_poison_tick(target, 8.2)
		fb.show_heal(p, 50.0)
		fb.show_mana(p, 30.0)
		fb.show_shield_gain(p, 40.0)
		fb.show_shield_absorb(p, 15.0)
		fb.show_banner(target, "FÚRIA!", Color.ORANGE)
		# Verifica dodge único (sem duplicar ESQUIVA!)
		var d0 := int(fb.stats.get("dodge", 0))
		p.dodge_cooldown = 0.0
		p.dodge()
		var d1 := int(fb.stats.get("dodge", 0))
		check(d1 - d0 == 1, "Esquiva dispara exatamente 1 texto ESQUIVA! (delta=%d)" % (d1 - d0))
		check(int(fb.stats["crit"]) >= 1 and int(fb.stats["aoe"]) >= 1 and int(fb.stats["poison"]) >= 1 and int(fb.stats["heal"]) >= 1 and int(fb.stats["mana"]) >= 1 and int(fb.stats["shield"]) >= 2 and int(fb.stats["camera_shake"]) >= 1, "FeedbackService cobre dano, crit, AoE, veneno, cura, mana, escudo e camera shake")
		# Hit flash & dissolve garantidos em arquétipo + chefe
		fb.flash_entity(target)
		check(int(fb.stats["hit_flash"]) >= 1, "FeedbackService aplica hit_flash garantido")
		# Aguarda pool reciclar e confirma reutilização
		await create_timer(0.85, true).timeout
		var reused_before := int(fb.stats["reused"])
		fb.spawn_floating(target, "99", Color.YELLOW)
		check(int(fb.stats["reused"]) > reused_before and fb.get_pool_size() <= fb.MAX_POOL, "Pool de Label3D reutiliza instâncias sem crescer além do limite")
		# Camera shake retorna a zero
		var cam := root.get_camera_3d()
		check(cam == null or (absf(cam.h_offset) < 0.001 and absf(cam.v_offset) < 0.001), "Camera shake retorna exatamente para offset 0")

	# Auditoria sem ".0" no combate com combo, recarga e poções ativos
	var combo := root.get_node_or_null("Combo")
	if combo:
		combo.register_hit()
		combo.register_hit()
	if p.has_method("use_class_skill"):
		p.use_class_skill(0)
	await frames(4)
	var combat_dot_zero := _audit_no_dot_zero("Combat")
	check(combat_dot_zero.is_empty(), "HUD de combate sem '.0' com combo/recargas ativos (%s)" % str(combat_dot_zero))

	# ======================================================== 5. Fila de popups sem sobreposição
	var dirs := get_nodes_in_group("combat_director")
	check(not dirs.is_empty(), "CombatDirector encontrado")
	if not dirs.is_empty():
		var d = dirs[0]
		d._popup_queue.clear()
		d._hide_all_popups()
		d._active_popup_kind = ""
		d._active_popup_timer = 0.0
		d.enqueue_popup("wave", "Onda 1 concluída!", 1.0)
		d.enqueue_popup("level", "Nível 6!", 1.0)
		d.enqueue_popup("achievement", "Conquista!", 1.0)
		var vis_count := int(d._wave_popup.visible) + int(d._level_popup.visible) + int(d._ach_popup.visible)
		check(vis_count == 1 and d.get_active_popup_kind() == "wave" and d.get_popup_queue_size() == 2, "Fila de popups exibe 1 por vez sem sobreposição (vis=%d active=%s queue=%d)" % [vis_count, d.get_active_popup_kind(), d.get_popup_queue_size()])
		d.pause_game()
		check(is_equal_approx(d._wave_popup.modulate.a, 0.0), "Pausa oculta popup ativo visualmente")
		d.resume_game()
		check(is_equal_approx(d._wave_popup.modulate.a, 1.0), "Continuar restaura popup ativo")
		d._tick_popup_queue(1.1)
		check(d.get_active_popup_kind() == "level" and d._level_popup.visible and not d._wave_popup.visible, "Fila avança para popup 2 (level)")
		d._tick_popup_queue(1.1)
		check(d.get_active_popup_kind() == "achievement" and d._ach_popup.visible and not d._level_popup.visible, "Fila avança para popup 3 (achievement)")
		d._tick_popup_queue(1.1)
		check(d.get_active_popup_kind() == "" and d.get_popup_queue_size() == 0, "Fila drena completamente ao terminar")

	# ======================================================== 6. Trocas repetidas de cena sem vazamento de nós órfãos
	var orph_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for _i in 5:
		change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		await frames(5)
		change_scene_to_file("res://scenes/combat/Combat.tscn")
		await frames(6)
	var orph_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check(orph_after - orph_before <= 15, "Trocas repetidas Combat<->Lobby x5 sem vazamento de nós órfãos (antes=%d depois=%d)" % [orph_before, orph_after])

	print("RESULTADO RODADA10: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
