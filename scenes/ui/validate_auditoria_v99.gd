extends SceneTree
## Valida a auditoria visual v99: Oficina, textos do mapa e abas atualizadas.

const TabCatalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
const Oficina := preload("res://ui/oficina/oficina_catalog.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")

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
	check(Oficina.ACOES.size() == 14, "Oficina lista 14 operações do mapa")
	check(Oficina.forge_cost_line(0).contains("2 Pedra +1"), "+0 para +1 gasta 2 Pedra +1")
	check(Oficina.fusion_line(1).begins_with("10 pedras +1"), "Fusão 10x +1")
	check(str(TabCatalog.CLASS_PT.get("monk", "")) == "Monge", "Classe Monge no catálogo")
	check(FileAccess.file_exists("res://docs/AUDITORIA_VISUAL_v99.md"), "Documento de auditoria presente")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	ThemeBoot.ensure(self)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(12)
		var altar := current_scene.find_child("ForgeAltarPanel", true, false)
		var open_btn := altar.find_child("AbrirOficina", true, false) as Button if altar != null else null
		check(open_btn != null, "Forja abre a Oficina v99")
		if open_btn != null:
			open_btn.emit_signal("pressed")
			await _wait(8)
		var oficina := current_scene.find_child("OficinaPanel", true, false)
		check(oficina != null, "OficinaPanel abre")
		if oficina != null:
			for id in ["aprimorar", "bencao", "qualidade", "refino", "evolucao", "compose", "pd", "gemas"]:
				check(oficina.find_child("Acao_%s" % id, true, false) != null, "Oficina tem %s" % id)
			var detail := oficina.find_child("OficinaDetalhe", true, false) as RichTextLabel
			check(detail != null and detail.get_parsed_text().contains("Pedra +1"), "Aprimorar mostra a regra da Pedra +1")
			var bencao := oficina.find_child("Acao_bencao", true, false) as Button
			if bencao != null:
				bencao.emit_signal("pressed")
				await _wait(2)
				check(detail.get_parsed_text().contains("Selo"), "Bênção mostra selos e ouro")
		tabs.call("close_tab")
		await _wait(3)
		tabs.call("open_tab", "forja_espiritual")
		await _wait(6)
		var body := tabs.find_child("TabBody", true, false) as RichTextLabel
		check(body != null and body.get_parsed_text().contains("Leveza"), "Forja Espiritual lista os 4 refinos")
		check(body != null and body.get_parsed_text().contains("Compose"), "Forja Espiritual cita Compose")
		tabs.call("open_tab", "cronicas")
		await _wait(6)
		body = tabs.find_child("TabBody", true, false) as RichTextLabel
		check(body != null and body.get_parsed_text().contains("O Chamado das Cidades Gêmeas"), "Crônicas listam o capítulo 1 do mapa")
		check(body != null and body.get_parsed_text().contains("Lenda do Último Refúgio"), "Crônicas listam o capítulo 9 do mapa")
		tabs.call("open_tab", "moedas")
		await _wait(6)
		body = tabs.find_child("TabBody", true, false) as RichTextLabel
		check(body != null and body.get_parsed_text().contains("Pontos Espirituais"), "Moedas mostram Pontos Espirituais")
		tabs.call("open_tab", "jogar")
		await _wait(6)
		var modos := tabs.find_child("ModosPanel", true, false)
		check(modos != null, "Jogar abre o painel de modos")
		check(modos != null and modos.find_child("Sub_torre", true, false) != null, "Jogar lista a Torre")
		check(modos != null and modos.find_child("Card_campanha", true, false) != null, "Jogar lista a Campanha")
		tabs.call("open_tab", "mochila")
		await _wait(12)
		var bag := current_scene.find_child("BagOverlay", true, false)
		check(bag != null and bag.find_child("OficinaBtn", true, false) != null, "Mochila abre a Oficina")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
