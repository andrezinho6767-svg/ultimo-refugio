extends SceneTree
## Capturas pedidas da Mochila/Bag aberta sobre o Lobby.

const OUT_DIR := "/opt/cursor/artifacts"


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	if root != null:
		root.size = Vector2i(1920, 1080)
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(36)
	var lobby := current_scene
	var btn := lobby.find_child("Tab_mochila", true, false) as Button if lobby != null else null
	if btn != null:
		btn.pressed.emit()
	await _wait(16)
	var painel := lobby.find_child("MochilaPanel", true, false) if lobby != null else null
	if painel == null:
		print("CAPTURE_FAIL sem MochilaPanel")
		quit(1)
		return

	painel.call("mostrar_aba", "bag")
	painel.call("set_filter", "todos")
	await _wait(8)
	await _salvar("mochila_todos.png")

	painel.call("mostrar_aba", "meu_set")
	await _wait(8)
	await _salvar("mochila_meu_set.png")

	painel.call("mostrar_aba", "equipar")
	await _wait(8)
	var vista := painel.find_child("EquiparPainel", true, false)
	if vista != null and vista.has_method("selecionar_slot"):
		vista.call("selecionar_slot", "arma")
	await _wait(6)
	await _salvar("mochila_equipar.png")

	painel.call("mostrar_aba", "bag")
	painel.call("set_filter", "equipamento")
	await _wait(8)
	await _salvar("mochila_equipamentos.png")

	painel.call("set_filter", "consumivel")
	await _wait(8)
	await _salvar("mochila_consumiveis.png")

	painel.call("set_filter", "material")
	await _wait(8)
	await _salvar("mochila_materiais.png")

	painel.call("mostrar_aba", "bag")
	painel.call("set_filter", "todos")
	await _wait(6)
	var escolhido := _item_para_detalhe(painel)
	if escolhido != "" and painel.has_method("select_item"):
		painel.call("select_item", escolhido)
	await _wait(8)
	await _salvar("mochila_item_selecionado.png")
	print("CAPTURE_OK")
	quit(0)


func _item_para_detalhe(painel: Node) -> String:
	if not painel.has_method("get_items"):
		return ""
	var itens: Array = painel.call("get_items")
	var reserva := ""
	for item in itens:
		if not (item is Dictionary):
			continue
		var uid := str((item as Dictionary).get("uid", ""))
		if uid == "":
			continue
		if reserva == "":
			reserva = uid
		if str((item as Dictionary).get("slot", "")) != "":
			return uid
	return reserva


func _salvar(nome: String) -> void:
	await _wait(2)
	var tex := root.get_viewport().get_texture()
	if tex == null:
		print("CAPTURE_FAIL sem textura ", nome)
		return
	var img := tex.get_image()
	if img == null:
		print("CAPTURE_FAIL sem imagem ", nome)
		return
	var err := img.save_png(OUT_DIR.path_join(nome))
	print("CAPTURE ", OUT_DIR.path_join(nome), " err=", err, " size=", img.get_width(), "x", img.get_height())
