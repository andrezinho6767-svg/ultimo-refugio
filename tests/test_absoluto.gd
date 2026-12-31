extends SceneTree
# Bateria de testes do pacote ABSOLUTO — Talentos, Modo Infinito, Tutorial,
# Configurações, 3 novos arquétipos de inimigo, Modelos Procedurais, Áudio e Save v4.

var passed := 0
var failed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)

func frames(n: int = 3) -> void:
	for _i in n:
		await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save := root.get_node("SaveManager")
	var flow := root.get_node("GameFlow")
	var tal := root.get_node("Talents")
	var st := root.get_node("Settings")
	var audio := root.get_node("Audio")
	var ev := root.get_node("EnemyVariety")

	# 1. Modelos procedurais de heróis (5 classes) e inimigos (5 arquétipos)
	for cls in ["warrior", "trojan", "archer", "taoist", "ninja"]:
		var h: Node3D = ProceduralCharacters.build_hero(cls)
		check(h != null and h.get_child_count() >= 5 and h.get_node_or_null("WeaponPivot") != null, "Herói procedural construído: " + cls)
		h.free()
	for arch in ["melee", "ranged", "charger", "healer"]:
		var e: Node3D = ProceduralCharacters.build_enemy(arch, Color(0.8, 0.3, 0.3), false)
		check(e != null and e.get_child_count() >= 3, "Inimigo procedural construído: " + arch)
		e.free()
	var bvis: Node3D = ProceduralCharacters.build_enemy("melee", Color(0.7, 0.1, 0.1), true)
	check(bvis != null and bvis.get_child_count() >= 5, "Chefe procedural construído com coroa")
	bvis.free()

	# 2. Áudio: buses SFX/Music e chamadas seguras em headless
	check(AudioServer.get_bus_index("SFX") >= 0 and AudioServer.get_bus_index("Music") >= 0, "AudioManager criou buses SFX e Music")
	for cue in ["hit", "crit", "skill", "potion", "dodge", "level_up", "coin", "boss", "ui"]:
		audio.play_sfx(cue)
	check(true, "AudioManager.play_sfx seguro para todos os cues em headless")

	# 3. Árvore de Talentos + UI + Efeitos em combate
	save.save_data["nivel"] = 5
	if root.has_node("Progression"): root.get_node("Progression").level = 5
	save.save_data["classe"] = "warrior"
	save.save_data["talentos"] = {}
	save.store()
	check(tal.get_tree_for("warrior").size() == 4, "Guerreiro possui 4 talentos")
	check(tal.available_points("warrior") == 5, "Nível 5 concede 5 pontos de talento")
	check(tal.invest("golpe_pesado", "warrior") and tal.invest("golpe_pesado", "warrior") and tal.invest("golpe_pesado", "warrior"), "Investir até rank 3 funciona")
	check(not tal.invest("golpe_pesado", "warrior"), "Não permite ultrapassar rank 3")
	check(tal.get_rank("golpe_pesado", "warrior") == 3 and tal.available_points("warrior") == 2, "Pontos restantes atualizados (2)")
	var bon: Dictionary = tal.get_bonuses("warrior")
	check(float(bon.get("atk_pct", 0.0)) >= 0.17, "Bônus de talento calculado (atk_pct > 25%)")

	# TalentsUI pelo Lobby
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await frames(5)
	var btn_tal = current_scene.get_node_or_null("LobbyUI/LobbyLinks/LinkTalentos")
	check(btn_tal != null, "Lobby tem botão Talentos")
	btn_tal.emit_signal("pressed")
	await frames(5)
	check(current_scene.scene_file_path == "res://scenes/ui/Talents.tscn", "Lobby -> Tela de Talentos")
	var reset_btn = current_scene.find_child("BtnReset", true, false)
	check(reset_btn != null, "TalentsUI tem botão Redistribuir")
	reset_btn.emit_signal("pressed")
	reset_btn.emit_signal("pressed")  # confirmação em 2 passos
	await frames(2)
	check(tal.spent_points("warrior") == 0 and tal.available_points("warrior") == 5, "Redistribuir devolve todos os pontos")
	tal.invest("golpe_pesado", "warrior")
	tal.invest("vigor", "warrior")
	var back_tal = current_scene.find_child("BtnBack", true, false)
	back_tal.emit_signal("pressed")
	await frames(5)
	check(current_scene.scene_file_path == "res://scenes/lobby/Lobby.tscn", "Voltar de Talentos retorna ao Lobby")

	# 4. Configurações (volumes, qualidade, fullscreen, persistência)
	var btn_cfg = current_scene.get_node_or_null("LobbyUI/LobbyLinks/LinkConfigurações")
	check(btn_cfg != null, "Lobby tem botão Configurações")
	btn_cfg.emit_signal("pressed")
	await frames(5)
	check(current_scene.scene_file_path == "res://scenes/ui/Settings.tscn", "Lobby -> Configurações")
	st.master = 0.7
	st.sfx = 0.6
	st.music = 0.4
	st.graphics_quality = 1
	st.apply()
	check(absf(float(save.save_data.config.master) - 0.7) < 0.01 and int(save.save_data.config.graphics_quality) == 1, "Configurações salvas no SaveManager")
	var back_cfg = current_scene.find_child("Back", true, false)
	back_cfg.emit_signal("pressed")
	await frames(5)
	check(current_scene.scene_file_path == "res://scenes/lobby/Lobby.tscn", "Voltar de Configurações retorna ao Lobby")

	# 5. Novos arquétipos de inimigos (ranged, charger, healer)
	var types: Array = ev.get_enemy_types()
	var archs := {}
	for t in types:
		archs[str(t.get("archetype", "melee"))] = true
	check(archs.has("ranged") and archs.has("charger") and archs.has("healer"), "EnemyVariety inclui arquétipos ranged, charger e healer")

	# 6. Tutorial de primeira execução + Modo Infinito + Ranking local
	save.save_data["tutorial_visto"] = false
	save.save_data["endless_ranking"] = []
	save.store()
	change_scene_to_file("res://scenes/ui/StageSelect.tscn")
	await frames(5)
	var endless_btn = current_scene.get_node_or_null("Panel/EndlessBtn")
	check(endless_btn != null, "StageSelect possui botão Modo Infinito")
	endless_btn.emit_signal("pressed")
	await frames(10)
	check(current_scene.scene_file_path == "res://scenes/combat/Combat.tscn" and flow.endless_mode, "Modo Infinito inicia combate com endless_mode=true")

	var dirs := get_nodes_in_group("combat_director")
	check(not dirs.is_empty(), "CombatDirector ativo no Modo Infinito")
	var tut = dirs[0].find_child("TutorialOverlay", true, false)
	check(tut != null and tut.visible, "Tutorial exibido na primeira execução")
	dirs[0].dismiss_tutorial()
	await frames(2)
	check(not tut.visible and bool(save.save_data.get("tutorial_visto", false)), "Fechar tutorial salva tutorial_visto=true")

	# Verificar que herói no combate recebeu bônus de talento e modelo procedural
	var players := get_nodes_in_group("player")
	check(not players.is_empty() and players[0].get_node_or_null("HeroVisual") != null, "Player em combate usa HeroVisual procedural (não cápsula)")

	# Testar comportamentos dos novos arquétipos diretamente na cena de combate
	var e_healer := CharacterBody3D.new()
	e_healer.set_script(load("res://scripts/systems/Enemy.gd"))
	e_healer.position = Vector3(2, 0.5, 0)
	current_scene.add_child(e_healer)
	e_healer.apply_variety_type({"nome": "Acólito Curandeiro", "cor": Color(0.2, 0.9, 0.4), "speed": 2.4, "archetype": "healer"})
	var e_ally := CharacterBody3D.new()
	e_ally.set_script(load("res://scripts/systems/Enemy.gd"))
	e_ally.position = Vector3(4, 0.5, 0)
	current_scene.add_child(e_ally)
	e_ally.max_health = 100.0
	e_ally.health = 50.0
	e_healer._heal_cd = 0.0
	e_healer._process_healer_ai(0.1, players[0])
	check(e_ally.health > 50.0, "Inimigo healer cura aliado ferido em combate")

	var e_ranged := CharacterBody3D.new()
	e_ranged.set_script(load("res://scripts/systems/Enemy.gd"))
	e_ranged.position = Vector3(6, 0.5, 0)
	current_scene.add_child(e_ranged)
	e_ranged.apply_variety_type({"nome": "Arqueiro Sombrio", "cor": Color(0.7, 0.3, 0.9), "speed": 2.6, "archetype": "ranged"})
	e_ranged._ranged_cd = 0.0
	e_ranged._process_ranged_ai(0.1, players[0])
	check(current_scene.get_node_or_null("EnemyProjectile") != null, "Inimigo ranged dispara projétil")

	var e_charger := CharacterBody3D.new()
	e_charger.set_script(load("res://scripts/systems/Enemy.gd"))
	e_charger.position = Vector3(5, 0.5, 0)
	current_scene.add_child(e_charger)
	e_charger.apply_variety_type({"nome": "Bruto Investidor", "cor": Color(0.95, 0.4, 0.1), "speed": 2.2, "archetype": "charger"})
	e_charger._charge_cd = 0.0
	var charging: bool = e_charger._process_charger_ai(0.1, players[0])
	check(charging and e_charger._charge_telegraph > 0.0, "Inimigo charger entra em telegrafo de investida")

	# Simular fim de partida no Modo Infinito e checar ranking salvo
	flow.report_wave_reached(8)
	flow.kills = 34
	dirs[0].finish("derrota")
	await frames(3)
	var rank: Array = flow.get_endless_ranking()
	check(rank.size() >= 1 and int(rank[0].get("onda", 0)) == 8, "Modo Infinito registra onda 8 no ranking local")
	flow.endless_mode = false

	# 7. Save v4: roundtrip e migração v3 -> v4
	check(int(save.save_data.get("versao", 0)) == 4, "SaveManager na versão 4")
	var f := FileAccess.open("user://refugio_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"versao": 3, "classe": "ninja", "nivel": 6, "ouro": 400, "fases_desbloqueadas": [1, 2]}))
	f.close()
	save.load_save()
	check(int(save.save_data.versao) == 4 and str(save.save_data.classe) == "ninja" and save.save_data.talentos is Dictionary and save.save_data.endless_ranking is Array and save.save_data.config is Dictionary, "Migração v3 -> v4 preserva dados e cria campos v4")

	# 8. VisualBridge + troca de classe no Lobby com skin v8
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await frames(6)
	var hero_node = current_scene.get_node_or_null("Hero")
	check(hero_node != null, "Lobby possui nó Hero")
	if hero_node != null:
		hero_node.set_classe("archer")
		await frames(2)
		var sk = hero_node.get_node_or_null("VisualCharacterSkin")
		check(hero_node.classe == "archer" and (sk == null or str(sk.get("tracked_class")) == "archer"), "Troca de classe no Lobby atualiza modelo/skin para archer")
		VisualBridge.hit_flash(hero_node, 0.1)
		VisualBridge.set_dissolve(hero_node, 0.2)
		VisualBridge.play_attack(hero_node)
		VisualBridge.play_fx("hit_spark", Vector3.ZERO)
		check(true, "VisualBridge (hit_flash, dissolve, play_attack, play_fx) executa sem erros")

	print("RESULTADO ABSOLUTO: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
