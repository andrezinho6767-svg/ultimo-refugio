extends SceneTree
## Valida o Lobby Altar intacto e os overlays Oficina / Herói.

const Tema := preload("res://scripts/ui/PainelTema.gd")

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


func _alpha_do_painel(panel: Node, shell_name: String) -> float:
	if panel == null:
		return -1.0
	var shell := panel.find_child(shell_name, true, false) as Control
	if shell == null:
		return -1.0
	var sb := shell.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		return (sb as StyleBoxFlat).bg_color.a
	return -1.0


func _run() -> void:
	check(absf(Tema.PANEL_ALPHA - 0.70) < 0.001, "Tema dos painéis usa alpha 0.70")
	var box := Tema.panel_box()
	check(box != null and absf(box.bg_color.a - 0.70) < 0.02, "StyleBox do painel com alpha ~0.7")

	for path in [
		"res://scripts/ui/PainelTema.gd",
		"res://scripts/ui/OficinaCatalogo.gd",
		"res://scripts/ui/OficinaPanel.gd",
		"res://scripts/ui/HeroiPanel.gd",
		"res://scripts/ui/LobbyPainelRouter.gd",
		"res://scenes/ui/Oficina.tscn",
		"res://scenes/ui/Heroi.tscn",
		"res://scenes/lobby/Lobby.tscn",
		"res://themes/painel_overlay.tres",
	]:
		check(ResourceLoader.exists(path) and load(path) != null, "Recurso carrega: %s" % path)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby Altar carregou")
	check(lobby != null and lobby.get_node_or_null("Hero") != null, "Herói 3D do altar presente")
	check(lobby != null and lobby.get_node_or_null("LobbyTabs") != null, "LobbyTabs AR presente")
	check(lobby != null and lobby.find_child("NavTopBar", true, false) != null, "Barra superior do Lobby presente")
	check(lobby != null and lobby.find_child("Tab_heroi", true, false) != null, "Medalhão AR Herói presente")
	check(lobby != null and lobby.find_child("Tab_loja", true, false) != null, "Medalhão AR Loja presente")
	check(lobby != null and lobby.find_child("Tab_ferreiro", true, false) != null, "Medalhão AR Ferreiro presente")
	check(lobby != null and lobby.find_child("NavTab_loja", true, false) != null, "Botão LOJA presente")
	check(lobby != null and lobby.find_child("NavTab_heroi", true, false) != null, "Botão HERÓI presente")
	var router := lobby.get_node_or_null("LobbyPainelRouter") if lobby != null else null
	check(router != null, "LobbyPainelRouter presente")
	if router == null:
		_finish()
		return

	var rotas: Variant = router.call("rotas_unificacao")
	check(rotas is Dictionary and (rotas as Dictionary).has("loja"), "Mapa de unificação inclui Loja")
	check(rotas is Dictionary and not bool(((rotas as Dictionary).get("loja", {}) as Dictionary).get("ativo", true)), "Rota da Loja fica preparada, sem sequestrar o botão")
	check(rotas is Dictionary and bool(((rotas as Dictionary).get("heroi", {}) as Dictionary).get("ativo", false)), "Rota do Herói ativa nesta branch")
	check(rotas is Dictionary and bool(((rotas as Dictionary).get("oficina", {}) as Dictionary).get("ativo", false)), "Rota da Oficina ativa nesta branch")

	var loja_btn := lobby.find_child("NavTab_loja", true, false) as Button
	check(loja_btn != null and not loja_btn.has_meta("painel_router_wired"), "LOJA não foi reescrito pelo roteador")
	var tabs := lobby.get_node_or_null("LobbyTabs")
	if tabs != null:
		tabs.call("open_tab", "loja")
		await _wait(6)
		check(lobby.find_child("OficinaPanel", true, false) == null, "LOJA não abre a Oficina")
		var tab_panel := tabs.find_child("TabPanel", true, false) as CanvasItem
		check(tab_panel != null and tab_panel.visible, "LOJA continua abrindo o painel original da Loja")
		tabs.call("close_tab")
		await _wait(3)

	var heroi_btn := lobby.find_child("NavTab_heroi", true, false) as Button
	if heroi_btn != null:
		heroi_btn.pressed.emit()
	else:
		router.call("open_heroi")
	await _wait(16)
	var heroi := lobby.find_child("HeroiPanel", true, false)
	check(heroi != null, "HERÓI abre o painel Herói sobre o altar")
	check(heroi != null and heroi.find_child("CharacterEquipment", true, false) != null, "Herói reusa CharacterEquipment")
	check(lobby.find_child("NavTopBar", true, false) != null, "Altar/HUD continua visível com o Herói aberto")
	var alpha_heroi := _alpha_do_painel(heroi, "Shell")
	check(alpha_heroi >= 0.65 and alpha_heroi <= 0.75, "Herói com fundo ~0.7 (%.2f)" % alpha_heroi)
	router.call("open_heroi")
	await _wait(3)
	check(lobby.find_children("HeroiPanel", "Control", true, false).size() == 1, "Reabrir Herói não duplica o painel")
	var back_heroi := heroi.find_child("BackBtn", true, false) as Button if heroi != null else null
	check(back_heroi != null, "Herói tem botão Voltar")
	if back_heroi != null:
		back_heroi.pressed.emit()
		await _wait(4)
	check(lobby.find_child("HeroiPanel", true, false) == null, "Voltar fecha o Herói e devolve o altar")

	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(8)
	var abrir := lobby.find_child("AbrirOficina", true, false) as Button
	check(abrir != null, "Forja existente tem o botão AbrirOficina")
	if abrir != null:
		abrir.pressed.emit()
		await _wait(8)
	var oficina := lobby.find_child("OficinaPanel", true, false)
	check(oficina != null, "AbrirOficina abre a Oficina nova sobre o altar")
	check(oficina != null and oficina.find_child("Aba_pedras", true, false) != null, "Oficina tem aba Pedras")
	check(oficina != null and oficina.find_child("Aba_gemas", true, false) != null, "Oficina tem aba Gemas")
	check(oficina != null and oficina.find_child("Aba_materiais", true, false) != null, "Oficina tem aba Materiais")
	check(oficina != null and oficina.find_child("Item_pedra_1", true, false) != null, "Aba Pedras mostra Pedra +1")
	var alpha_oficina := _alpha_do_painel(oficina, "OficinaShell")
	check(alpha_oficina >= 0.65 and alpha_oficina <= 0.75, "Oficina com fundo ~0.7 (%.2f)" % alpha_oficina)
	check(lobby.get_node_or_null("Hero") != null, "Herói 3D permanece com a Oficina aberta")

	if oficina != null and oficina.has_method("mostrar_aba"):
		oficina.call("mostrar_aba", "gemas")
		await _wait(3)
		check(str(oficina.call("aba_atual")) == "gemas", "Troca interna para Gemas")
		check(oficina.find_child("Item_dragao_g0", true, false) != null, "Aba Gemas mostra Dragão I")
		oficina.call("mostrar_aba", "materiais")
		await _wait(3)
		check(str(oficina.call("aba_atual")) == "materiais", "Troca interna para Materiais")
		check(oficina.find_child("Item_perola", true, false) != null, "Aba Materiais mostra Pérola")

	router.call("open_oficina", "pedras")
	await _wait(3)
	check(lobby.find_children("OficinaPanel", "Control", true, false).size() == 1, "Reabrir Oficina não duplica o painel")
	var voltar := oficina.find_child("OficinaVoltar", true, false) as Button if oficina != null else null
	if voltar == null:
		oficina = lobby.find_child("OficinaPanel", true, false)
		voltar = oficina.find_child("OficinaVoltar", true, false) as Button if oficina != null else null
	check(voltar != null, "Oficina tem botão Voltar")
	if voltar != null:
		voltar.pressed.emit()
		await _wait(4)
	check(lobby.find_child("OficinaPanel", true, false) == null, "Voltar fecha a Oficina")
	check(str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Fechar painéis mantém o Lobby Altar")
	check(lobby.find_child("Tab_heroi", true, false) != null, "Medalhões AR continuam no altar depois de fechar")

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
