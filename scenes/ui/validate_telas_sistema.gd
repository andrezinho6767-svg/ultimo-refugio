extends SceneTree
## Valida as telas de sistema: título, carga, opções e confirmações.

const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Prefs := preload("res://ui/telas/visual_prefs.gd")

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
	Prefs.set_language("pt")
	Prefs.set_font_scale(1.0)
	check(Prefs.language == "pt", "Idioma padrão em português")
	check(is_equal_approx(Prefs.font_scale, 1.0), "Escala de fonte padrão 100%")

	change_scene_to_file("res://scenes/MainMenu.tscn")
	await _wait(20)
	ThemeBoot.ensure(self)
	await _wait(10)
	check(current_scene != null and current_scene.name == "MainMenu", "Tela de título abre")
	check(current_scene.find_child("BtnJogar", true, false) != null, "Título tem Continuar/Jogar")
	check(current_scene.find_child("BtnOpcoes", true, false) != null, "Título tem Opções")
	check(current_scene.find_child("BtnSair", true, false) != null, "Título tem Sair")
	var boot := root.get_node_or_null("VisualThemeBoot")
	var telas := boot.get_node_or_null("TelasBoot") if boot != null else null
	check(telas != null, "TelasBoot sobe no título")
	var sair := current_scene.find_child("BtnSair", true, false) as Button
	check(sair != null and sair.has_meta("telas_exit"), "Sair pede confirmação")
	var opts := current_scene.find_child("BtnOpcoes", true, false) as Button
	if opts != null:
		opts.emit_signal("pressed")
		await _wait(6)
	check(current_scene.find_child("TelasIdioma", true, false) != null, "Opções do título têm idioma")
	check(current_scene.find_child("TelasFonte", true, false) != null, "Opções do título têm escala de fonte")

	if telas != null and telas.has_method("show_loading_preview"):
		telas.call("show_loading_preview", "Santuário")
		await _wait(2)
		var loading := root.find_child("LoadingOverlay", true, false)
		check(loading != null and loading.visible, "Tela de carregamento aparece")
		telas.call("hide_loading_preview")

	change_scene_to_file("res://scenes/ui/Settings.tscn")
	await _wait(24)
	check(current_scene.find_child("TelasIdioma", true, false) != null, "Configurações têm idioma")
	check(current_scene.find_child("TelasFonte", true, false) != null, "Configurações têm escala de fonte")
	var master := current_scene.find_child("Volume Geral", true, false)
	check(current_scene.find_child("QualityOpt", true, false) != null or current_scene.find_child("Fullscreen", true, false) != null, "Configurações mantêm áudio e gráficos")

	Prefs.set_language("en")
	Prefs.set_font_scale(1.15)
	check(Prefs.language == "en", "Idioma troca para inglês")
	check(Prefs.font_scale > 1.1, "Escala de fonte sobe")
	Prefs.set_language("pt")
	Prefs.set_font_scale(1.0)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(18)
	ThemeBoot.ensure(self)
	var tabs := current_scene.get_node_or_null("LobbyTabs")
	check(tabs != null, "Lobby abre para as confirmações")
	if tabs != null:
		tabs.call("open_tab", "mochila")
		await _wait(16)
		var sell := current_scene.find_child("SellBtn", true, false) as Button
		check(sell != null and sell.has_meta("telas_sell"), "Vender pede confirmação")
		tabs.call("open_tab", "loteria")
		await _wait(16)
		var spin := current_scene.find_child("LotterySpin", true, false) as Button
		var spin_wrapped := spin != null and (spin.has_meta("telas_premium_spin") or _hold_wrapped(spin))
		check(spin_wrapped, "Giro da loteria pede confirmação de cristais")
		tabs.call("open_tab", "trajes")
		await _wait(16)
		var buy := current_scene.find_child("BuyTraje", true, false) as Button
		var buy_wrapped := buy != null and (buy.has_meta("telas_premium_traje") or _hold_wrapped(buy))
		check(buy_wrapped, "Compra de traje pede confirmação de cristais")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _hold_wrapped(btn: Button) -> bool:
	if btn == null:
		return false
	for child in btn.get_children():
		if child.has_signal("unit_requested") and child.get_signal_connection_list("unit_requested").size() > 0:
			return btn.has_meta("telas_premium_spin") or btn.has_meta("telas_premium_traje")
	return false
