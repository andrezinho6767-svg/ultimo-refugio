extends SceneTree
## Confere o roteamento das abas Habilidades, Missões, Loteria e Ranking.
## Sem as factories dos PRs #26/#28, as 4 abas caem no painel antigo.
## Com as factories presentes, as 4 abas abrem os overlays novos.

const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

const ROUTES := [
	{
		"id": "habilidades",
		"factory": "res://ui/skills/skills_factory.gd",
		"overlay": "SkillsPanel",
		"tip": "4 slots, níveis e skill points",
		"glyph": "✧",
	},
	{
		"id": "missoes",
		"factory": "res://ui/missions/missions_factory.gd",
		"overlay": "MissionsPanel",
		"tip": "Diárias, história e semanais",
		"glyph": "☑",
	},
	{
		"id": "loteria",
		"factory": "res://ui/lottery/lottery_factory.gd",
		"overlay": "LotteryPanel",
		"tip": "Caixas com cristais",
		"glyph": "◇",
	},
	{
		"id": "ranking",
		"factory": "res://ui/ranking/ranking_factory.gd",
		"overlay": "RankingPanel",
		"tip": "Ranking de Poder, Torre e set",
		"glyph": "★",
	},
]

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
	var tabs_script := load("res://ui/lobby/lobby_tabs.gd") as GDScript
	check(tabs_script != null, "lobby_tabs.gd carrega sem erro de parse")
	var catalog_script := load("res://ui/lobby/lobby_tab_catalog.gd") as GDScript
	check(catalog_script != null, "lobby_tab_catalog.gd carrega sem erro de parse")

	for route in ROUTES:
		var spec := Catalog.tab_by_id(String(route["id"]))
		check(not spec.is_empty(), "Catálogo tem a aba %s" % route["id"])
		check(String(spec.get("label", "")) != "", "Aba %s tem título" % route["id"])
		check(String(spec.get("tip", "")) == String(route["tip"]), "Aba %s descreve o painel novo" % route["id"])
		check(String(spec.get("glyph", "")) == String(route["glyph"]), "Aba %s atualiza o ícone" % route["id"])
		check(String(spec.get("tip", "")) != "Sorteio com ouro", "Aba %s não usa a descrição antiga de ouro" % route["id"])

	var factories_ready := true
	for route in ROUTES:
		if not ResourceLoader.exists(String(route["factory"])):
			factories_ready = false
	print("MODE: " + ("overlays" if factories_ready else "fallback"))

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby carregou")
	var tabs := lobby.get_node_or_null("LobbyTabs") if lobby != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs == null:
		_finish()
		return

	for route in ROUTES:
		var tab_id := String(route["id"])
		var overlay_name := String(route["overlay"])
		tabs.call("open_tab", tab_id)
		await _wait(6)
		var panel := tabs.find_child("TabPanel", true, false) as CanvasItem
		var overlay := tabs.find_child(overlay_name, true, false)
		if factories_ready:
			check(overlay != null, "Aba %s abre o overlay %s" % [tab_id, overlay_name])
			check(panel == null or not panel.visible, "Aba %s não mostra o painel antigo" % tab_id)
		else:
			check(overlay == null, "Aba %s não instancia overlay ausente" % tab_id)
			check(panel != null and panel.visible, "Aba %s cai no painel antigo" % tab_id)
			var body := tabs.find_child("TabBody", true, false) as RichTextLabel
			check(body != null and body.text.strip_edges() != "", "Aba %s preenche o painel antigo" % tab_id)
		tabs.call("close_tab")
		await _wait(3)
		overlay = tabs.find_child(overlay_name, true, false)
		panel = tabs.find_child("TabPanel", true, false) as CanvasItem
		check(overlay == null, "Voltar fecha o overlay de %s" % tab_id)
		check(panel == null or not panel.visible, "Voltar fecha o painel de %s" % tab_id)

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
