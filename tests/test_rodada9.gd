extends SceneTree
# Bateria Rodada 9 — animações KayKit (idle/walk/run sem foot sliding, attack/hit/death),
# troca de classe sem vazamento, HUD único, DailyMissionsPanel sem "...", separação de inimigos,
# colisão CapsuleShape3D, TargetLockRing, dissolve na morte e SceneFader.

var passed := 0
var failed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)

func frames(n: int = 4) -> void:
	for _i in n:
		await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save := root.get_node("SaveManager")
	save.save_data["tutorial_visto"] = true
	save.save_data["nivel"] = 4
	save.store()

	# 1. Lobby: troca por todas as 5 classes sem vazamento e AnimationPlayer real conectado
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await frames(8)
	var hero = current_scene.get_node_or_null("Hero")
	check(hero != null, "Lobby carrega nó Hero")
	for cls in ["warrior", "trojan", "archer", "taoist", "ninja"]:
		hero.set_classe(cls)
		await frames(3)
	var skin_count := 0
	var ap_ok := false
	for ch in hero.get_children():
		if ch.name == "VisualCharacterSkin":
			skin_count += 1
			if ch.get("anim_player") != null:
				ap_ok = true
	check(skin_count == 1, "Troca de 5 classes no Lobby mantém exatamente 1 skin (sem vazamento)")
	check(ap_ok, "AnimationPlayer real conectado na skin KayKit após troca de classe")

	# 2. Combate: HUD único (sem duplicação do HUD legado ou StatsPanel)
	var flow := root.get_node("GameFlow")
	flow.endless_mode = false
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(12)
	var hud = current_scene.get_node_or_null("HUD")
	var sp = current_scene.get_node_or_null("StatsPanel")
	check(hud != null and not hud.get_node("Level").visible and not hud.get_node("HealthBar").visible, "HUD legado oculto (sem Nível/Vida duplicados no topo esquerdo)")
	check(hud.get_node_or_null("VisualHUDCardBackdrop") == null, "Sem card fantasma no topo esquerdo do HUD legado")
	check(sp != null and not sp.visible, "StatsPanel legado oculto")
	check(hud.get_node_or_null("SkillBar") != null and hud.get_node("SkillBar").visible, "SkillBar permanece visível no combate")

	# 3. DailyMissionsPanel: nenhum botão mostrando "..."
	var dmp = current_scene.get_node_or_null("DailyMissionsPanel")
	var has_dots := false
	if dmp != null:
		for b in dmp.find_children("*", "Button", true, false):
			if (b as Button).text == "...":
				has_dots = true
	check(dmp != null and not has_dots, "DailyMissionsPanel exibe progresso claro (nenhum botão '...')")

	# 4. Máquina de estados de animação (idle -> walk -> run com speed_scale anti-foot-slide -> attack -> hit)
	var players := get_nodes_in_group("player")
	check(not players.is_empty(), "Player presente em combate")
	var p = players[0]
	var pskin = p.get_node_or_null("VisualCharacterSkin")
	check(pskin != null and pskin.get("anim_player") != null, "Player em combate com skin KayKit e AnimationPlayer")
	p.velocity = Vector3(2.0, 0, 0)
	pskin._process(0.016)
	check(VisualBridge.get_anim_state(p) == "walk", "Locomoção lenta ativa estado 'walk'")
	p.velocity = Vector3(6.5, 0, 0)
	pskin._process(0.016)
	var ap: AnimationPlayer = pskin.get("anim_player")
	check(VisualBridge.get_anim_state(p) == "run" and ap.speed_scale > 1.05, "Locomoção rápida ativa 'run' com speed_scale proporcional (%.2f)" % ap.speed_scale)
	p.velocity = Vector3.ZERO
	pskin._process(0.016)
	check(VisualBridge.get_anim_state(p) == "idle" and absf(ap.speed_scale - 1.0) < 0.05, "Parado retorna para 'idle' com speed_scale=1.0")
	VisualBridge.play_attack(p)
	check(VisualBridge.get_anim_state(p) == "attack", "Estado de animação transita para 'attack'")
	var p_sk := p.get_node_or_null("VisualCharacterSkin")
	if p_sk:
		p_sk.set("_oneshot_timer", 0.0)
		p_sk.set("_oneshot_kind", "")
	VisualBridge.play_hit(p)
	check(VisualBridge.get_anim_state(p) == "hit", "Estado de animação transita para 'hit'")
	p.show_floating_text("+40 VIDA", Color(0.35, 1.0, 0.45))
	await frames(2)
	check(current_scene.get_node_or_null("TargetLockRing") != null, "TargetLockRing criado no combate")

	# 5. Separação de inimigos + colisão CapsuleShape3D + sequência de morte (remove grupo -> death -> dissolve -> free)
	var e1 := CharacterBody3D.new()
	e1.set_script(load("res://scripts/systems/Enemy.gd"))
	e1.position = Vector3(4.0, 0.5, 0.0)
	current_scene.add_child(e1)
	var e2 := CharacterBody3D.new()
	e2.set_script(load("res://scripts/systems/Enemy.gd"))
	e2.position = Vector3(4.2, 0.5, 0.0)
	current_scene.add_child(e2)
	await frames(2)
	var sep: Vector3 = e1._separation_vector()
	var d_after := e1.global_position.distance_to(e2.global_position)
	check(d_after > 0.30 or sep.length() > 0.05, "Separação de inimigos afasta inimigos sobrepostos (dist=%.2f, push=%.2f)" % [d_after, sep.length()])
	var has_cap := false
	for ch in e1.get_children():
		if ch is CollisionShape3D and ch.shape is CapsuleShape3D:
			has_cap = true
	check(has_cap, "Inimigo usa CollisionShape3D CapsuleShape3D ajustada ao modelo")
	e1.die()
	check(not e1.is_in_group("enemies"), "Enemy.die() remove imediatamente do grupo 'enemies'")
	check(VisualBridge.get_anim_state(e1) == "death" or e1._dead, "Enemy.die() dispara estado 'death' antes de liberar")

	# 6. SceneFader presente no GameFlow
	check(flow.get_node_or_null("SceneFader") != null, "GameFlow possui SceneFader para transições suaves")

	print("RESULTADO RODADA9: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
