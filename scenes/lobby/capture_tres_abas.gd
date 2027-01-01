extends SceneTree
## Captura Meu Set, Bag e Equipar e monta as três lado a lado.

const OUT_DIR := "/opt/cursor/artifacts"


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	if root != null:
		root.size = Vector2i(1920, 1080)
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(36)
	var lobby := current_scene
	var btn := lobby.find_child("Tab_set", true, false) as Button if lobby != null else null
	if btn != null:
		btn.pressed.emit()
	await _wait(16)
	var painel := lobby.find_child("MochilaPanel", true, false) if lobby != null else null
	if painel == null:
		print("CAPTURE_FAIL sem MochilaPanel")
		quit(1)
		return
	painel.call("mostrar_aba", "meu_set")
	await _wait(8)
	await _salvar("mochila_meu_set.png")
	painel.call("mostrar_aba", "bag")
	painel.call("set_filter", "todos")
	await _wait(8)
	await _salvar("mochila_todos.png")
	painel.call("mostrar_aba", "equipar")
	await _wait(8)
	var vista := painel.find_child("EquiparPainel", true, false)
	if vista != null and vista.has_method("selecionar_slot"):
		vista.call("selecionar_slot", "arma")
	await _wait(6)
	await _salvar("mochila_equipar.png")
	_lado_a_lado()
	print("CAPTURE_OK")
	quit(0)


func _lado_a_lado() -> void:
	var nomes := ["mochila_meu_set.png", "mochila_todos.png", "mochila_equipar.png"]
	var imagens: Array[Image] = []
	for nome in nomes:
		var img := Image.new()
		if img.load(OUT_DIR.path_join(nome)) != OK:
			print("CAPTURE_FAIL lado a lado ", nome)
			return
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		imagens.append(img)
	var folha := Image.create(1920, 360, false, Image.FORMAT_RGBA8)
	for i in imagens.size():
		folha.blit_rect(imagens[i], Rect2i(0, 0, 640, 360), Vector2i(i * 640, 0))
	var err := folha.save_png(OUT_DIR.path_join("mochila_tres_abas.png"))
	print("CAPTURE ", OUT_DIR.path_join("mochila_tres_abas.png"), " err=", err)


func _salvar(nome: String) -> void:
	await _wait(2)
	var img := root.get_viewport().get_texture().get_image()
	print("CAPTURE ", OUT_DIR.path_join(nome), " err=", img.save_png(OUT_DIR.path_join(nome)))
