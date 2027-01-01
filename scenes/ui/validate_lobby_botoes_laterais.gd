extends SceneTree
## Confere medalhões laterais, ícones e abertura dos painéis sobre o Lobby Altar.

const Icones := preload("res://scripts/ui/IconeMaterialCatalogo.gd")

var passes := 0
var fails := 0

const LATERAIS := [
	"jogar", "heroi", "loja", "loteria", "set", "mochila", "moedas", "habilidades",
	"trajes", "ferreiro", "forja_espiritual", "cronicas", "missoes", "ranking", "contas",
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
	for tab_id in LATERAIS:
		check(Icones.icone_botao_lobby(tab_id) != null, "Ícone do medalhão %s resolve" % tab_id)

	var fallbacks := Icones.ids_em_fallback()
	print("FALLBACKS: %s" % ", ".join(fallbacks))

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(28)
	var lobby := current_scene
	check(lobby != null and lobby.get_node_or_null("LobbyTabs") != null, "LobbyTabs original presente")
	check(lobby.find_child("NavTopBar", true, false) != null, "HUD original presente")
	check(lobby.find_child("LobbyPainelRouter", true, false) != null, "Roteador presente")
	check(lobby.find_child("MenuLateralNovo", true, false) == null, "Nenhum menu lateral novo")

	for tab_id in LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Button
		check(btn != null, "Medalhão Tab_%s existe" % tab_id)
		var icone := btn.find_child("IconeLobby", true, false) as TextureRect if btn != null else null
		check(icone != null and icone.texture != null, "Medalhão %s recebeu ícone" % tab_id)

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
		if str(tab_id) == "forja_espiritual" and painel != null and painel.has_method("get_section"):
			check(str(painel.call("get_section")) == "refino", "Forja Espiritual abre no Refino")
		if str(tab_id) == "ferreiro" and painel != null and painel.has_method("get_section"):
			check(str(painel.call("get_section")) == "aprimorar", "Ferreiro abre no Aprimorar")
		if router != null:
			router.call("close_panel")
		await _wait(4)
		check(lobby.find_child(painel_nome, true, false) == null, "Fechar %s devolve o altar" % tab_id)

	var itens_btn := lobby.find_child("NavTab_itens", true, false) as Button
	check(itens_btn != null, "Botão ITENS da barra original existe")
	if itens_btn != null:
		itens_btn.pressed.emit()
	await _wait(10)
	var tela_itens := lobby.find_child("MochilaPanel", true, false)
	check(tela_itens != null, "ITENS abre a tela de itens")
	check(tela_itens != null and tela_itens.find_child("AbaItens_meu_set", true, false) != null, "Tela de itens tem Meu Set")
	check(tela_itens != null and tela_itens.find_child("AbaItens_bag", true, false) != null, "Tela de itens tem Bag")
	if tela_itens != null and tela_itens.has_method("aba_itens"):
		check(str(tela_itens.call("aba_itens")) == "meu_set", "ITENS abre em Meu Set")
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

	var loteria := lobby.find_child("Tab_loteria", true, false) as Button
	check(loteria != null and not loteria.has_meta("painel_router_wired"), "Loteria permanece no fluxo original")

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
