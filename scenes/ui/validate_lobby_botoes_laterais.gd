extends SceneTree
## Confere medalhões laterais, ícones e abertura dos painéis sobre o Lobby Altar.

const Icones := preload("res://scripts/ui/IconeMaterialCatalogo.gd")

var passes := 0
var fails := 0

const LATERAIS := [
	"jogar", "heroi", "habilidades", "trajes", "set", "mochila", "ferreiro", "forja_espiritual",
	"loja", "moedas", "loteria", "diario", "missoes", "cronicas", "ranking", "contas",
]

const ABRE := {
	"jogar": "ModosJogoPanel",
	"heroi": "HeroPanel",
	"loja": "LojaMercadoPanel",
	"mochila": "MochilaPanel",
	"habilidades": "HabilidadesPanelNovo",
	"ferreiro": "ForjaPanel",
	"forja_espiritual": "ForjaPanel",
}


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
	check(Icones.textura("pedra_1") != null, "Ícone da Pedra +1 resolve")
	check(Icones.textura("dragao", 0) != null, "Ícone da Gema do Dragão I resolve")
	check(Icones.textura("perola") != null, "Ícone da Pérola resolve")
	check(Icones.textura("pedra_encaixada") != null, "Ícone da Pedra Encaixada resolve")
	check(Icones.textura("frag_menor") != null, "Fragmento Menor usa frit0")
	check(Icones.textura("frag_medio") != null, "Fragmento Médio usa frit1")
	check(Icones.textura("frag_maior") != null, "Fragmento Maior usa frit2")
	check(Icones.caminho("frag_menor").ends_with("frit0.webp"), "Fragmento Menor aponta para frit0")
	check(Icones.textura("pocao_vida") != null, "Poção de Vida tem ícone variante")
	check(Icones.textura("dragao", 4) != null, "Gema grau 4 usa variante da família")
	for tab_id in LATERAIS:
		check(Icones.icone_botao_lobby(tab_id) != null, "Ícone do medalhão %s resolve" % tab_id)

	var fallbacks := Icones.ids_em_fallback()
	print("FALLBACKS: %s" % ", ".join(fallbacks))

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(28)
	var lobby := current_scene
	check(lobby != null and lobby.get_node_or_null("LobbyTabs") != null, "LobbyTabs original presente")
	check(lobby.find_child("NavTopBar", true, false) != null, "Faixa de recursos do topo presente")
	check(lobby.find_child("NavTab_jogar", true, false) == null, "Abas de navegação do topo removidas")
	check(lobby.find_child("NavAbrirModos", true, false) == null, "Submenu Modos removido")
	check(lobby.find_child("NavBottomHud", true, false) == null, "Barra inferior removida")
	check(lobby.find_child("NavLutar", true, false) == null, "Botão Lutar removido")
	check(lobby.find_child("NavOuro", true, false) != null, "Contador de ouro permanece")
	check(lobby.find_child("NavConfig", true, false) != null, "Botão de configurações permanece")
	var titulo_dup := false
	for label in lobby.find_children("*", "Label", true, false):
		if (label as Label).visible and "SANTU" in (label as Label).text:
			titulo_dup = true
	check(not titulo_dup, "Título duplicado do santuário ficou oculto")
	var barra_dup := lobby.find_child("TopARBar", true, false) as CanvasItem
	check(barra_dup == null or not barra_dup.visible, "Faixa duplicada do santuário ficou oculta")
	check(lobby.find_child("Tab_diario", true, false) != null, "Medalhão Diário presente")
	check(lobby.find_child("Tab_acampamento", true, false) == null, "Acampamento duplicado saiu para equilibrar 8 e 8")
	var arquivos := {}
	var repetido := false
	for tab_id in LATERAIS:
		var arquivo := Icones.arquivo_botao_lobby(tab_id)
		if arquivos.has(arquivo):
			repetido = true
		arquivos[arquivo] = tab_id
	check(not repetido and arquivos.size() == LATERAIS.size(), "Cada medalhão tem ícone próprio")
	check(lobby.find_child("TopDailyPill", true, false) == null or not (lobby.find_child("TopDailyPill", true, false) as CanvasItem).visible, "Chip Diário saiu do HUD")
	check(lobby.find_child("TopStagePill", true, false) == null or not (lobby.find_child("TopStagePill", true, false) as CanvasItem).visible, "Chip Fase saiu do HUD")
	check(lobby.find_child("LobbyPainelRouter", true, false) != null, "Roteador presente")
	check(lobby.find_child("MenuLateralNovo", true, false) == null, "Nenhum menu lateral novo")

	for tab_id in LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Button
		check(btn != null, "Medalhão Tab_%s existe" % tab_id)
		var icone := btn.find_child("IconeLobby", true, false) as TextureRect if btn != null else null
		check(icone != null and icone.texture != null, "Medalhão %s recebeu ícone" % tab_id)
		check(btn != null and btn.size.x >= 112.0, "Medalhão %s mantém tamanho legível" % tab_id)
		var cap := btn.get_node_or_null("Caption") as Label if btn != null else null
		check(cap != null and cap.get_theme_font_size("font_size") == 16, "Rótulo %s usa fonte 16" % tab_id)
		check(cap != null and cap.get_theme_constant("outline_size") == 3, "Rótulo %s usa contorno 3" % tab_id)
		check(btn != null and btn.get_node_or_null("MedalhaARFx") != null, "Medalhão %s usa MedalhaAR" % tab_id)

	var router := lobby.get_node_or_null("LobbyPainelRouter")
	for tab_id in ABRE.keys():
		var btn := lobby.find_child("Tab_" + str(tab_id), true, false) as Button
		if btn != null:
			btn.pressed.emit()
		await _wait(10)
		var painel_nome := str(ABRE[tab_id])
		var painel := lobby.find_child(painel_nome, true, false)
		check(painel != null and (painel as CanvasItem).visible, "Tab_%s abre %s" % [tab_id, painel_nome])
		check(lobby.get_node_or_null("Hero") != null, "Altar visível com %s aberto" % tab_id)
		check(lobby.find_child("Tab_jogar", true, false) != null, "Medalhões continuam com %s aberto" % tab_id)
		if painel != null:
			var foco := painel.get_viewport().gui_get_focus_owner() if painel.get_viewport() != null else null
			check(foco != null and painel.is_ancestor_of(foco), "Painel %s recebe foco ao abrir" % tab_id)
		if str(tab_id) == "forja_espiritual" and painel != null and painel.has_method("get_section"):
			check(str(painel.call("get_section")) == "compose", "Forja Espiritual abre na roda Compose")
			check(painel.find_child("RodaEspiritual", true, false) != null, "Forja Espiritual mostra a roda")
			check(painel.find_child("Roda_evolucao", true, false) != null, "Roda tem Evolução")
			check(painel.find_child("Roda_refino", true, false) != null, "Roda tem Refino")
		if str(tab_id) == "ferreiro" and painel != null and painel.has_method("get_section"):
			check(str(painel.call("get_section")) == "aprimorar", "Ferreiro abre no Aprimorar")
		if router != null:
			router.call("close_panel")
		await _wait(4)
		check(lobby.find_child(painel_nome, true, false) == null, "Fechar %s devolve o altar" % tab_id)

	var itens_btn := lobby.find_child("Tab_set", true, false) as Button
	check(itens_btn != null, "Medalhão Set existe para a tela de itens")
	if itens_btn != null:
		itens_btn.pressed.emit()
	await _wait(10)
	var tela_itens := lobby.find_child("MochilaPanel", true, false)
	check(tela_itens != null, "Set abre a tela de itens")
	check(tela_itens != null and tela_itens.find_child("AbaItens_meu_set", true, false) != null, "Tela de itens tem Meu Set")
	check(tela_itens != null and tela_itens.find_child("AbaItens_bag", true, false) != null, "Tela de itens tem Bag")
	if tela_itens != null and tela_itens.has_method("aba_itens"):
		check(str(tela_itens.call("aba_itens")) == "meu_set", "Set abre em Meu Set")
	if router != null:
		router.call("close_panel")
	await _wait(4)

	var mochila_btn := lobby.find_child("Tab_mochila", true, false) as Button
	if mochila_btn != null:
		mochila_btn.pressed.emit()
	await _wait(10)
	var bag := lobby.find_child("MochilaPanel", true, false)
	check(bag != null and bag.has_method("aba_itens") and str(bag.call("aba_itens")) == "bag", "Mochila abre a Bag")
	if router != null:
		router.call("close_panel")
	await _wait(4)

	var habilidades := lobby.find_child("Tab_habilidades", true, false) as Control
	var caption := habilidades.get_node_or_null("Caption") as Label if habilidades != null else null
	check(caption != null, "Rótulo Habilidades existe")
	if caption != null and lobby.get_viewport() != null:
		var limite := lobby.get_viewport().get_visible_rect().size.y
		check(caption.global_position.y + caption.size.y <= limite + 1.0, "Rótulo Habilidades cabe na tela")
		check(habilidades.position.y + habilidades.size.y <= limite + 1.0, "Medalhão Habilidades cabe na tela")

	var heroi_btn := lobby.find_child("Tab_heroi", true, false) as Button
	if heroi_btn != null:
		heroi_btn.pressed.emit()
	await _wait(10)
	var heroi := lobby.find_child("HeroPanel", true, false)
	var nivel := heroi.find_child("StatValue_nivel", true, false) as Label if heroi != null else null
	var vida := heroi.find_child("StatValue_vida", true, false) as Label if heroi != null else null
	var mana := heroi.find_child("StatValue_mana", true, false) as Label if heroi != null else null
	check(nivel != null and nivel.text != "", "Ficha do Herói mostra o nível")
	check(vida != null and vida.text.contains("/"), "Ficha do Herói mostra a vida")
	check(mana != null and mana.text.contains("/"), "Ficha do Herói mostra a mana")
	if router != null:
		router.call("close_panel")
	await _wait(4)

	var loteria := lobby.find_child("Tab_loteria", true, false) as Button
	check(loteria != null and not loteria.has_meta("painel_router_wired"), "Loteria permanece no fluxo original")

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
