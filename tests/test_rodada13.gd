extends SceneTree
# Suíte Rodada 13 — Estabilização, Robustez de Carregamento, Fallbacks, Transições e Diagnóstico.

const _Diag := preload("res://scripts/core/DiagnosticService.gd")
const _Skins := preload("res://scripts/visual/VisualCharacterSkins.gd")

var passes := 0
var fails := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for _i in n:
		await process_frame

func _run() -> void:
	# 1. Zero referências globais a class_name em scripts críticos de combate/visual
	var checked_scripts := [
		"res://scripts/skills/SkillSystem.gd",
		"res://scripts/systems/BossSpawner.gd",
		"res://scripts/systems/CombatDirector.gd",
		"res://scripts/systems/Enemy.gd",
		"res://scripts/systems/FeedbackService.gd",
		"res://scripts/systems/Hero.gd",
		"res://scripts/systems/PlayerController.gd",
	]
	var bare_refs := 0
	for sp in checked_scripts:
		var txt := FileAccess.get_file_as_string(sp)
		for ln in txt.split("\n"):
			var code := ln.split("#")[0]
			if code.strip_edges().begins_with("const ") or code.strip_edges().begins_with("class_name "):
				continue
			var rx := RegEx.new()
			rx.compile("(?<![A-Za-z0-9_])(VisualBridge|KayKitPainterlyApplier|ProceduralCharacters|NumberFormat)\\.")
			if rx.search(code) != null:
				bare_refs += 1
	check(bare_refs == 0, "Zero referências globais a class_name em scripts de combate (preload explícito)")

	# 2. DiagnosticService cria user://diagnostico.txt e valida 32/32 autoloads + cenas + dados
	var diag := _Diag.run_and_save(self, "Teste automatizado Rodada 13")
	check(bool(diag.get("ok", false)), "DiagnosticService reporta ok=true")
	check(FileAccess.file_exists("user://diagnostico.txt"), "user://diagnostico.txt gerado no disco")
	var dtxt := FileAccess.get_file_as_string("user://diagnostico.txt")
	check(dtxt.contains("32/32 OK") and dtxt.contains("13/13 OK") and dtxt.contains("5/5 OK"), "Diagnóstico confirma 32/32 autoloads, 13/13 cenas e 5/5 dados")

	# 3. VisualCharacterSkins.can_load_glb() rejeita caminhos ausentes sem erro C++
	check(not _Skins.can_load_glb(""), "can_load_glb rejeita caminho vazio")
	check(not _Skins.can_load_glb("res://assets/models/heroi_inexistente.glb"), "can_load_glb rejeita heroi_inexistente.glb sem erro")
	check(not _Skins.can_load_glb("res://assets/kaykit/inexistente.glb"), "can_load_glb rejeita KayKit inexistente sem erro")

	# 4. SaveManager._sanitize() normaliza classes em PT-BR e descarta eq/talentos inválidos
	var save := root.get_node_or_null("SaveManager")
	check(save != null, "SaveManager autoload presente")
	if save != null:
		var orig_backup: Dictionary = save.save_data.duplicate(true)
		save.save_data["classe"] = "Troiano"
		save.save_data["eq"] = {"arma": "string_invalida", "armadura": null, "anel": {"id": "a1", "nome": "Anel", "bonus": 3}}
		save.save_data["talentos"] = {"forca": "alto", "vitalidade": 2}
		save._sanitize()
		check(str(save.save_data["classe"]) == "trojan", "SaveManager normaliza 'Troiano' -> 'trojan'")
		check(save.save_data["eq"].has("anel") and not save.save_data["eq"].has("arma") and not save.save_data["eq"].has("armadura"), "SaveManager remove entradas inválidas em eq mantendo dicionários válidos")
		check(int(save.save_data["talentos"].get("vitalidade", 0)) == 2 and not save.save_data["talentos"].has("forca"), "SaveManager sanitiza talentos não numéricos")
		save.save_data["classe"] = "Taoísta"
		save._sanitize()
		check(str(save.save_data["classe"]) == "taoist", "SaveManager normaliza 'Taoísta' -> 'taoist'")
		save.save_data = orig_backup

	# 5. GameFlow.go_to_scene() lida com cena inexistente e evita crash
	var flow := root.get_node_or_null("GameFlow")
	check(flow != null and flow.has_method("go_to_scene"), "GameFlow.go_to_scene disponível")
	if flow != null:
		var err_bad: int = flow.go_to_scene("res://scenes/nao_existe_r13.tscn", false)
		await _wait(4)
		check(err_bad == OK or err_bad == ERR_FILE_NOT_FOUND, "go_to_scene trata cena inexistente com segurança (fallback para Menu)")

	# 6. SettingsUI abre modal Diagnóstico e fecha com ESC sem sair de Configurações
	change_scene_to_file("res://scenes/ui/Settings.tscn")
	await _wait(6)
	var diag_btn := current_scene.find_child("DiagnosticoBtn", true, false) as Button
	var diag_ov := current_scene.find_child("DiagnosticoOverlay", true, false) as Control
	check(diag_btn != null and diag_ov != null, "SettingsUI possui botão e modal de Diagnóstico")
	if diag_btn != null and diag_ov != null:
		diag_btn.emit_signal("pressed")
		await _wait(3)
		check(diag_ov.visible, "Clicar em Diagnóstico abre o modal")
		var dte := current_scene.find_child("DiagnosticoText", true, false) as TextEdit
		check(dte != null and dte.text.contains("DIAGNÓSTICO DO SISTEMA"), "Modal de Diagnóstico exibe relatório preenchido")
		var ev := InputEventAction.new()
		ev.action = "ui_cancel"
		ev.pressed = true
		current_scene._unhandled_input(ev)
		await _wait(2)
		check(not diag_ov.visible and current_scene.scene_file_path.ends_with("Settings.tscn"), "ESC fecha modal de Diagnóstico permanecendo em Configurações")

	# 7. Fluxo completo Menu -> Lobby -> Combate (5 classes, Fases 1-4 + Infinito) -> Telemetria Diagnóstico -> Forja -> Bolsa
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await _wait(4)
	check(current_scene != null and current_scene.scene_file_path.ends_with("MainMenu.tscn"), "MainMenu carregado")

	var combos := [
		["warrior", 1, false],
		["trojan", 2, false],
		["archer", 3, false],
		["taoist", 4, false],
		["ninja", 1, true],
	]
	var all_combats_ok := true
	for c in combos:
		save.save_data["classe"] = c[0]
		if c[2]:
			flow.start_endless()
		else:
			flow.start_stage(c[1])
		flow.go_to_scene("res://scenes/combat/Combat.tscn", false)
		await _wait(8)
		var pl := get_nodes_in_group("player")
		if pl.size() != 1:
			all_combats_ok = false
			break
		var p = pl[0]
		var has_col := false
		for ch in p.get_children():
			if ch is CollisionShape3D:
				has_col = true
				break
		if not has_col or float(p.max_health) <= 0.0:
			all_combats_ok = false
			break
	check(all_combats_ok, "Combate inicia com sucesso para todas as 5 classes (Fases 1-4 + Infinito) com colisão e HP válidos")
	check(not _Diag.last_combat_info.is_empty() and bool(_Diag.last_combat_info.get("player_ok", false)), "DiagnosticService registrou telemetria do último início de combate")

	# 8. Retorno Lobby -> Forja -> Bolsa -> Equipamentos
	var post_ok := true
	for sc in ["res://scenes/lobby/Lobby.tscn", "res://scenes/forge/Forge.tscn", "res://scenes/ui/Bag.tscn", "res://scenes/ui/Equipment.tscn"]:
		flow.go_to_scene(sc, false)
		await _wait(5)
		if current_scene == null or current_scene.scene_file_path != sc:
			post_ok = false
			break
	check(post_ok, "Transição pós-combate Lobby -> Forja -> Bolsa -> Equipamentos sem soft-lock")

	# 9. AudioManager resiliente com todos os cues e faixas
	var audio := root.get_node_or_null("Audio")
	check(audio != null, "AudioManager autoload presente")
	if audio != null:
		var before_cnt := int(audio.played_count)
		audio.play_sfx("hit")
		audio.play_sfx("boss_fury")
		audio.play_music("emperor", 0.1)
		check(int(audio.played_count) >= before_cnt + 2 and str(audio.current_music_track) == "emperor", "AudioManager processa cues e trilha emperor sem erro")

	# 10. Progression resiste a nível extremo / XP massivo sem overflow nem loop infinito
	var prog := root.get_node_or_null("Progression")
	if prog != null:
		var old_lv: int = prog.level
		var old_xp: int = prog.xp
		var old_next: int = prog.xp_to_next
		prog.add_xp(50000000)
		check(prog.level <= 99 and prog.xp_to_next > 0 and prog.xp_to_next <= 1000000, "Progression resiste a nível extremo e XP massivo sem overflow")
		prog.level = old_lv
		prog.xp = old_xp
		prog.xp_to_next = old_next
		prog._sync_save(false)

	print("RESULTADO RODADA13: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
