extends SceneTree
## Valida a ligação Lobby → Oficina (abas) e Herói, fechamento e transparência.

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
	var theme := Tema.shared_theme()
	check(theme != null, "Theme painel_overlay carrega")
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
		check(ResourceLoader.exists(path), "Recurso existe: %s" % path)
		var loaded: Variant = load(path)
		check(loaded != null, "Recurso carrega: %s" % path)

	var oficina_packed := load("res://scenes/ui/Oficina.tscn") as PackedScene
	var heroi_packed := load("res://scenes/ui/Heroi.tscn") as PackedScene
	check(oficina_packed != null, "Oficina.tscn instancia PackedScene")
	check(heroi_packed != null, "Heroi.tscn instancia PackedScene")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby carregou")
	var router := lobby.get_node_or_null("LobbyPainelRouter") if lobby != null else null
	check(router != null, "LobbyPainelRouter presente")
	check(lobby != null and lobby.find_child("NavTab_loja", true, false) != null, "Botão LOJA presente")
	check(lobby != null and lobby.find_child("NavTab_heroi", true, false) != null, "Botão HERÓI presente")
	if router == null:
		_finish()
		return

	router.call("open_oficina", "pedras")
	await _wait(6)
	var oficina := lobby.find_child("OficinaPanel", true, false)
	check(oficina != null, "LOJA/Oficina abre o painel Oficina")
	check(oficina != null and oficina.find_child("Aba_pedras", true, false) != null, "Oficina tem aba Pedras")
	check(oficina != null and oficina.find_child("Aba_gemas", true, false) != null, "Oficina tem aba Gemas")
	check(oficina != null and oficina.find_child("Aba_materiais", true, false) != null, "Oficina tem aba Materiais")
	check(oficina != null and oficina.find_child("Item_pedra_1", true, false) != null, "Aba Pedras mostra Pedra +1")
	check(oficina != null and oficina.find_child("Item_dragao_g0", true, false) == null, "Aba Pedras não mistura Gemas")
	var ativa := oficina.find_child("OficinaAbaAtiva", true, false) as Label if oficina != null else null
	check(ativa != null and ativa.text.contains("Pedras"), "Aba ativa visível em Pedras")
	var alpha_oficina := _alpha_do_painel(oficina, "OficinaShell")
	check(alpha_oficina >= 0.65 and alpha_oficina <= 0.75, "Oficina com fundo ~0.7 (%.2f)" % alpha_oficina)

	if oficina != null and oficina.has_method("mostrar_aba"):
		oficina.call("mostrar_aba", "gemas")
		await _wait(3)
		check(str(oficina.call("aba_atual")) == "gemas", "Troca interna para Gemas")
		check(oficina.find_child("Item_dragao_g0", true, false) != null, "Aba Gemas mostra Dragão I")
		check(oficina.find_child("Item_pedra_1", true, false) == null, "Aba Gemas esconde Pedras")
		ativa = oficina.find_child("OficinaAbaAtiva", true, false) as Label
		check(ativa != null and ativa.text.contains("Gemas"), "Aba ativa visível em Gemas")
		var aba_gemas := oficina.find_child("Aba_gemas", true, false) as Button
		check(aba_gemas != null and bool(aba_gemas.get_meta("aba_ativa", false)), "Botão Gemas marcado como ativo")

		oficina.call("mostrar_aba", "materiais")
		await _wait(3)
		check(str(oficina.call("aba_atual")) == "materiais", "Troca interna para Materiais")
		check(oficina.find_child("Item_perola", true, false) != null, "Aba Materiais mostra Pérola")
		check(oficina.find_child("Item_dragao_g0", true, false) == null, "Aba Materiais esconde Gemas")
		ativa = oficina.find_child("OficinaAbaAtiva", true, false) as Label
		check(ativa != null and ativa.text.contains("Materiais"), "Aba ativa visível em Materiais")

	router.call("open_oficina", "pedras")
	await _wait(3)
	var oficinas := lobby.find_children("OficinaPanel", "Control", true, false)
	check(oficinas.size() == 1, "Reabrir Oficina não duplica o painel (%d)" % oficinas.size())

	var voltar := oficina.find_child("OficinaVoltar", true, false) as Button if oficina != null else null
	check(voltar != null, "Oficina tem botão Voltar")
	if voltar != null:
		voltar.pressed.emit()
		await _wait(4)
	check(lobby.find_child("OficinaPanel", true, false) == null, "Voltar fecha a Oficina")

	router.call("open_heroi")
	await _wait(16)
	var heroi := lobby.find_child("HeroiPanel", true, false)
	check(heroi != null, "HERÓI abre o painel Herói")
	check(heroi != null and heroi.find_child("CharacterEquipment", true, false) != null, "Herói reusa CharacterEquipment")
	check(heroi != null and heroi.find_child("BackBtn", true, false) != null, "Herói tem botão Voltar")
	var alpha_heroi := _alpha_do_painel(heroi, "Shell")
	check(alpha_heroi >= 0.65 and alpha_heroi <= 0.75, "Herói com fundo ~0.7 (%.2f)" % alpha_heroi)

	router.call("open_heroi")
	await _wait(3)
	var herois := lobby.find_children("HeroiPanel", "Control", true, false)
	check(herois.size() == 1, "Reabrir Herói não duplica o painel (%d)" % herois.size())

	router.call("open_oficina", "gemas")
	await _wait(6)
	check(lobby.find_child("HeroiPanel", true, false) == null, "Abrir Oficina fecha o Herói")
	check(lobby.find_child("OficinaPanel", true, false) != null, "Oficina abre depois do Herói")
	oficina = lobby.find_child("OficinaPanel", true, false)
	check(oficina != null and str(oficina.call("aba_atual")) == "gemas", "Oficina pode abrir direto em Gemas")

	router.call("close_panel", "")
	await _wait(4)
	check(lobby.find_child("OficinaPanel", true, false) == null, "close_panel fecha a Oficina")
	check(lobby.find_child("HeroiPanel", true, false) == null, "close_panel deixa o Herói fechado")
	check(str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Fechar painéis mantém o Lobby")

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
