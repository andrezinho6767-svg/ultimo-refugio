extends SceneTree
## Valida barra de navegação, HUD, câmera orbital e o painel JOGAR > Modos.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Catalog := preload("res://ui/modos/modos_catalog.gd")
const Nav := preload("res://ui/nav/nav_catalog.gd")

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
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Painel de modos usa alpha 0.30")
	check(FileAccess.file_exists("res://docs/referencias/p8_jogar_modos.png"), "Referência p8 em docs/referencias")
	check(ResourceLoader.exists("res://assets/icons/r/modo_torre.webp"), "Ícone da Torre existe")
	check(ResourceLoader.exists("res://assets/icons/r/modo_ascensao.webp"), "Ícone da Ascensão existe")
	check(ResourceLoader.exists("res://assets/icons/r/modo_arena.webp"), "Ícone da Arena existe")
	check(ResourceLoader.exists("res://assets/icons/r/modo_titan.webp"), "Ícone do Titã existe")
	check(Catalog.cena_do_modo("campanha").ends_with("Combat.tscn") or Catalog.cena_do_modo("campanha").ends_with("StageSelect.tscn"), "Campanha resolve cena existente")
	check(Catalog.cena_do_modo("mundo") == "", "Mundo Aberto sem cena própria")
	check(Catalog.cena_do_modo("titan") == "", "Titã sem cena própria")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(18)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby carregou")
	check(lobby != null and lobby.get_node_or_null("CameraOrbital") != null, "Câmera orbital presente")
	check(lobby != null and lobby.get_node_or_null("NavHudBoot") != null, "Boot de navegação presente")
	check(lobby != null and lobby.find_child("NavTopBar", true, false) != null, "Faixa de recursos presente")
	check(lobby != null and lobby.find_child("NavBottomHud", true, false) == null, "Barra inferior removida")
	check(lobby != null and lobby.find_child("NavTab_jogar", true, false) == null, "Abas superiores removidas")
	check(lobby != null and lobby.find_child("NavLutar", true, false) == null, "Botão Lutar removido")
	check(lobby != null and lobby.find_child("NavAbrirModos", true, false) == null, "Submenu Modos removido")
	check(lobby != null and lobby.find_child("Tab_jogar", true, false) != null, "Medalhão Jogar presente")
	check(lobby != null and lobby.find_child("Tab_acampamento", true, false) == null, "Medalhão Acampamento duplicado removido")
	check(lobby != null and lobby.find_child("Tab_diario", true, false) != null, "Medalhão Diário presente")
	var hero := lobby.get_node_or_null("Hero") if lobby != null else null
	check(hero != null, "Herói do altar presente")

	var tabs := lobby.get_node_or_null("LobbyTabs") if lobby != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "jogar")
		await _wait(8)
		var modos := tabs.find_child("ModosPanel", true, false) as Control
		check(modos != null, "Aba JOGAR abre os Modos")
		check(current_scene != null and str(current_scene.scene_file_path).ends_with("Lobby.tscn"), "Modos abrem sobre o Lobby")
		var shell := modos.find_child("ModosShell", true, false) as PanelContainer if modos != null else null
		if shell != null:
			var sb := shell.get_theme_stylebox("panel")
			var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
			check(alpha <= 0.35 and alpha >= 0.25, "Painel de modos ~30%% (%.2f)" % alpha)
		else:
			check(false, "Casca do painel de modos")
		check(modos != null and modos.find_child("Sub_modos", true, false) != null, "Sub-aba Modos")
		check(modos != null and modos.find_child("Sub_torre", true, false) != null, "Sub-aba Torre do Abismo")
		check(modos != null and modos.find_child("Card_campanha", true, false) != null, "Card Campanha")
		check(modos != null and modos.find_child("Card_titan", true, false) != null, "Card Titã Imortal")
		check(modos != null and modos.find_child("Card_mundo", true, false) != null, "Card Mundo Aberto")
		check(modos != null and modos.find_child("Card_ascensao", true, false) != null, "Card Ascensão")
		check(modos != null and modos.find_child("Card_sobrevivencia", true, false) != null, "Card Sobrevivência")
		check(modos != null and modos.find_child("Card_arena", true, false) != null, "Card Arena")
		check(modos != null and modos.find_child("Card_espiritual", true, false) != null, "Card Arena Espiritual")
		check(modos != null and modos.find_child("Cenario_floresta", true, false) != null, "Cenário Floresta")
		check(modos != null and modos.find_child("Cenario_campo", true, false) != null, "Cenário Campo de batalha")
		var explorar := modos.find_child("ModoBtn_mundo_explorar", true, false) as Button if modos != null else null
		check(explorar != null and explorar.text.contains("5"), "Explorar mostra custo 5")
		if explorar != null:
			explorar.emit_signal("pressed")
			await _wait(2)
			var status := modos.find_child("ModosStatus", true, false) as Label
			check(status != null and status.text.contains("Em breve"), "Explorar sem API de energia mostra Em breve")
		var titan := modos.find_child("ModoBtn_titan", true, false) as Button if modos != null else null
		if titan != null:
			titan.emit_signal("pressed")
			await _wait(2)
			var status2 := modos.find_child("ModosStatus", true, false) as Label
			check(status2 != null and status2.text.contains("Em breve"), "Titã sem cena mostra Em breve")
		var campanha := modos.find_child("ModoBtn_campanha", true, false) as Button if modos != null else null
		check(campanha != null and campanha.text == "Lutar", "Campanha tem botão Lutar")
		tabs.call("close_tab")
		await _wait(4)
		check(tabs.find_child("ModosPanel", true, false) == null, "Fechar remove o painel de modos")

	var eco := root.get_node_or_null("EconomyManager")
	var ids: Array = []
	if eco != null and eco.has_method("currency_ids"):
		ids = eco.call("currency_ids")
	check(not ids.has("energia"), "EconomyManager ainda não registra energia")
	check(not Nav.pode_gastar_energia_modo(root), "Sem API de gasto de energia por modo")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
