extends SceneTree
## Valida o tutorial visual da primeira forja, loteria e missão.

const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Prefs := preload("res://ui/tutorial/tutorial_prefs.gd")

var passed := 0
var failed := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	Prefs.limpar()
	check(not Prefs.ja_viu("forja", self), "Tutorial da forja começa pendente")
	check(not Prefs.ja_viu("loteria", self), "Tutorial da loteria começa pendente")
	check(not Prefs.ja_viu("missao", self), "Tutorial da missão começa pendente")
	check(not Prefs.gancho_existe(self, "forja"), "Sem gancho de sistema, a forja usa a sessão")
	check(FileAccess.file_exists("res://ui/tutorial/contrato_tutorial.md"), "Contrato do tutorial presente")
	var save := root.get_node_or_null("/root/SaveManager")
	var tinha_flag := false
	if save != null and save.get("save_data") is Dictionary:
		tinha_flag = (save.save_data as Dictionary).has("tutorial_forja_visto")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	ThemeBoot.ensure(self)
	await _wait(6)
	var boot := root.get_node_or_null("VisualThemeBoot")
	var tutorial := boot.get_node_or_null("TutorialBoot") if boot != null else null
	check(tutorial != null, "TutorialBoot sobe no Lobby")

	var tabs := current_scene.get_node_or_null("LobbyTabs")
	check(tabs != null, "LobbyTabs presente")
	if tabs != null and tutorial != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(16)
		var overlay := current_scene.find_child("TutorialOverlay", true, false)
		check(overlay != null and overlay.is_visible_in_tree(), "Primeira forja abre o tutorial")
		var titulo := overlay.find_child("TutorialTitulo", true, false) as Label if overlay != null else null
		check(titulo != null and titulo.text.contains("forja"), "Tutorial da forja tem título")
		var seguir := overlay.find_child("TutorialSeguir", true, false) as Button if overlay != null else null
		if seguir != null:
			seguir.emit_signal("pressed")
			await _wait(2)
			check(overlay.find_child("TutorialPasso", true, false) != null, "Seguir avança o passo")
		var pular := overlay.find_child("TutorialPular", true, false) as Button if overlay != null else null
		if pular != null:
			pular.emit_signal("pressed")
			await _wait(4)
		check(Prefs.ja_viu("forja", self), "Pular marca a forja como vista na sessão")
		if save != null and save.get("save_data") is Dictionary:
			check((save.save_data as Dictionary).has("tutorial_forja_visto") == tinha_flag, "Tutorial não escreve a flag no save")
		check(current_scene.find_child("TutorialOverlay", true, false) == null, "Tutorial da forja fecha")

		tabs.call("open_tab", "loteria")
		await _wait(16)
		overlay = current_scene.find_child("TutorialOverlay", true, false)
		check(overlay != null, "Primeira loteria abre o tutorial")
		titulo = overlay.find_child("TutorialTitulo", true, false) as Label if overlay != null else null
		check(titulo != null and titulo.text.contains("loteria"), "Tutorial da loteria tem título")
		pular = overlay.find_child("TutorialPular", true, false) as Button if overlay != null else null
		if pular != null:
			pular.emit_signal("pressed")
			await _wait(4)
		check(Prefs.ja_viu("loteria", self), "Pular marca a loteria como vista na sessão")

		tabs.call("open_tab", "missoes")
		await _wait(16)
		overlay = current_scene.find_child("TutorialOverlay", true, false)
		check(overlay != null, "Primeira missão abre o tutorial")
		titulo = overlay.find_child("TutorialTitulo", true, false) as Label if overlay != null else null
		check(titulo != null and titulo.text.contains("missão"), "Tutorial da missão tem título")
		pular = overlay.find_child("TutorialPular", true, false) as Button if overlay != null else null
		if pular != null:
			pular.emit_signal("pressed")
			await _wait(4)
		check(Prefs.ja_viu("missao", self), "Pular marca a missão como vista na sessão")

		tabs.call("open_tab", "ferreiro")
		await _wait(12)
		check(current_scene.find_child("TutorialOverlay", true, false) == null, "Forja já vista não reabre o tutorial")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
