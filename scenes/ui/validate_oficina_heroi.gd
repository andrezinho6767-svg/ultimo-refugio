extends SceneTree
## Valida o Lobby Altar e os overlays Oficina / Herói ligados aos botões existentes.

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
		"res://scripts/ui/HeroPanel.gd",
		"res://scripts/ui/LobbyPainelRouter.gd",
		"res://scripts/ui/IconeMaterialCatalogo.gd",
		"res://scenes/ui/Oficina.tscn",
		"res://scenes/ui/HeroPanel.tscn",
		"res://scenes/lobby/Lobby.tscn",
		"res://themes/painel_overlay.tres",
	]:
		check(ResourceLoader.exists(path) and load(path) != null, "Recurso carrega: %s" % path)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(24)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby Altar carregou")
	check(lobby != null and lobby.get_node_or_null("Hero") != null, "Herói 3D do altar presente")
	check(lobby != null and lobby.get_node_or_null("LobbyTabs") != null, "LobbyTabs AR presente")
	check(lobby != null and lobby.find_child("NavTopBar", true, false) != null, "Faixa de recursos do topo presente")
	check(lobby != null and lobby.find_child("NavTab_jogar", true, false) == null, "Abas superiores de navegação ausentes")
	check(lobby != null and lobby.find_child("NavBottomHud", true, false) == null, "Barra inferior ausente")
	check(lobby != null and lobby.find_child("Tab_heroi", true, false) != null, "Medalhão AR Herói presente")
	check(lobby != null and lobby.find_child("Tab_loja", true, false) != null, "Medalhão AR Loja presente")
	check(lobby != null and lobby.find_child("Tab_ferreiro", true, false) != null, "Medalhão AR Ferreiro presente")
	var router := lobby.get_node_or_null("LobbyPainelRouter") if lobby != null else null
	check(router != null, "LobbyPainelRouter presente")
	if router == null:
		_finish()
		return

	var rotas: Variant = router.call("rotas_unificacao")
	check(rotas is Dictionary and bool(((rotas as Dictionary).get("loja", {}) as Dictionary).get("ativo", false)), "Rota da Loja ativa no medalhão existente")
	check(rotas is Dictionary and bool(((rotas as Dictionary).get("heroi", {}) as Dictionary).get("ativo", false)), "Rota do Herói ativa")
	check(rotas is Dictionary and bool(((rotas as Dictionary).get("oficina", {}) as Dictionary).get("ativo", false)), "Rota da Oficina ativa")

	var loja_btn := lobby.find_child("Tab_loja", true, false) as Button
	check(loja_btn != null, "Medalhão Loja encontrado")
	if loja_btn != null:
		loja_btn.pressed.emit()
	await _wait(10)
	check(lobby.find_child("OficinaPanel", true, false) == null, "LOJA não abre a Oficina")
	var loja := lobby.find_child("LojaMercadoPanel", true, false)
	check(loja != null, "Medalhão Loja abre o painel Loja")
	check(lobby.get_node_or_null("Hero") != null, "Altar permanece com a Loja aberta")
	router.call("close_panel", "loja")
	await create_timer(0.22).timeout

	var heroi_btn := lobby.find_child("Tab_heroi", true, false) as Button
	if heroi_btn != null:
		heroi_btn.pressed.emit()
	else:
		router.call("open_heroi")
	await _wait(12)
	var heroi := lobby.find_child("HeroPanel", true, false)
	check(heroi != null, "HERÓI abre o painel Herói sobre o altar")
	check(lobby.find_child("NavOuro", true, false) != null, "Contadores continuam visíveis com o Herói aberto")
	var alpha_heroi := _alpha_do_painel(heroi, "HeroShell")
	check(alpha_heroi >= 0.65 and alpha_heroi <= 0.75, "Herói com fundo ~0.7 (%.2f)" % alpha_heroi)
	router.call("open_heroi")
	await _wait(3)
	heroi = lobby.find_child("HeroPanel", true, false)
	check(lobby.find_children("HeroPanel", "Control", true, false).size() == 1, "Reabrir Herói não duplica o painel")
	var back_heroi := heroi.find_child("HeroClose", true, false) as Button if heroi != null else null
	check(back_heroi != null, "Herói tem botão Fechar")
	if back_heroi != null:
		back_heroi.pressed.emit()
		await create_timer(0.22).timeout
	check(lobby.find_child("HeroPanel", true, false) == null, "Fechar devolve o altar")

	router.call("open_oficina", "pedras")
	await _wait(8)
	var oficina := lobby.find_child("OficinaPanel", true, false)
	check(oficina != null, "Oficina abre sobre o altar")
	check(oficina != null and oficina.find_child("Aba_pedras", true, false) != null, "Oficina tem aba Pedras")
	check(oficina != null and oficina.find_child("Aba_gemas", true, false) != null, "Oficina tem aba Gemas")
	check(oficina != null and oficina.find_child("Aba_materiais", true, false) != null, "Oficina tem aba Materiais")
	check(oficina != null and oficina.find_child("Item_pedra_1", true, false) != null, "Aba Pedras mostra Pedra +1")
	var card := oficina.find_child("Item_pedra_1", true, false) if oficina != null else null
	var tem_icone := false
	if card != null:
		for child in card.find_children("*", "TextureRect", true, false):
			if (child as TextureRect).texture != null:
				tem_icone = true
	check(tem_icone, "Pedra +1 mostra ícone")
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
	oficina = lobby.find_child("OficinaPanel", true, false)
	var voltar := oficina.find_child("OficinaVoltar", true, false) as Button if oficina != null else null
	check(voltar != null, "Oficina tem botão Voltar")
	if voltar != null:
		voltar.pressed.emit()
		await create_timer(0.22).timeout
	check(lobby.find_child("OficinaPanel", true, false) == null, "Voltar fecha a Oficina")
	check(str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Fechar painéis mantém o Lobby Altar")
	check(lobby.find_child("Tab_heroi", true, false) != null, "Medalhões AR continuam no altar depois de fechar")

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
