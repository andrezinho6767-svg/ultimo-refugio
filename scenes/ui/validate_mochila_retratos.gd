extends SceneTree
## Valida Mochila overlay, retratos, ícones novos e persistência do transmog.

const TabCatalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
const Palette := preload("res://ui/theme/class_palette.gd")
const TransmogFactory := preload("res://ui/transmog/transmog_factory.gd")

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
	for class_id in ["warrior", "archer", "ninja", "trojan", "taoist", "monk"]:
		check(ResourceLoader.exists("res://assets/icons/classes/retrato-%s.png" % class_id), "Arquivo de retrato %s" % class_id)
		check(Palette.portrait_of(class_id) != null, "Retrato carregado %s" % class_id)
	check(ResourceLoader.exists("res://assets/icons/classes/monk.png"), "monk.png gerado")
	check(ResourceLoader.exists("res://assets/icons/r/pedra-encaixada.png"), "pedra-encaixada.png gerado")
	check(FileAccess.file_exists("res://ui/icons/classes/monk.png"), "Cópia ui/icons do monk permanece")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(14)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "mochila")
		await _wait(10)
		check(str(current_scene.scene_file_path).ends_with("Lobby.tscn"), "Mochila não troca a cena do Lobby")
		var bag := tabs.find_child("BagOverlay", true, false)
		check(bag != null, "Overlay da Mochila presente")
		check(bag != null and bag.find_child("GridContainer", true, false) != null, "Grade da Mochila presente")
		check(bag != null and bag.get_node_or_null("ActionBar/SellBtn") != null, "Vender continua disponível")
		check(bag != null and bag.get_node_or_null("ActionBar/UseBtn") != null, "Usar continua disponível")
		var panel := bag.get_node_or_null("Panel") as Panel if bag != null else null
		if panel != null:
			var sb := panel.get_theme_stylebox("panel")
			var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
			check(alpha <= 0.35 and alpha >= 0.25, "Mochila fundo ~30%% (%.2f)" % alpha)
		tabs.call("close_tab")
		await _wait(3)

		var transmog := TransmogFactory.open_overlay(tabs)
		await _wait(4)
		if transmog != null:
			transmog.call("select_class", "ninja")
			transmog.call("apply_selected")
		var bridge := root.get_node_or_null("VisualThemeBoot/TransmogBridge")
		check(bridge != null, "Ponte de transmog presente")
		check(bridge != null and str(bridge.get("classe")) == "ninja", "Transmog guarda Ninja")
		if transmog != null:
			transmog.queue_free()
		await _wait(2)
		tabs.call("open_tab", "moedas")
		await _wait(3)
		tabs.call("close_tab")
		await _wait(2)
		var again := TransmogFactory.open_overlay(tabs)
		await _wait(3)
		check(again != null and str(again.get("_selected")) == "ninja", "Reabrir o painel mantém Ninja")
		check(bridge != null and bridge.has_signal("transmog_changed"), "Sinal transmog_changed exposto")
		check(bridge != null and bridge.has_method("estilo_atual"), "Getter estilo_atual exposto")

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(12)
	var bridge2 := root.get_node_or_null("VisualThemeBoot/TransmogBridge")
	check(bridge2 != null and str(bridge2.get("classe")) == "ninja", "Transmog persiste ao entrar no combate")
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(10)
	var bridge3 := root.get_node_or_null("VisualThemeBoot/TransmogBridge")
	check(bridge3 != null and str(bridge3.get("classe")) == "ninja", "Transmog persiste ao voltar ao Lobby")
	check(TabCatalog.TABS.size() == 15, "15 abas")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
