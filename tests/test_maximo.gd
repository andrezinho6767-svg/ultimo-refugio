extends SceneTree
# Teste automatizado completo do pacote máximo (Godot 4.8 headless).

var fails := 0
var passes := 0
var wave_rewards: Array = []
var cast_log: Array = []
var fail_log: Array = []
var ach_popups: Array = []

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
	if b == null:
		return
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

func _on_wr(r: Dictionary) -> void:
	wave_rewards.append(r)

func _run() -> void:
	var save := root.get_node("SaveManager")
	var flow := root.get_node("GameFlow")
	var sys := root.get_node("SkillSystem")
	var prog := root.get_node("Progression")
	var dm := root.get_node("DailyMissions")
	var ach := root.get_node("Achievements")
	var shop := root.get_node("Shop")
	var forge := root.get_node("ForgeSys")
	var eq := root.get_node("EquipSys")
	var ie := root.get_node("ItemEquip")
	var cons := root.get_node("Consumables")
	var combo := root.get_node("Combo")
	var buffs := root.get_node("Buffs")

	sys.skill_cast.connect(func(c, i, s): cast_log.append([c, i, s.get("nome", "")]))
	sys.skill_failed.connect(func(i, r): fail_log.append([i, r]))
	ach.achievement_unlocked.connect(func(id, nome, ouro): ach_popups.append([id, nome, ouro]))

	# 1. Estado inicial de fases
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(5)
	check(scene_path() == "res://scenes/MainMenu.tscn", "Menu principal abre")
	check(flow.is_stage_unlocked(1) and not flow.is_stage_unlocked(2) and not flow.is_stage_unlocked(3), "Inicialmente apenas Fase 1 desbloqueada")

	# Menu -> Lobby -> StageSelect -> Back -> Lobby
	await click_button(current_scene.get_node("VBox/Play"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Menu -> Lobby")
	await click_button(current_scene.get_node("LobbyUI/LobbyLinks/LinkFases"))
	await frames(5)
	check(scene_path() == "res://scenes/ui/StageSelect.tscn", "Lobby -> Seleção de Fases")
	check(not current_scene.get_node("Panel/Stage1").disabled and current_scene.get_node("Panel/Stage2").disabled, "StageSelect: Fase 1 ativa e Fase 2 bloqueada")
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltar de Fases retorna ao Lobby")

	# 2. Combate Fase 1: esquiva, hit flash/knockback, chefe progressivo (fúria + baú), vitória e desbloqueio da Fase 2
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(10)
	check(scene_path() == "res://scenes/combat/Combat.tscn", "Lobby -> Combate")
	await secs(1.2)
	var d := director()
	var p := player()
	check(d != null and p != null, "CombatDirector e Player prontos")

	# Esquiva com i-frames (Espaço)
	var hp_pre: float = p.health
	var dodged_flag := [false]
	p.dodged_hit.connect(func(): dodged_flag[0] = true)
	await tap(KEY_SPACE)
	check(p.invuln_timer > 0.0 and p.dodge_cooldown > 0.0, "Espaço ativa esquiva com i-frames e recarga")
	p.take_damage(50.0)
	check(p.health == hp_pre and dodged_flag[0], "Invulnerabilidade da esquiva evita dano")
	check(not p.dodge(), "Recarga impede esquivar novamente de imediato")

	# Hit flash e knockback + buff pill + status combo
	var enemies := get_nodes_in_group("enemies")
	check(enemies.size() > 0, "Inimigos da onda 1 gerados")
	if enemies.size() > 0:
		var e0: Node3D = enemies[0]
		var epos0: Vector3 = e0.global_position
		e0.take_damage(5.0, true, p.global_position, true)
		await frames(4)
		check(is_instance_valid(e0) and e0.global_position.distance_to(epos0) > 0.05, "Knockback empurra inimigo ao sofrer dano")
	buffs.apply("furia_teste", "atk", 0.3, 10.0)
	for i in 5:
		combo.register_hit()
	await frames(3)
	check(d._info.text.contains("Combo x5"), "Painel de status exibe Combo: " + d._info.text.replace("
", " | "))
	check(d._buffs_row.get_child_count() > 0, "Pílulas visuais de buffs exibidas no HUD (%d)" % d._buffs_row.get_child_count())

	# Avança até o chefe da onda 5 e valida fúria + barra do chefe + baú do chefe + vitória + desbloqueio da Fase 2
	var wm: Node = get_nodes_in_group("wave_manager")[0]
	wm.wave_reward.connect(_on_wr)
	var boss_seen := false
	var boss_enraged_seen := false
	var boss_bar_seen := false
	var mats_before := int(save.save_data.mat.get("pedra", 0))
	var guard := 0
	while not d.finished and guard < 450:
		guard += 1
		p = player()
		if p == null or not is_instance_valid(p):
			break
		p.health = p.max_health
		var bosses := get_nodes_in_group("bosses")
		if not bosses.is_empty():
			var b: Node = bosses[0]
			if is_instance_valid(b):
				boss_seen = true
				if d._boss_panel.visible:
					boss_bar_seen = true
				if not b.enraged:
					# leva o chefe a 40% de vida para acionar FÚRIA
					b.take_damage(b.max_health * 0.6, false, Vector3.ZERO, true)
					await frames(3)
				if b.enraged:
					boss_enraged_seen = true
		for e in get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_method("take_damage"):
				e.take_damage(100000.0, false, Vector3.ZERO, true)
		await secs(0.25)

	check(boss_seen and boss_bar_seen, "Chefe progressivo surgiu com barra de vida no topo")
	check(boss_enraged_seen, "Chefe entrou em FÚRIA a 50% de vida")
	check(d.finished and d._result == "vitoria", "Fase 1 vencida ao derrotar o chefe da onda 5")
	var has_chest := false
	for r in wave_rewards:
		if bool(r.get("bau_chefe", false)):
			has_chest = true
	check(has_chest, "Recompensa de Baú do Chefe emitida")
	check(int(save.save_data.mat.get("pedra", 0)) > mats_before, "Chefe/Baú concedeu materiais de forja (%d -> %d)" % [mats_before, int(save.save_data.mat.get("pedra", 0))])
	check(flow.is_stage_unlocked(2), "Vitória na Fase 1 desbloqueou a Fase 2")
	var fp1: Dictionary = flow.get_stage_progress(1)
	check(bool(fp1.get("concluida", false)) and int(fp1.get("estrelas", 0)) >= 2, "Fase 1 salva estrelas (%d) e conclusão" % int(fp1.get("estrelas", 0)))
	check(d._results_label.text.contains("Fase 2 desbloqueada"), "Tela de resultados anuncia Fase 2 desbloqueada")
	await click_button(d._results.find_child("BackToLobby", true, false))
	await frames(6)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltou ao Lobby após vitória")

	# Seletor de fase no Lobby
	await click_button(current_scene.get_node("LobbyUI/StageBar/StageNext"))
	await frames(2)
	check(flow.current_stage() == 2, "Seletor de fase no Lobby muda para Fase 2")
	await click_button(current_scene.get_node("LobbyUI/StageBar/StagePrev"))
	await frames(2)
	check(flow.current_stage() == 1, "Seletor de fase no Lobby volta para Fase 1")

	# 3. Missões Diárias + Missões de Fase (abas + coleta)
	await click_button(current_scene.get_node("LobbyUI/MissionsButton"))
	await frames(5)
	check(scene_path() == "res://scenes/ui/Daily.tscn", "Lobby -> Tela de Missões")
	var tab_fase := current_scene.find_child("TabFase", true, false) as Button
	check(tab_fase != null, "Tela de Missões tem aba Missões de Fase")
	await click_button(tab_fase)
	await frames(3)
	var g0 := int(save.save_data.ouro)
	var pm_msg: String = flow.claim_phase_mission(1, 0)
	check(int(save.save_data.ouro) > g0 and pm_msg.contains("Coletada"), "Coleta de missão de fase (chefe Fase 1): " + pm_msg)
	check(flow.claim_phase_mission(1, 0) == "Recompensa já coletada", "Coleta dupla de missão de fase bloqueada")
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltar das Missões retorna ao Lobby")

	# 4. Conquistas (desbloqueio automático + tela + coleta)
	check(ach_popups.size() > 0, "Conquistas desbloqueadas automaticamente (%d)" % ach_popups.size())
	await click_button(current_scene.get_node("LobbyUI/AchievementsButton"))
	await frames(5)
	check(scene_path() == "res://scenes/ui/Achievements.tscn", "Lobby -> Conquistas")
	g0 = int(save.save_data.ouro)
	var a_msg: String = ach.claim("primeiro_sangue")
	check(int(save.save_data.ouro) > g0 and a_msg.contains("Coletada"), "Coleta de conquista dá ouro: " + a_msg)
	await click_button(current_scene.find_child("Back", true, false))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltar de Conquistas retorna ao Lobby")

	# 5. Loja (ShopUI usa /root/Shop + categorias + ofertas rotativas + compra)
	await click_button(current_scene.get_node("LobbyUI/LobbyLinks/LinkLoja"))
	await frames(5)
	check(scene_path() == "res://scenes/ui/Shop.tscn", "Lobby -> Loja")
	var list: ItemList = current_scene.get_node("Panel/List")
	check(list.item_count >= 7, "ShopUI carrega estoque de /root/Shop (%d itens)" % list.item_count)
	var first_offer_before := list.get_item_text(list.item_count - 1)
	await click_button(current_scene.find_child("RotateBtn", true, false))
	await frames(2)
	var first_offer_after := list.get_item_text(list.item_count - 1)
	check(first_offer_after != first_offer_before, "Ofertas rotativas atualizam o estoque")
	await click_button(current_scene.find_child("Cat_consumivel", true, false))
	await frames(2)
	check(list.item_count == 2, "Filtro de categoria Poções exibe 2 itens (%d)" % list.item_count)
	await click_button(current_scene.find_child("Cat_todos", true, false))
	await frames(2)
	save.save_data.ouro = 5000
	var ring_idx := -1
	for i in shop.stock.size():
		if shop.stock[i].get("slot", "") == "anel":
			ring_idx = i
	check(ring_idx >= 0 and shop.buy(ring_idx), "Compra de Anel de Ferro (+ATK/+CRIT) na Loja")
	check(shop.buy(ring_idx), "Segunda compra de Anel para testar troca de equipamento")
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltar da Loja retorna ao Lobby")

	# 6. Forja com materiais
	await click_button(current_scene.get_node("LobbyUI/LobbyLinks/LinkForja"))
	await frames(5)
	check(scene_path() == "res://scenes/forge/Forge.tscn", "Lobby -> Forja")
	check(current_scene.find_child("MaterialsHeader", true, false) != null, "Forja exibe cabeçalho de materiais")
	var inv: Array = save.save_data.inv
	var anel_idx := -1
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].get("slot", "") == "anel":
			anel_idx = i
			break
	# Testa falta de material
	var saved_pedra := int(save.save_data.mat.get("pedra", 0))
	save.save_data.mat["pedra"] = 0
	var rf_no_mat: Dictionary = forge.forge(anel_idx)
	check(not rf_no_mat.success and str(rf_no_mat.msg).contains("Material insuficiente"), "Forja bloqueia quando falta material: " + str(rf_no_mat.msg))
	save.save_data.mat["pedra"] = maxi(10, saved_pedra)
	var pedras_pre := int(save.save_data.mat["pedra"])
	var upgraded := false
	for t in 20:
		var r: Dictionary = forge.forge(anel_idx)
		if r.success:
			upgraded = true
			break
	check(upgraded and int(save.save_data.mat["pedra"]) < pedras_pre, "Forja consome material e melhora equipamento (+%d)" % int(save.save_data.inv[anel_idx].get("forge", 0)))
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Voltar da Forja retorna ao Lobby")

	# 7. Inventário visual (Bolsa): equipar com troca + vender + CRIT no combate
	await click_button(current_scene.get_node("LobbyUI/LobbyLinks/LinkBolsa"))
	await frames(5)
	check(scene_path() == "res://scenes/ui/Bag.tscn", "Lobby -> Bolsa visual")
	var count_before: int = save.save_data.inv.size()
	var anel1 := -1
	for i in save.save_data.inv.size():
		if save.save_data.inv[i] is Dictionary and save.save_data.inv[i].get("slot", "") == "anel":
			anel1 = i
			break
	current_scene.equip_item(anel1)
	await frames(2)
	var count_after_first: int = save.save_data.inv.size()
	var anel2 := -1
	for i in save.save_data.inv.size():
		if save.save_data.inv[i] is Dictionary and str(save.save_data.inv[i].get("nome", "")) == "Anel de Ferro":
			anel2 = i
			break
	current_scene.equip_item(anel2)
	await frames(2)
	check(count_after_first == count_before - 1 and save.save_data.inv.size() == count_after_first, "Equipar outro item no mesmo slot devolve o anterior à bolsa (sem perda)")
	# Venda de item na bolsa
	var gold_sell0 := int(save.save_data.ouro)
	var gained: int = ie.sell_from_inventory(0)
	check(gained > 0 and int(save.save_data.ouro) == gold_sell0 + gained, "Vender item na bolsa concede +%d ouro" % gained)
	await click_button(current_scene.get_node("Panel/Back"))
	await frames(5)

	# Verifica CRIT do anel aplicado no combate + derrota + pausa
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(12)
	p = player()
	check(p.crit_chance >= 0.03, "Equipamento aplica CRIT no combate (%.0f%%)" % (p.crit_chance * 100.0))
	# Derrota -> resultados -> Lobby
	p.invuln_timer = 0.0
	p.take_damage(100000.0)
	await secs(1.0)
	d = director()
	check(d.finished and d._result == "derrota", "Derrota abre tela de resultados")
	await click_button(d._results.find_child("BackToLobby", true, false))
	await frames(6)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Derrota -> Lobby")

	# Pausa -> Lobby
	await click_button(current_scene.get_node("LobbyUI/Panel/StartCombat"))
	await frames(10)
	d = director()
	d.pause_game()
	await frames(2)
	check(d.is_paused() and paused, "Pausa funciona")
	await click_button(find_button(d._pause, "Voltar ao lobby"))
	await frames(3)
	await click_button(d._results.find_child("BackToLobby", true, false))
	await frames(6)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn" and not paused, "Pausa -> Voltar ao lobby sem erro")

	# 8. Save v3 roundtrip + migração de v2 -> v3 + corrupção
	save.store()
	var snap_ver := int(save.save_data.get("versao", 0))
	var snap_fases := JSON.stringify(save.save_data.get("fases_desbloqueadas", []))
	var snap_fp := JSON.stringify(save.save_data.get("fases_progresso", {}))
	var snap_mf := JSON.stringify(save.save_data.get("missoes_fase", {}))
	var snap_conq := JSON.stringify(save.save_data.get("conquistas", {}))
	save.load_save()
	check(snap_ver >= 3 and int(save.save_data.get("versao", 0)) >= 3, "Save versão >= 3 persistida")
	check(JSON.stringify(save.save_data.get("fases_desbloqueadas", [])) == snap_fases, "Roundtrip fases desbloqueadas: " + snap_fases)
	check(JSON.stringify(save.save_data.get("fases_progresso", {})) == snap_fp, "Roundtrip progresso/estrelas das fases")
	check(JSON.stringify(save.save_data.get("missoes_fase", {})).replace(".0", "") == snap_mf.replace(".0", ""), "Roundtrip missões de fase")
	check(JSON.stringify(save.save_data.get("conquistas", {})) == snap_conq, "Roundtrip conquistas")

	# Migração v2 -> v3
	var f := FileAccess.open("user://refugio_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"versao": 2, "classe": "archer", "nivel": 4, "ouro": 250, "melhor_onda": 6, "achievements": ["primeiro_sangue"]}))
	f.close()
	save.load_save()
	check(int(save.save_data.versao) >= 3 and int(save.save_data.nivel) == 4 and save.save_data.fases_desbloqueadas.has(1), "Migração v2 -> atual preserva dados e cria campos")
	check(save.save_data.conquistas.has("primeiro_sangue"), "Migração v2 -> v3 converte conquistas legadas")

	# Corrupção
	f = FileAccess.open("user://refugio_save.json", FileAccess.WRITE)
	f.store_string("{ quebrado!!!")
	f.close()
	save.load_save()
	check(save.corrupt_detected and save.save_data.inv is Array and save.save_data.fases_desbloqueadas.has(1), "Save corrompido: recuperação segura sem crash")

	print("RESULTADO: %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
