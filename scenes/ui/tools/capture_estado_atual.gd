extends SceneTree
## Captura o estado atual da UI sobre o Lobby Altar original (`scenes/lobby/Lobby.tscn`).
## Não cria lobby novo. Os painéis entram como overlay translúcido.
##
## As factories dos PRs #58, #60, #62 e #64 não ficam nesta branch.
## Para repetir a captura, faça merge LOCAL de:
##   cursor/ui-mochila, cursor/ui-loja, cursor/ui-forja, cursor/ui-painel-heroi
## sobre `cursor/ui-paineis-funcionais`, sem enviar esse merge.
##
## Uso:
##   godot --path . --display-driver x11 --rendering-driver opengl3 \
##     -s res://scenes/ui/tools/capture_estado_atual.gd -- --out=docs/referencias/capturas_estado_atual

var out_dir: String = "res://docs/referencias/capturas_estado_atual"
var artifact_dir: String = "/opt/cursor/artifacts"
var _host: Control


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--artifacts="):
			artifact_dir = a.substr(12)
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _abs_dir(path: String) -> String:
	if path.begins_with("res://"):
		return ProjectSettings.globalize_path(path)
	return path


func _factory(path: String) -> Variant:
	if not ResourceLoader.exists(path):
		print("FACTORY_MISSING: " + path)
		return null
	return load(path)


func _snap(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null:
		print("SNAP_FAIL: " + fname)
		return
	var dest := _abs_dir(out_dir)
	DirAccess.make_dir_recursive_absolute(dest)
	img.save_png(dest.path_join(fname))
	if artifact_dir != "":
		DirAccess.make_dir_recursive_absolute(artifact_dir)
		img.save_png(artifact_dir.path_join(fname))
	print("SNAP: %s (%dx%d)" % [fname, img.get_width(), img.get_height()])


func _pular_tutorial() -> void:
	var overlay := root.find_child("TutorialOverlay", true, false)
	if overlay == null and current_scene != null:
		overlay = current_scene.find_child("TutorialOverlay", true, false)
	if overlay == null:
		return
	var pular := overlay.find_child("Pular", true, false) as Button
	if pular == null:
		for btn in overlay.find_children("*", "Button", true, false):
			if str((btn as Button).text) == "Pular":
				pular = btn as Button
				break
	if pular != null:
		pular.pressed.emit()
		await _wait(2)


func _preparar_save() -> void:
	var save := root.get_node_or_null("SaveManager")
	if save == null:
		return
	save.save_data["tutorial_visto"] = true
	save.save_data["tutorial_forja_visto"] = true
	save.save_data["tutorial_loteria_visto"] = true
	save.save_data["tutorial_missao_visto"] = true
	save.save_data["classe"] = "warrior"
	save.save_data["ouro"] = 1850
	save.save_data["cristais"] = 800
	save.save_data["jade"] = 50
	save.save_data["nivel"] = 8
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _ensure_host() -> Control:
	if _host != null and is_instance_valid(_host):
		return _host
	var layer := CanvasLayer.new()
	layer.name = "CapturaEstadoAtualLayer"
	layer.layer = 40
	root.add_child(layer)
	_host = Control.new()
	_host.name = "CapturaEstadoAtualHost"
	_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_host)
	return _host


func _fechar_tudo() -> void:
	var host := _ensure_host()
	for path in [
		"res://scripts/ui/mochila/mochila_factory.gd",
		"res://scripts/ui/loja/loja_factory.gd",
		"res://scripts/ui/forja/forja_factory.gd",
		"res://scripts/ui/HeroPanelFactory.gd",
		"res://ui/forja/altar_factory.gd",
	]:
		var factory: Variant = _factory(path)
		if factory != null and factory.has_method("close_overlay"):
			factory.close_overlay(host)
	var lobby := current_scene
	if lobby != null:
		var tabs := lobby.get_node_or_null("LobbyTabs")
		if tabs != null and tabs.has_method("close_tab"):
			tabs.call("close_tab")
		var router := lobby.get_node_or_null("LobbyPainelRouter")
		if router != null and router.has_method("close_panel"):
			router.call("close_panel", "")
		var hub := lobby.find_child("VisualLobbyHubController", true, false)
		if hub != null and hub.has_method("close_active_window"):
			hub.call("close_active_window")
	await _wait(4)


func _abrir_lobby() -> void:
	_preparar_save()
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(24)
	await _pular_tutorial()
	await _wait(8)
	_ensure_host()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_abs_dir(out_dir))
	if artifact_dir != "":
		DirAccess.make_dir_recursive_absolute(artifact_dir)

	await _abrir_lobby()
	if current_scene == null or not str(current_scene.scene_file_path).ends_with("Lobby.tscn"):
		print("CAPTURE_FAIL: Lobby Altar não carregou")
		quit(1)
		return

	await _snap("lobby_altar.png")

	await _fechar_tudo()
	var MochilaFactory: Variant = _factory("res://scripts/ui/mochila/mochila_factory.gd")
	if MochilaFactory != null:
		var mochila: Variant = MochilaFactory.open_overlay(_ensure_host())
		await _wait(10)
		if mochila != null:
			if mochila.has_method("set_use_mock_if_empty"):
				mochila.call("set_use_mock_if_empty", true)
			if mochila.has_method("select_item"):
				mochila.call("select_item", "mock_luvas")
		await _wait(6)
		await _snap("mochila_inventario.png")

	await _fechar_tudo()
	var HeroFactory: Variant = _factory("res://scripts/ui/HeroPanelFactory.gd")
	if HeroFactory != null:
		var heroi: Variant = HeroFactory.open_overlay(_ensure_host())
		await _wait(10)
		if heroi != null and heroi.has_method("select_section"):
			heroi.call("select_section", "personagem")
		await _wait(6)
		await _snap("heroi_stats.png")

	# Forja Espiritual: aba nomeada do Lobby Altar (mapa §3.8–§3.11).
	await _fechar_tudo()
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null and tabs.has_method("open_tab"):
		tabs.call("open_tab", "forja_espiritual")
		await _wait(10)
		await _pular_tutorial()
		await _snap("forja_espiritual.png")
	else:
		print("CAPTURE_FAIL: aba Forja Espiritual ausente")

	# "Forja Anorma" = Forja Normal (+1 a +12). Painel #62, seção Aprimorar.
	await _fechar_tudo()
	var ForjaFactory: Variant = _factory("res://scripts/ui/forja/forja_factory.gd")
	if ForjaFactory != null:
		var forja_normal: Variant = ForjaFactory.open_overlay(_ensure_host(), "aprimorar")
		await _wait(8)
		if forja_normal != null and forja_normal.has_method("set_section"):
			forja_normal.call("set_section", "aprimorar")
		await _wait(4)
		await _snap("forja_anorma.png")

	await _fechar_tudo()
	var LojaFactory: Variant = _factory("res://scripts/ui/loja/loja_factory.gd")
	if LojaFactory != null:
		LojaFactory.open_overlay(_ensure_host())
		await _wait(10)
		await _snap("loja.png")

	print("CAPTURE_DONE")
	quit(0)
