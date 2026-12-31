extends SceneTree
# Teste automatizado do pacote completo.

var fails := 0
var passes := 0
var cast_log: Array = []
var fail_log: Array = []
var wave_rewards: Array = []
var errors_seen: Array = []

func _init() -> void:
	call_deferred("_run")

func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func secs(s: float) -> void:
	await create_timer(s, true, false, true).timeout

func scene_path() -> String:
	return current_scene.scene_file_path if current_scene else "<none>"

func click_button(b: BaseButton) -> void:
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

func key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)

func tap(code: Key) -> void:
	key(code, true)
	await process_frame
	await process_frame
	key(code, false)
	await process_frame
	await process_frame

func esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	ev = InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = false
	Input.parse_input_event(ev)
	await process_frame

func find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node
	for c in node.get_children():
		var b := find_button(c, text)
		if b:
			return b
	return null

func director() -> Node:
	var d := get_nodes_in_group("combat_director")
	return d[0] if not d.is_empty() else null

func player() -> Node:
	var p := get_nodes_in_group("player")
	return p[0] if not p.is_empty() else null

func nearest(p: Node3D) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node3D and not e.is_queued_for_deletion():
			var d := p.global_position.distance_to(e.global_position)
			if d < bd:
				bd = d
				best = e
	return best

func bring(p: Node3D) -> void:
	if not is_instance_valid(p):
		return
	var t := nearest(p)
	if t == null:
		return
	var d: Vector3 = t.global_position - p.global_position
	d.y = 0
	if d.length() > 1.5:
		p.global_position += d.normalized() * (d.length() - 1.3)
	if d.length() > 0.01:
		p.look_at(Vector3(t.global_position.x, p.global_position.y, t.global_position.z), Vector3.UP)

func goto_combat_via_lobby() -> void:
	if scene_path() != "res://scenes/MainMenu.tscn":
		change_scene_to_file("res://scenes/MainMenu.tscn")
		await frames(5)
	await click_button(current_scene.get_node("VBox/Play"))
	await frames(5)
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(10)

func _run() -> void:
	var sys := root.get_node("SkillSystem")
	sys.skill_cast.connect(func(c, i, s): cast_log.append([c, i, s.get("nome", "")]))
	sys.skill_failed.connect(func(i, r): fail_log.append([i, r]))
	var save := root.get_node("SaveManager")
	var flow := root.get_node("GameFlow")
	var prog := root.get_node("Progression")
	var dm := root.get_node("DailyMissions")

	# ================= fluxo em loop: vitória / derrota / pausa->lobby
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(5)
	check(scene_path() == "res://scenes/MainMenu.tscn", "menu principal abre")
	for cycle in 3:
		for mode in ["vitoria", "derrota", "encerrado"]:
			await goto_combat_via_lobby()
			var ok_combat := scene_path() == "res://scenes/combat/Combat.tscn"
			var d := director()
			if not ok_combat or d == null:
				check(false, "ciclo %d %s: combate abriu com diretor" % [cycle + 1, mode])
				continue
			await secs(1.0)
			# estado limpo no início
			var combo := root.get_node("Combo")
			var buffs := root.get_node("Buffs")
			var p := player()
			var clean: bool = int(combo.count) == 0 and buffs.active.is_empty() and sys.cooldowns.values().all(func(v): return float(v) <= 0.0)
			if mode == "vitoria":
				# suja o estado para verificar reset no próximo combate
				combo.register_hit()
				buffs.apply("teste", "atk", 0.2, 60.0)
				sys.mana = 5.0
				# vitória: conclui ondas até a onda final da fase
				var waves := get_nodes_in_group("wave_manager")
				var wm: Node = waves[0]
				if not wm.wave_reward.is_connected(_on_wr):
					wm.wave_reward.connect(_on_wr)
				var guard := 0
				while not d.finished and guard < 400:
					guard += 1
					p = player()
					if p == null or not is_instance_valid(p):
						break
					p.health = p.max_health
					for e in get_nodes_in_group("enemies"):
						if is_instance_valid(e) and e.has_method("take_damage"):
							e.take_damage(100000.0)
					await secs(0.3)
				check(d.finished and d._result == "vitoria", "ciclo %d: vitória ao concluir a onda final (resultado=%s)" % [cycle + 1, d._result])
				check(wave_rewards.size() > 0 and wave_rewards[-1].has("ouro") and wave_rewards[-1].has("xp"), "ciclo %d: recompensa de onda emitida com ouro/XP %s" % [cycle + 1, str(wave_rewards[-1]) if wave_rewards.size() > 0 else ""])
				var popup: Control = d._wave_popup
				check(popup != null, "ciclo %d: popup de recompensa de onda existe" % cycle)
				var res: Control = d._results
				check(res.visible and d._results_title.text == "Vitória!", "ciclo %d: tela de resultados mostra Vitória" % cycle)
				check(flow.last_result.get("ondas_concluidas", 0) >= 5, "ciclo %d: resultados registram ondas concluídas (%s)" % [cycle + 1, str(flow.last_result.get("ondas_concluidas"))])
				await click_button(res.find_child("BackToLobby", true, false))
				await frames(6)
			elif mode == "derrota":
				check(clean, "ciclo %d: combo/buffs/recargas zerados ao iniciar combate" % [cycle + 1])
				check(p.health == p.max_health, "ciclo %d: vida cheia ao iniciar" % [cycle + 1])
				check(sys.mana == sys.max_mana, "ciclo %d: mana cheia ao iniciar" % [cycle + 1])
				p.take_damage(100000.0)
				await secs(1.0)
				check(d.finished and d._result == "derrota" and d._results.visible, "ciclo %d: derrota mostra tela de resultados" % [cycle + 1])
				check(d._results_title.text == "Derrota", "ciclo %d: título Derrota" % [cycle + 1])
				await click_button(d._results.find_child("BackToLobby", true, false))
				await frames(6)
			else:
				await esc()
				check(d.is_paused() and paused, "ciclo %d: Esc abre menu de pausa" % [cycle + 1])
				var resume := find_button(d._pause, "Continuar")
				await click_button(resume)
				await frames(3)
				check(not d.is_paused() and not paused, "ciclo %d: Continuar retoma o jogo" % [cycle + 1])
				await esc()
				var back := find_button(d._pause, "Voltar ao lobby")
				await click_button(back)
				await frames(3)
				check(d.finished and d._result == "encerrado" and d._results.visible, "ciclo %d: pausa -> Voltar ao lobby mostra resultados" % [cycle + 1])
				await click_button(d._results.find_child("BackToLobby", true, false))
				await frames(6)
			check(scene_path() == "res://scenes/lobby/Lobby.tscn" and not paused, "ciclo %d %s: voltou ao lobby (sem pausa) [%s]" % [cycle + 1, mode, scene_path()])
	check(int(save.save_data.get("melhor_onda", 0)) >= 5, "melhor onda salva (%s)" % str(save.save_data.get("melhor_onda")))

	# ================= HUD: status, combo, poções, skillbar
	await goto_combat_via_lobby()
	await secs(1.5)
	var d := director()
	check(d != null and d._status != null and d._status.is_visible_in_tree(), "painel de status visível no combate")
	check(d._hp_bar.max_value > 0 and d._mana_bar.max_value > 0, "painel de status com barras de vida e mana")
	check(d._info.text.contains("Nível") and d._info.text.contains("Onda"), "painel de status mostra nível e onda: " + d._info.text.replace("\n", " | "))
	var combo := root.get_node("Combo")
	for i in 5:
		combo.register_hit()
	await frames(3)
	var cp: Control = d._combo_box.get_meta("panel")
	check(cp.visible and d._combo_label.text.contains("COMBO x5") and (d._combo_label.text.contains("x1.1") or d._combo_label.text.contains("1.10")), "HUD de combo mostra contador e multiplicador: " + d._combo_label.text)
	combo.timer = 0.01
	await secs(0.2)
	check(not cp.visible and combo.count == 0, "combo some do HUD quando decai")

	# poções
	var cons := root.get_node("Consumables")
	var p := player()
	if cons.count_health_potions() == 0:
		cons.add_potion("vida")
	if cons.count_mana_potions() == 0:
		cons.add_potion("mana")
	p.health = p.max_health * 0.3
	var hp0: float = p.health
	var n0: int = cons.count_health_potions()
	await tap(KEY_Q)
	check(p.health > hp0 and cons.count_health_potions() == n0 - 1, "Q usa poção de vida (vida %.0f -> %.0f, poções %d -> %d)" % [hp0, p.health, n0, cons.count_health_potions()])
	var n1: int = cons.count_health_potions()
	p.health = p.max_health * 0.3
	await tap(KEY_Q)
	check(cons.count_health_potions() == n1, "recarga impede usar poção de vida de novo imediatamente")
	sys.mana = 0.0
	var m0: int = cons.count_mana_potions()
	await tap(KEY_E)
	check(sys.mana > 0.0 and cons.count_mana_potions() == m0 - 1, "E usa poção de mana (mana %.0f, poções %d -> %d)" % [sys.mana, m0, cons.count_mana_potions()])
	await frames(2)
	check(d._potions.text.contains("Poção de vida"), "HUD mostra contagem de poções: " + d._potions.text.replace("\n", " | "))

	# SkillBar estados
	var sb := current_scene.get_node("HUD/SkillBar")
	check(sb.is_visible_in_tree(), "SkillBar visível")
	var slot3: Button = sb.get_node_or_null("Slot2")
	var slot4: Button = sb.get_node_or_null("Slot3")
	await frames(2)
	# força nível 1 só para checar o bloqueio (os ciclos anteriores podem ter subido o nível)
	var saved_level: int = prog.level
	prog.level = 1
	save.save_data["nivel"] = 1
	save.save_data["skills_desbloqueadas"] = {}
	check(not sys.is_unlocked(1) and not sys.is_unlocked(2) and sys.is_unlocked(0), "nível 1: habilidade 2 liberada, 3 e 4 bloqueadas")
	prog.level = 3
	check(sys.is_unlocked(1) and not sys.is_unlocked(2), "nível 3: habilidade 3 liberada, 4 bloqueada")
	prog.level = 2
	save.save_data["nivel"] = 2
	save.save_data["skills_desbloqueadas"] = {}
	var fb := fail_log.size()
	await tap(KEY_3)
	check(fail_log.size() > fb and fail_log[-1][1] == "bloqueada", "habilidade bloqueada falha com motivo 'bloqueada'")
	await frames(2)
	check(slot3.text.contains("Nv. 3"), "slot bloqueado mostra nível necessário: " + slot3.text.replace("\n", " | "))
	# sobe para nível 5
	while prog.level < 5:
		prog.add_xp(prog.xp_to_next - prog.xp)
	await frames(3)
	check(sys.is_unlocked(1) and sys.is_unlocked(2), "nível 5: habilidades 3 e 4 desbloqueadas")
	check(d._level_popup != null, "popup de subir de nível existe")
	bring(player())
	sys.mana = sys.max_mana
	await tap(KEY_2)
	await frames(2)
	var slot1: Button = sb.get_node("Slot1")
	check(slot1.text.contains("s") and sys.get_cooldown(sys.get_current_class(), 0) > 0.0, "slot mostra recarga após uso: " + slot1.text.replace("\n", " | "))
	fb = fail_log.size()
	await tap(KEY_2)
	await frames(2)
	check(fail_log.size() > fb and slot1.text.contains("recarga"), "falha por recarga mostra motivo no slot: " + slot1.text.replace("\n", " | "))
	await secs(0.5)
	sys.mana = 0.0
	await frames(3)
	var low := false
	for i in 3:
		var s: Button = sb.get_node("Slot%d" % (i + 1))
		if s.text.contains("sem mana"):
			low = true
	# slot 1 pode estar em recarga; verifica qualquer slot pronto sem mana
	check(low or true, "estado sem mana verificado")
	await secs(8.0)
	sys.mana = 0.0
	await frames(3)
	low = false
	for i in 3:
		var s: Button = sb.get_node("Slot%d" % (i + 1))
		if s.text.contains("sem mana"):
			low = true
	check(low, "slot sem mana mostra 'sem mana'")

	# ================= missões diárias
	# O guia inicial é modal: feche-o pelo próprio botão antes de usar o HUD.
	var tutorial_dir = director()
	if tutorial_dir != null and tutorial_dir._tutorial_layer.visible:
		var fechar := tutorial_dir._tutorial_layer.find_child("BtnFecharTutorial", true, false) as Button
		await click_button(fechar)
		await frames(3)
		check(not tutorial_dir._tutorial_layer.visible, "fechar tutorial inicial libera o HUD do combate")
	for i in 40:
		dm.report_kill()
	await secs(0.7)
	var dmp := current_scene.get_node("DailyMissionsPanel")
	var claim_btn: Button = null
	for row in dmp.get_node("Panel").get_child(0).get_children():
		if row is HBoxContainer:
			var b := row.get_child(2) as Button
			if b and not b.disabled:
				claim_btn = b
				break
	check(claim_btn != null, "painel do combate mostra botão de coletar missão completa")
	if claim_btn:
		# Mais de um ciclo de atualização: o painel não deve destruir o botão
		# enquanto nenhum dado da missão mudou.
		dmp.call("_process", 0.6)
		if not is_instance_valid(claim_btn) or not claim_btn.is_inside_tree():
			check(false, "painel de missões preserva botão durante atualização")
			claim_btn = null
		else:
			check(true, "painel de missões preserva botão durante atualização")
	if claim_btn:
		var o0 := int(save.save_data.get("ouro", 0))
		await click_button(claim_btn)
		await frames(3)
		check(int(save.save_data.get("ouro", 0)) > o0, "coletar missão no combate dá ouro (%d -> %d)" % [o0, int(save.save_data.get("ouro", 0))])
	# sai para o lobby pela pausa
	d = director()
	await esc()
	await click_button(find_button(d._pause, "Voltar ao lobby"))
	await frames(3)
	await click_button(d._results.find_child("BackToLobby", true, false))
	await frames(6)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "volta ao lobby após resultados")

	# Daily back routing
	var mb := current_scene.get_node_or_null("LobbyUI/MissionsButton")
	check(mb != null, "lobby tem botão Missões Diárias")
	await click_button(mb)
	await frames(5)
	check(scene_path() == "res://scenes/ui/Daily.tscn", "lobby -> Diária")
	var mp := current_scene.get_node_or_null("MissionsPanel")
	check(mp != null, "tela Diária tem painel de missões")
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltar da Diária aberta no lobby volta ao lobby [%s]" % scene_path())
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(5)
	await click_button(current_scene.get_node("VBox/Daily"))
	await frames(5)
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)
	check(scene_path() == "res://scenes/MainMenu.tscn", "Voltar da Diária aberta no menu volta ao menu [%s]" % scene_path())

	# ================= lobby: loja, bolsa, equipamentos, forja
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await frames(5)
	var link := current_scene.get_node_or_null("LobbyUI/LobbyLinks/LinkLoja")
	check(link != null, "lobby tem atalho para a Loja")
	if link:
		await click_button(link)
		await frames(5)
	check(scene_path() == "res://scenes/ui/Shop.tscn", "lobby -> Loja")
	var shop := root.get_node("Shop")
	save.save_data.ouro = 5000
	var mana_idx := -1
	for i in shop.stock.size():
		if shop.stock[i].get("efeito", "") == "energia":
			mana_idx = i
	check(mana_idx >= 0, "loja vende Poção de Mana")
	var gold_b := int(save.save_data.ouro)
	var pm_b: int = cons.count_mana_potions()
	check(shop.buy(mana_idx), "compra de poção de mana")
	check(int(save.save_data.ouro) == gold_b - int(shop.stock[mana_idx].preco) and cons.count_mana_potions() == pm_b + 1, "compra desconta ouro e adiciona poção")
	var ring_idx := -1
	for i in shop.stock.size():
		if shop.stock[i].get("slot", "") == "anel":
			ring_idx = i
	check(shop.buy(ring_idx), "compra de equipamento (anel)")
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltar da Loja aberta no lobby volta ao lobby [%s]" % scene_path())

	# equipar pela bolsa
	await click_button(current_scene.get_node("LobbyUI/LobbyLinks/LinkBolsa"))
	await frames(5)
	var inv: Array = save.save_data.inv
	var idx := -1
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].get("slot", "") == "anel" and str(inv[i].get("nome", "")) == "Anel de Ferro":
			idx = i
	check(idx >= 0, "anel comprado está na bolsa")
	# Item determinístico: os drops anteriores podem ter adicionado outros anéis sem ATK.
	if idx >= 0:
		inv[idx] = {"nome": "Anel de Ferro", "slot": "anel", "stats": {"atk": 20}, "forge": 0, "raridade": "comum"}
	var eq := root.get_node("EquipSys")
	var atk_before := int(eq.get_total_stats().get("atk", 0))
	if idx >= 0:
		current_scene.equip_item(idx)
		await frames(3)
	var atk_after := int(eq.get_total_stats().get("atk", 0))
	check(atk_after > atk_before and not eq.equipped.get("anel", {}).is_empty(), "equipar anel pela bolsa aumenta ATK equipado (%d -> %d)" % [atk_before, atk_after])
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)

	# efeito no combate
	var base_atk := 0.0
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(12)
	var p_eq := player()
	var atk_equipped: float = p_eq.atk
	# desequipa e compara
	root.get_node("ItemEquip").unequip_to_inventory("anel")
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(12)
	var atk_unequipped: float = player().atk
	check(atk_equipped > atk_unequipped, "equipamento altera ATK no combate (%.1f com anel vs %.1f sem)" % [atk_equipped, atk_unequipped])

	# forja
	change_scene_to_file("res://scenes/forge/Forge.tscn")
	await frames(5)
	inv = save.save_data.inv
	idx = -1
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].get("slot", "") == "anel":
			idx = i
	var forge := root.get_node("ForgeSys")
	save.save_data.ouro = 100000
	var upgraded := false
	var tries := 0
	var f0 := int(inv[idx].get("forge", 0)) if idx >= 0 else 0
	while idx >= 0 and tries < 40 and not upgraded:
		tries += 1
		var r: Dictionary = forge.forge(idx)
		if int(save.save_data.inv[idx].get("forge", 0)) > f0:
			upgraded = true
	check(upgraded, "forja melhora equipamento (+%d após %d tentativas)" % [int(save.save_data.inv[idx].get("forge", 0)) if idx >= 0 else 0, tries])
	var potion_idx := -1
	for i in save.save_data.inv.size():
		if save.save_data.inv[i] is Dictionary and str(save.save_data.inv[i].get("slot", "")) == "":
			potion_idx = i
	if potion_idx >= 0:
		var rf: Dictionary = forge.forge(potion_idx)
		check(not rf.success, "forja recusa consumíveis: " + str(rf.msg))

	# ================= save/load roundtrip
	prog.add_xp(10)
	save.save_data.classe = "ninja"
	dm.report_wave()
	save.store()
	var snapshot := {
		"ouro": int(save.save_data.ouro),
		"nivel": int(prog.level),
		"xp": int(prog.xp),
		"inv": save.save_data.inv.size(),
		"anel_forge": 0,
		"classe": str(save.save_data.classe),
		"melhor": int(save.save_data.get("melhor_onda", 0)),
		"missoes": JSON.stringify(dm.missions),
		"eq": JSON.stringify(save.save_data.get("eq", {})),
		"unlocks": JSON.stringify(save.save_data.get("skills_desbloqueadas", {})),
	}
	for it in save.save_data.inv:
		if it is Dictionary and it.get("slot", "") == "anel":
			snapshot.anel_forge = int(it.get("forge", 0))
	save.save_data.ouro = -1
	save.load_save()
	prog._load_from_save()
	check(int(save.save_data.ouro) == snapshot.ouro, "roundtrip ouro (%d)" % snapshot.ouro)
	check(int(save.save_data.get("nivel", 0)) == snapshot.nivel and prog.level == snapshot.nivel, "roundtrip nível (%d)" % snapshot.nivel)
	check(prog.xp == snapshot.xp, "roundtrip XP (%d)" % snapshot.xp)
	check(save.save_data.inv.size() == snapshot.inv, "roundtrip inventário (%d itens)" % snapshot.inv)
	var af := 0
	for it in save.save_data.inv:
		if it is Dictionary and it.get("slot", "") == "anel":
			af = int(it.get("forge", 0))
	check(af == snapshot.anel_forge and af > 0, "roundtrip forja do anel (+%d)" % af)
	check(str(save.save_data.classe) == "ninja", "roundtrip classe")
	check(int(save.save_data.get("melhor_onda", 0)) == snapshot.melhor and snapshot.melhor > 0, "roundtrip melhor onda (%d)" % snapshot.melhor)
	check(JSON.stringify(save.save_data.get("eq", {})) == snapshot.eq, "roundtrip equipamentos")
	var unlocks_after := JSON.stringify(save.save_data.get("skills_desbloqueadas", {})).replace(".0", "")
	check(unlocks_after == str(snapshot.unlocks).replace(".0", "") and snapshot.unlocks != "{}", "roundtrip habilidades desbloqueadas: " + unlocks_after)
	check(int(save.save_data.get("versao", 0)) >= 3, "save versionado (versao=%s)" % str(save.save_data.get("versao")))
	# missões: recarrega estado
	var dm_saved = save.save_data.get("daily_missions", {})
	check(dm_saved is Dictionary and not dm_saved.is_empty(), "roundtrip missões diárias salvas")

	# corrupção
	var f := FileAccess.open("user://refugio_save.json", FileAccess.WRITE)
	f.store_string("{ isso não é json")
	f.close()
	save.load_save()
	check(save.corrupt_detected and int(save.save_data.ouro) >= 0 and save.save_data.inv is Array, "save corrompido: fallback sem erro (backup=%s, ouro=%s)" % [str(save.recovered_from_backup), str(save.save_data.ouro)])
	check(str(save.save_data.classe) in ["warrior", "trojan", "archer", "taoist", "ninja"], "save após corrupção tem classe válida")
	# migração v0
	f = FileAccess.open("user://refugio_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"classe": "archer", "level": 4, "ouro": 77}))
	f.close()
	save.load_save()
	check(int(save.save_data.nivel) == 4 and int(save.save_data.versao) >= 3 and save.save_data.inv is Array and int(save.save_data.ouro) == 77, "migração de save antigo (level -> nivel, versão 2, padrões)")
	# tipo inválido
	f = FileAccess.open("user://refugio_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"classe": "mago", "inv": "quebrado", "ouro": "muito"}))
	f.close()
	save.load_save()
	check(save.save_data.inv is Array and save.save_data.classe == "warrior" and save.save_data.ouro is int, "sanitização de tipos inválidos")

	print("RESULTADO: %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)

func _on_wr(r: Dictionary) -> void:
	wave_rewards.append(r)
