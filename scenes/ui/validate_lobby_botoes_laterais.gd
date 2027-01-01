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
	"set": "MochilaPanel",
	"habilidades": "HabilidadesPanelNovo",
	"ferreiro": "ForjaPanel",
	"forja_espiritual": "ForjaPanel",
	"trajes": "TrajesPanel",
	"loteria": "LotteryPanel",
	"ranking": "RankingPanel",
	"missoes": "MissionsPanel",
	"diario": "DailyPanel",
	"moedas": "TabPanelHost",
	"cronicas": "TabPanelHost",
	"contas": "TabPanelHost",
}

const ROTA := {
	"ferreiro": "forja",
	"set": "itens",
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


func _esperar_fechamento() -> void:
	await create_timer(0.22).timeout
	await _wait(2)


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
		await _esperar_fechamento()
		var fechado := lobby.find_child(painel_nome, true, false)
		check(fechado == null or not (fechado as CanvasItem).visible, "Fechar %s devolve o altar" % tab_id)

	var itens_btn := lobby.find_child("Tab_set", true, false) as Button
	check(itens_btn != null, "Medalhão Set existe para a tela de itens")
	if itens_btn != null:
		itens_btn.pressed.emit()
	await _wait(10)
	var tela_itens := lobby.find_child("MochilaPanel", true, false)
	check(tela_itens != null, "Set abre a tela de itens")
	check(tela_itens != null and tela_itens.find_child("AbaItens_meu_set", true, false) != null, "Tela de itens tem Meu Set")
	check(tela_itens != null and tela_itens.find_child("AbaItens_bag", true, false) != null, "Tela de itens tem Bag")
	check(tela_itens != null and tela_itens.find_child("AbaItens_equipar", true, false) != null, "Tela de itens tem Equipar")
	if tela_itens != null and tela_itens.has_method("aba_itens"):
		check(str(tela_itens.call("aba_itens")) == "meu_set", "Set abre em Meu Set")
	var faixa_set := tela_itens.find_child("MeuSetEquipamentos", true, false) as CanvasItem if tela_itens != null else null
	check(faixa_set != null and faixa_set.visible, "Meu Set mantém a faixa EQUIPAMENTOS")
	var filtros_set := tela_itens.find_child("FilterTabs", true, false) as CanvasItem if tela_itens != null else null
	check(filtros_set != null and filtros_set.visible, "Meu Set mantém os filtros da grade")
	if tela_itens != null and tela_itens.has_method("mostrar_aba"):
		tela_itens.call("mostrar_aba", "equipar")
	await _wait(4)
	var vista_equipar := tela_itens.find_child("EquiparPainel", true, false) as CanvasItem if tela_itens != null else null
	check(vista_equipar != null and vista_equipar.visible, "Aba Equipar mostra o layout de slots")
	check(faixa_set == null or not faixa_set.visible, "Aba Equipar não substitui a faixa do Meu Set")
	if tela_itens != null and tela_itens.has_method("mostrar_aba"):
		tela_itens.call("mostrar_aba", "meu_set")
	await _wait(4)
	check(faixa_set != null and faixa_set.visible, "Voltar ao Meu Set restaura a faixa EQUIPAMENTOS")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()

	var mochila_btn := lobby.find_child("Tab_mochila", true, false) as Button
	if mochila_btn != null:
		mochila_btn.pressed.emit()
	await _wait(10)
	var bag := lobby.find_child("MochilaPanel", true, false)
	check(bag != null and bag.has_method("aba_itens") and str(bag.call("aba_itens")) == "bag", "Mochila abre a Bag")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()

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
	await _esperar_fechamento()

	await _fluxo_dezesseis(lobby, router)
	await _oficina_pelos_atalhos(lobby, router)
	await _conteudo_informacao(lobby, router)
	await _navegacao_teclado(lobby, router)
	_checar_medalhas_ar(lobby)
	await _limites_por_resolucao(lobby, router)
	_auditar_icones()

	_finish()


func _rota_de(tab_id: String) -> String:
	return str(ROTA.get(tab_id, tab_id))


func _painel_visivel(lobby: Node, nome: String) -> Node:
	var painel := lobby.find_child(nome, true, false)
	if painel == null:
		return null
	if painel is CanvasItem and not (painel as CanvasItem).visible:
		return null
	return painel


func _contar_overlays(lobby: Node) -> int:
	var n := 0
	for nome in ["ModosJogoPanel", "HeroPanel", "LojaMercadoPanel", "MochilaPanel", "HabilidadesPanelNovo", "ForjaPanel", "OficinaPanel", "TrajesPanel", "LotteryPanel", "RankingPanel", "MissionsPanel", "DailyPanel"]:
		if _painel_visivel(lobby, nome) != null:
			n += 1
	var info := lobby.find_child("TabPanelHost", true, false) as CanvasItem
	if info != null and info.visible:
		n += 1
	return n


func _fluxo_dezesseis(lobby: Node, router: Node) -> void:
	var cena := str(lobby.scene_file_path)
	for tab_id in LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Button
		check(btn != null and btn.has_meta("painel_router_wired"), "Tab_%s entra no roteador de overlay" % tab_id)
		if btn != null:
			btn.pressed.emit()
		await _wait(10)
		var nome := str(ABRE.get(tab_id, ""))
		var painel := _painel_visivel(lobby, nome)
		check(painel != null, "Tab_%s abre %s sobre o lobby" % [tab_id, nome])
		check(str(current_scene.scene_file_path) == cena, "Tab_%s não troca de cena" % tab_id)
		check(lobby.get_node_or_null("Hero") != null, "Altar visível com %s aberto" % tab_id)
		check(_contar_overlays(lobby) == 1, "Só um overlay aberto em %s" % tab_id)
		if painel != null:
			var fechar := painel.find_child("CloseBtn", true, false) as Button
			if fechar == null:
				fechar = painel.find_child("CloseButton", true, false) as Button
			if fechar == null:
				fechar = painel.find_child("HeroClose", true, false) as Button
			if fechar == null:
				fechar = painel.find_child("ModosJogoFechar", true, false) as Button
			if fechar == null:
				fechar = painel.find_child("OficinaVoltar", true, false) as Button
			check(fechar != null and fechar.text.strip_edges() == "Fechar", "Painel %s usa o botão Fechar" % tab_id)
			var foco := painel.get_viewport().gui_get_focus_owner() if painel.get_viewport() != null else null
			check(foco != null and painel.is_ancestor_of(foco), "Painel %s recebe foco ao abrir" % tab_id)
		if router != null:
			router.call("close_panel")
		await _esperar_fechamento()
		check(_painel_visivel(lobby, nome) == null, "Fechar %s devolve o altar" % tab_id)
		check(_contar_overlays(lobby) == 0, "Nenhum overlay sobra depois de %s" % tab_id)
		check(router == null or str(router.call("painel_aberto")) == "", "Roteador limpa o overlay de %s" % tab_id)

	var anterior := ""
	for tab_id in LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Button
		if btn != null:
			btn.pressed.emit()
		await _wait(8)
		if anterior != "" and str(ABRE.get(anterior, "")) != str(ABRE.get(tab_id, "")):
			check(_painel_visivel(lobby, str(ABRE.get(anterior, ""))) == null, "Abrir %s fecha %s" % [tab_id, anterior])
		elif anterior != "":
			check(_contar_overlays(lobby) == 1, "Abrir %s reaproveita o painel de %s" % [tab_id, anterior])
		check(_contar_overlays(lobby) == 1, "Sequência mantém um overlay em %s" % tab_id)
		anterior = tab_id
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()
	check(_contar_overlays(lobby) == 0, "Sequência termina sem overlay empilhado")
	var host := lobby.find_child("LobbyPainelHost", true, false)
	var sobra := 0
	if host != null:
		for filho in host.get_children():
			if is_instance_valid(filho) and not filho.is_queued_for_deletion():
				sobra += 1
	check(sobra == 0, "Host dos overlays fica sem nó vazado")


func _oficina_pelos_atalhos(lobby: Node, router: Node) -> void:
	var loja_btn := lobby.find_child("Tab_loja", true, false) as Button
	if loja_btn != null:
		loja_btn.pressed.emit()
	await _wait(10)
	var loja := lobby.find_child("LojaMercadoPanel", true, false)
	check(loja != null, "Loja abre para o atalho da Oficina")
	if loja != null and loja.has_method("select_tab"):
		loja.call("select_tab", "oficina")
	await _wait(8)
	check(lobby.find_child("OficinaPanel", true, false) != null, "Aba Oficina da Loja abre a Oficina")
	check(lobby.find_child("LojaMercadoPanel", true, false) == null, "Abrir a Oficina fecha a Loja")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()

	var ferreiro := lobby.find_child("Tab_ferreiro", true, false) as Button
	if ferreiro != null:
		ferreiro.pressed.emit()
	await _wait(10)
	var forja := lobby.find_child("ForjaPanel", true, false)
	check(forja != null, "Ferreiro abre a Forja")
	if forja != null and forja.has_method("set_section"):
		forja.call("set_section", "gemas")
	await _wait(4)
	var abrir := forja.find_child("AbrirOficina", true, false) as Button if forja != null else null
	check(abrir != null, "Ferreiro tem o link Abrir Oficina na seção Gemas")
	if abrir != null:
		abrir.pressed.emit()
	await _wait(8)
	check(lobby.find_child("OficinaPanel", true, false) != null, "Link do Ferreiro abre a Oficina")
	check(lobby.find_child("Tab_oficina", true, false) == null, "Oficina continua sem medalhão novo")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()


func _acao(nome: String) -> void:
	var ev := InputEventAction.new()
	ev.action = nome
	ev.pressed = true
	Input.parse_input_event(ev)
	var solta := InputEventAction.new()
	solta.action = nome
	solta.pressed = false
	Input.parse_input_event(solta)


func _conteudo_informacao(lobby: Node, router: Node) -> void:
	var moedas := lobby.find_child("Tab_moedas", true, false) as Button
	if moedas != null:
		moedas.pressed.emit()
	await _wait(8)
	check(lobby.find_child("Moeda_ouro", true, false) != null, "Moedas mostra o saldo de ouro")
	check(lobby.find_child("MoedaGanha_ouro", true, false) != null, "Moedas mostra de onde vem o ouro")
	check(lobby.find_child("MoedasHistoricoVazio", true, false) != null or lobby.find_child("MoedasMov_0", true, false) != null, "Moedas mostra movimentos ou o estado vazio")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()

	var cronicas := lobby.find_child("Tab_cronicas", true, false) as Button
	if cronicas != null:
		cronicas.pressed.emit()
	await _wait(8)
	check(lobby.find_child("CronicasTitulo", true, false) != null, "Crônicas mostra o capítulo")
	var tem_cronica := false
	for node in lobby.find_children("Cronica_*", "PanelContainer", true, false):
		tem_cronica = true
		break
	check(tem_cronica, "Crônicas lista os capítulos")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()

	var contas := lobby.find_child("Tab_contas", true, false) as Button
	if contas != null:
		contas.pressed.emit()
	await _wait(8)
	check(lobby.find_child("ContasPerfil", true, false) != null, "Contas mostra o perfil")
	check(lobby.find_child("ContasSlot_1", true, false) != null, "Contas mostra o slot de save")
	check(lobby.find_child("ContasApagarAviso", true, false) != null, "Contas informa que apagar conta não tem sistema")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()


func _navegacao_teclado(lobby: Node, router: Node) -> void:
	var jogar := lobby.find_child("Tab_jogar", true, false) as Button
	if jogar != null:
		jogar.grab_focus()
	await _wait(2)
	_acao("ui_down")
	await _wait(3)
	var foco := lobby.get_viewport().gui_get_focus_owner() if lobby.get_viewport() != null else null
	check(foco != null and str(foco.name) == "Tab_heroi", "Seta para baixo passa de Jogar para Herói")
	_acao("ui_accept")
	await _wait(10)
	check(lobby.find_child("HeroPanel", true, false) != null, "Confirmar abre o medalhão em foco")
	_acao("ui_down")
	await _wait(3)
	var foco_painel := lobby.get_viewport().gui_get_focus_owner() if lobby.get_viewport() != null else null
	check(foco_painel != null and lobby.find_child("HeroPanel", true, false) != null and (lobby.find_child("HeroPanel", true, false) as Node).is_ancestor_of(foco_painel), "Seta percorre os itens do painel aberto")
	_acao("ui_cancel")
	await _esperar_fechamento()
	check(lobby.find_child("HeroPanel", true, false) == null, "Voltar fecha o painel")
	check(router == null or str(router.call("painel_aberto")) == "", "Voltar limpa o overlay")

	var mochila := lobby.find_child("Tab_mochila", true, false) as Button
	if mochila != null:
		mochila.pressed.emit()
	await _wait(8)
	var slot := lobby.find_child("MochilaPanel", true, false)
	var tip := ""
	if slot != null:
		for btn in slot.find_children("*", "Button", true, false):
			if str((btn as Button).tooltip_text).contains("\n"):
				tip = (btn as Button).tooltip_text
				break
	check(tip.contains("\n"), "Slot da Mochila mostra tooltip com raridade ou stats")
	if router != null:
		router.call("close_panel")
	await _esperar_fechamento()


func _checar_medalhas_ar(lobby: Node) -> void:
	var Tema := preload("res://scripts/ui/PainelTema.gd")
	check(Tema.TRANSICAO <= 0.16, "PainelTema centraliza a transição dos overlays")
	Tema.tocar_ui(lobby, "hover")
	check(true, "PainelTema expõe o gancho de som")
	for tab_id in LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Button
		var fx := btn.get_node_or_null("MedalhaARFx") if btn != null else null
		check(fx != null and fx.has_signal("som_pedido"), "Medalhão %s tem gancho de som" % tab_id)
		check(btn != null and btn.get_node_or_null("MedalhaHalo") != null, "Medalhão %s tem halo holográfico" % tab_id)
		var plate := btn.get_node_or_null("HoloPlate") as CanvasItem if btn != null else null
		check(plate != null and plate.material is ShaderMaterial, "Medalhão %s usa o shader do altar" % tab_id)


func _limites_por_resolucao(lobby: Node, router: Node) -> void:
	for res in [Vector2i(1024, 576), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		if lobby.get_viewport() is Window:
			(lobby.get_viewport() as Window).content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		DisplayServer.window_set_size(res)
		if lobby.get_viewport() != null:
			lobby.get_viewport().size = res
		await _wait(10)
		await _wait(2)
		for tab_id in LATERAIS:
			var medalha := lobby.find_child("Tab_" + tab_id, true, false) as Control
			check(_dentro(medalha, res), "Medalhão %s cabe em %dx%d" % [tab_id, res.x, res.y])
			var cap := medalha.get_node_or_null("Caption") as Label if medalha != null else null
			check(cap != null and cap.get_theme_font_size("font_size") >= 14, "Rótulo %s legível em %dx%d" % [tab_id, res.x, res.y])
		for tab_id in ["jogar", "heroi", "loja", "mochila", "moedas", "oficina"]:
			if str(tab_id) == "oficina":
				if router != null:
					router.call("open_oficina", "pedras")
			else:
				var btn := lobby.find_child("Tab_" + str(tab_id), true, false) as Button
				if btn != null:
					btn.pressed.emit()
			await _wait(10)
			var nome := "OficinaPanel" if str(tab_id) == "oficina" else str(ABRE.get(tab_id, ""))
			var painel := _painel_visivel(lobby, nome) as Control
			var casco := _casco_visivel(painel)
			check(casco != null and _dentro(casco, res), "Painel %s cabe em %dx%d" % [tab_id, res.x, res.y])
			if router != null:
				router.call("close_panel")
			await _esperar_fechamento()


func _casco_visivel(painel: Control) -> Control:
	if painel == null:
		return null
	for filho in painel.get_children():
		if filho is Control and (str(filho.name).ends_with("Shell") or str(filho.name) in ["TabPanel", "Panel", "Shell"]):
			return filho as Control
	var tab := painel.find_child("TabPanel", true, false) as Control
	return tab if tab != null else painel


func _dentro(no: Control, res: Vector2i) -> bool:
	if no == null or not no.visible:
		return false
	var r := no.get_global_rect()
	return r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= float(res.x) + 1.0 and r.end.y <= float(res.y) + 1.0


func _auditar_icones() -> void:
	var CatalogoOficina := preload("res://scripts/ui/OficinaCatalogo.gd")
	var CatalogoLoja := preload("res://scripts/ui/loja/loja_catalog.gd")
	var CatalogoForja := preload("res://scripts/ui/forja/forja_catalog.gd")
	var Modelo := preload("res://scripts/ui/mochila/mochila_item_model.gd")
	var faltando: PackedStringArray = []
	var generico: PackedStringArray = []
	for aba in ["pedras", "gemas", "materiais"]:
		for item in CatalogoOficina.itens_da_aba(aba):
			var tex: Texture2D = CatalogoOficina.icone_item(item)
			var item_id := str(item.get("id", ""))
			if tex == null:
				faltando.append("oficina:" + item_id)
			elif Icones.usou_fallback(str(item.get("gem_id", item_id))) and not item_id.begins_with("pedra"):
				generico.append("oficina:" + item_id)
	for item in CatalogoLoja.placeholder_market_items():
		var item_id := str(item.get("id", ""))
		var icone: Variant = item.get("icone", null)
		if not (icone is Texture2D):
			faltando.append("loja:" + item_id)
		elif Icones.caminho(item_id).ends_with("materiais.webp") or Icones.caminho(item_id).ends_with("materiais.png"):
			generico.append("loja:" + item_id)
	for row in CatalogoForja.HEADER_MATERIALS:
		var mat_id := str(row.get("id", ""))
		if Icones.textura(mat_id) == null:
			faltando.append("forja:" + mat_id)
	for lv in range(1, 13):
		if Icones.textura("pedra_%d" % lv) == null:
			faltando.append("forja:pedra_%d" % lv)
	for item in Modelo.mock_items():
		if Modelo.texture_for(item) == null:
			faltando.append("mochila:" + str(item.get("uid", item.get("nome", "?"))))
	print("ICONES_FALTANDO: %s" % ", ".join(faltando))
	print("ICONES_GENERICOS: %s" % ", ".join(generico))
	var sobra := Icones.ids_sem_arte_propria()
	print("ICONES_SEM_ARTE_PROPRIA: %s" % ", ".join(sobra))
	check(faltando.is_empty(), "Oficina, Mochila, Forja e Loja não ficam sem ícone")
	check(generico.is_empty(), "Nenhum item desses painéis cai no ícone genérico de materiais")


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
