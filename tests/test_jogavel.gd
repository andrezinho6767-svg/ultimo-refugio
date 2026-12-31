extends SceneTree
# Teste automatizado: fluxo principal, movimento, ataque, habilidades, SkillBar, missões diárias.

var fails := 0
var passes := 0
var cast_log: Array = []
var fail_log: Array = []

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
	await create_timer(s).timeout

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

func scene_path() -> String:
	return current_scene.scene_file_path if current_scene else "<none>"

func _run() -> void:
	var sys := root.get_node("SkillSystem")
	sys.skill_cast.connect(func(c, i, s): cast_log.append([c, i, s.get("nome", "")]))
	sys.skill_failed.connect(func(i, r): fail_log.append([i, r]))
	var dm := root.get_node("DailyMissions")
	var save := root.get_node("SaveManager")
	# Tutorial dedicado é verificado em test_fluxo_bolsa.
	save.save_data["tutorial_visto"] = true

	# ---------- fluxo principal
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await frames(5)
	check(scene_path() == "res://scenes/MainMenu.tscn", "cena principal abre: " + scene_path())
	await click_button(current_scene.get_node("VBox/Play"))
	await frames(5)
	check(scene_path() == "res://scenes/lobby/Lobby.tscn", "Menu -> Lobby: " + scene_path())
	var lobby_ui := current_scene.get_node("LobbyUI")
	var mb := lobby_ui.get_node_or_null("MissionsButton")
	check(mb != null, "lobby tem botão Missões Diárias")
	if mb:
		await click_button(mb)
		await frames(5)
		check(scene_path() == "res://scenes/ui/Daily.tscn", "Lobby -> tela Diária: " + scene_path())
		var mp := current_scene.get_node_or_null("MissionsPanel")
		check(mp != null, "tela Diária tem painel de missões")
		if mp:
			var rows := 0
			for c in mp.get_child(0).find_children("*", "HBoxContainer", true, false):
				if c is HBoxContainer and c.name != "Tabs":
					rows += 1
			check(rows == dm.missions.size(), "painel lista %d missões" % rows)
		await click_button(current_scene.get_node("Panel/Claim"))
		await frames(2)
		var msg: String = current_scene.get_node("Panel/Msg").text
		check(msg != "", "botão Coletar da recompensa diária responde: " + msg)
		change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		await frames(5)
	lobby_ui = current_scene.get_node("LobbyUI")
	await click_button(lobby_ui.get_node("Panel/StartCombat"))
	await frames(10)
	check(scene_path() == "res://scenes/combat/Combat.tscn", "Lobby -> Combate: " + scene_path())

	# ---------- combate
	var player := current_scene.get_node("Player")
	check(player != null and player.is_in_group("player"), "jogador presente no combate")
	var sb := current_scene.get_node_or_null("HUD/SkillBar")
	check(sb != null and sb.is_visible_in_tree(), "SkillBar visível no HUD")
	if sb:
		var slots := 0
		for c in sb.get_children():
			if c is Button and not c.is_queued_for_deletion():
				slots += 1
		check(slots == 3, "SkillBar com 3 slots (%d)" % slots)
		check(sb.size.x > 0 and sb.size.y > 0, "SkillBar com tamanho %s" % str(sb.size))
	var dmp := current_scene.get_node_or_null("DailyMissionsPanel")
	check(dmp != null and dmp.get_node_or_null("Panel") != null, "painel de missões diárias no combate")

	await secs(3.0)
	var enemies := get_nodes_in_group("enemies").size()
	print("inimigos após 3s: ", enemies)

	# movimento: conta passos de física para não depender da carga da máquina.
	var moved: float = 0.0
	var move_key := "D"
	var keys_move := {KEY_D: "D", KEY_A: "A", KEY_W: "W", KEY_S: "S"}
	for mk in keys_move:
		var p0: Vector3 = player.global_position
		move_key = keys_move[mk]
		key(mk, true)
		for step in 40:
			await physics_frame
		key(mk, false)
		await frames(2)
		var delta_move: Vector3 = player.global_position - p0
		delta_move.y = 0.0
		moved = maxf(moved, delta_move.length())
		if moved > 0.5:
			break
	check(moved > 0.5, "jogador se move com %s (%.2f m)" % [move_key, moved])

	# aproximar de um inimigo para o ataque básico e habilidades com alvo
	var t_end := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < t_end:
		var target: Node3D = _nearest(player)
		if target == null:
			await process_frame
			continue
		var d: float = player.global_position.distance_to(target.global_position)
		if d < 1.8:
			break
		var dir: Vector3 = (target.global_position - player.global_position)
		dir.y = 0
		dir = dir.normalized()
		player.global_position += dir * 0.08
		await process_frame

	# ataque básico (tecla 1) repetido
	var kills_before := _prog(dm, "kills")
	var gold_before := _prog(dm, "gold")
	var hp_before := _total_enemy_hp()
	var hits := 0
	for i in 12:
		var t := _nearest(player)
		if t:
			player.look_at(Vector3(t.global_position.x, player.global_position.y, t.global_position.z), Vector3.UP)
			if player.global_position.distance_to(t.global_position) > 1.8:
				var dir2: Vector3 = (t.global_position - player.global_position)
				dir2.y = 0
				player.global_position += dir2.normalized() * (dir2.length() - 1.5)
		await tap(KEY_1)
		await secs(0.45)
	var hp_after := _total_enemy_hp()
	check(hp_after < hp_before or _prog(dm, "kills") > kills_before, "ataque básico (tecla 1) causa dano (hp inimigos %.0f -> %.0f, kills %d -> %d)" % [hp_before, hp_after, kills_before, _prog(dm, "kills")])

	# habilidades 2/3/4 para cada classe: todas desbloqueadas a partir do nível 5
	var prog := root.get_node("Progression")
	check(sys.unlock_level(1) == 3 and sys.unlock_level(2) == 5, "habilidades 3 e 4 desbloqueiam nos níveis 3 e 5")
	while prog.level < 5:
		prog.level_up()
	for cls in ["warrior", "trojan", "archer", "ninja", "taoist"]:
		save.save_data.classe = cls
		change_scene_to_file("res://scenes/combat/Combat.tscn")
		await frames(10)
		player = current_scene.get_node("Player")
		await secs(2.5)
		var got := []
		for k in [KEY_2, KEY_3, KEY_4]:
			await _prepare_skill_target(player)
			_bring_target(player)
			sys.mana = sys.max_mana if "max_mana" in sys else 999.0
			var before := cast_log.size()
			var fb := fail_log.size()
			await tap(k)
			await frames(3)
			if cast_log.size() > before:
				got.append(str(cast_log[-1][2]))
			else:
				got.append("FALHOU " + str(fail_log.slice(fb)))
			await secs(0.3)
		var ok := true
		for g in got:
			if str(g).begins_with("FALHOU"):
				ok = false
		check(ok, "%s habilidades 2/3/4: %s" % [cls, str(got)])

	# SkillBar clique
	save.save_data.classe = "warrior"
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(10)
	player = current_scene.get_node("Player")
	await secs(2.5)
	sb = current_scene.get_node("HUD/SkillBar")
	for idx in 3:
		var slot: Button = sb.get_node_or_null("Slot%d" % (idx + 1))
		if slot == null:
			check(false, "slot %d existe" % (idx + 1))
			continue
		await _prepare_skill_target(player)
		_bring_target(player)
		sys.mana = sys.max_mana if "max_mana" in sys else 999.0
		var before := cast_log.size()
		var fb := fail_log.size()
		await click_button(slot)
		await frames(3)
		var ok2 := cast_log.size() > before
		check(ok2, "clique SkillBar slot %d usa habilidade %s" % [idx + 1, str(cast_log[-1]) if ok2 else "falhas " + str(fail_log.slice(fb))])
		await secs(0.3)

	_restore_skill_targets()
	# ---------- missões diárias
	print("missões: ", JSON.stringify(dm.missions))
	check(_prog(dm, "kills") > 0, "missão kills progride com mortes reais (%d)" % _prog(dm, "kills"))
	check(_prog(dm, "skills") > 0, "missão skills progride com uso de habilidades (%d)" % _prog(dm, "skills"))
	check(_prog(dm, "gold") > 0, "missão gold progride com ouro de loot/ondas (%d)" % _prog(dm, "gold"))
	# esperar ondas
	var w0 := _prog(dm, "waves")
	var tw := Time.get_ticks_msec() + 90000
	while _prog(dm, "waves") <= w0 and Time.get_ticks_msec() < tw and scene_path() == "res://scenes/combat/Combat.tscn":
		var t := _nearest(player) if is_instance_valid(player) else null
		if t and is_instance_valid(player):
			_bring_target(player)
			await tap(KEY_1)
			await tap(KEY_2)
		await secs(0.4)
	check(_prog(dm, "waves") > w0, "missão waves progride ao completar onda (%d -> %d) cena=%s" % [w0, _prog(dm, "waves"), scene_path()])

	# concluir e coletar via painel do combate
	for i in 40:
		dm.report_kill()
	for i in 10:
		dm.report_wave()
	dm.report_gold(500)
	for i in 30:
		dm._advance("skills", 1)
	var all_done := true
	for m in dm.missions:
		if not m.concluida:
			all_done = false
	check(all_done, "todas as missões concluídas após progresso")
	if scene_path() == "res://scenes/combat/Combat.tscn":
		dmp = current_scene.get_node("DailyMissionsPanel")
		await secs(0.7)
		var claim_btn: Button = null
		for row in dmp.get_node("Panel").get_child(0).get_children():
			if row is HBoxContainer:
				var b := row.get_child(2) as Button
				if b and not b.disabled:
					claim_btn = b
					break
		check(claim_btn != null, "painel do combate mostra botão de coletar")
		if claim_btn:
			var ouro0 := int(save.save_data.get("ouro", 0))
			await click_button(claim_btn)
			await frames(3)
			var ouro1 := int(save.save_data.get("ouro", 0))
			check(ouro1 > ouro0 and dm.missions[0].coletada, "coletar no combate dá ouro (%d -> %d)" % [ouro0, ouro1])
	else:
		print("combate terminou antes da coleta; cena=", scene_path())

	# coleta pela tela Diária
	change_scene_to_file("res://scenes/ui/Daily.tscn")
	await frames(5)
	var mp2 := current_scene.get_node("MissionsPanel")
	var claimed := 0
	for attempt in 8:
		mp2 = current_scene.get_node("MissionsPanel")
		var b: Button = null
		for row in mp2.get_child(0).find_children("*", "HBoxContainer", true, false):
			if row is HBoxContainer and not row.is_queued_for_deletion() and row.get_child_count() >= 3:
				var bb := row.get_child(2) as Button
				if bb and not bb.disabled:
					b = bb
					break
		if b == null:
			break
		var o0 := int(save.save_data.get("ouro", 0))
		await click_button(b)
		await frames(3)
		if int(save.save_data.get("ouro", 0)) > o0:
			claimed += 1
	var all_claimed := true
	for m in dm.missions:
		if not m.coletada:
			all_claimed = false
	check(claimed >= 1 and all_claimed, "tela Diária: coletou %d recompensas; todas coletadas=%s" % [claimed, str(all_claimed)])
	var again: String = dm.claim(0)
	check(again == "Recompensa já coletada", "coleta dupla bloqueada: " + again)
	check(save.save_data.has("daily_missions"), "missões persistidas no save")

	print("RESULTADO: %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)

func _prog(dm: Node, tipo: String) -> int:
	for m in dm.missions:
		if m.tipo == tipo:
			return int(m.progresso)
	return -1

func _nearest(player: Node3D) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node3D and not e.is_queued_for_deletion():
			var d: float = player.global_position.distance_to(e.global_position)
			if d < bd:
				bd = d
				best = e
	return best

func _bring_target(player: Node3D) -> void:
	if not is_instance_valid(player):
		return
	if "health" in player and "max_health" in player:
		player.health = player.max_health
	var t := _nearest(player)
	if t == null:
		return
	var d: Vector3 = t.global_position - player.global_position
	d.y = 0
	if d.length() > 1.5:
		player.global_position += d.normalized() * (d.length() - 1.3)
	if d.length() > 0.01:
		player.look_at(Vector3(t.global_position.x, player.global_position.y, t.global_position.z), Vector3.UP)

func _total_enemy_hp() -> float:
	var s := 0.0
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e) and "health" in e:
			s += float(e.health)
	return s

var _durable_targets: Array = []

# Garante um alvo vivo para cada habilidade; a anterior pode ter eliminado
# os inimigos existentes ou afastado o jogador.
func _prepare_skill_target(player: Node3D) -> void:
	if not is_instance_valid(player):
		return
	var t := _nearest(player)
	if t == null:
		var wms := get_nodes_in_group("wave_manager")
		if wms.is_empty():
			return
		var wm = wms[0]
		var guard := Time.get_ticks_msec() + 10000
		while wm.is_between_waves() and Time.get_ticks_msec() < guard:
			await process_frame
		t = _nearest(player)
		if t == null:
			wm.spawn_enemy(false)
			await frames(1)
			t = _nearest(player)
	if t != null and "health" in t:
		var existing := false
		for item in _durable_targets:
			if item[0] == t:
				existing = true
		if not existing:
			_durable_targets.append([t, float(t.health)])
		t.health = 10000.0


func _restore_skill_targets() -> void:
	for item in _durable_targets:
		var t = item[0]
		if is_instance_valid(t) and t.is_inside_tree() and t.is_in_group("enemies"):
			t.health = maxf(1.0, float(item[1]))
	_durable_targets.clear()
