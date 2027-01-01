extends SceneTree
## Capturas da aba Equipar no layout p9, aberto sobre o Lobby.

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
	var btn := lobby.find_child("Tab_set", true, false) as Button if lobby != null else null
	if btn != null:
		btn.pressed.emit()
	await _wait(18)
	var painel := lobby.find_child("MochilaPanel", true, false) if lobby != null else null
	if painel != null and painel.has_method("mostrar_aba"):
		painel.call("mostrar_aba", "equipar")
	await _wait(6)
	var vista := painel.find_child("EquiparPainel", true, false) if painel != null else null
	if vista != null and vista.has_method("selecionar_slot"):
		vista.call("selecionar_slot", "arma")
	await _wait(8)
	await _salvar("meu_set_cabeca.png")
	var grade := painel.find_child("MeuSetGrade", true, false) if painel != null else null
	var alvo: Button = null
	if grade != null:
		for child in grade.get_children():
			if child is Button and str(child.get("item_id")) != "":
				alvo = child as Button
				break
	if alvo != null:
		alvo.pressed.emit()
		await _wait(4)
		var equipar := painel.find_child("MeuSetEquipar", true, false) as Button
		if equipar != null:
			equipar.pressed.emit()
	await _wait(10)
	await _salvar("meu_set_equipado.png")
	print("CAPTURE_OK")
	quit(0)


func _salvar(nome: String) -> void:
	await _wait(2)
	var img := root.get_viewport().get_texture().get_image()
	var err := img.save_png(OUT_DIR.path_join(nome))
	print("CAPTURE ", OUT_DIR.path_join(nome), " err=", err)
