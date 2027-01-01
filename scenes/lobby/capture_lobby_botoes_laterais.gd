extends SceneTree
## Capturas do Lobby Altar em três resoluções e de dois painéis overlay.

const OUT_DIR := "/opt/cursor/artifacts"

const RESOLUCOES := [
	{"w": 1024, "h": 576, "arquivo": "lobby_1024x576.png"},
	{"w": 1280, "h": 720, "arquivo": "lobby_1280x720.png"},
	{"w": 1920, "h": 1080, "arquivo": "lobby_1920x1080.png"},
]


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for res in RESOLUCOES:
		await _capturar_lobby(int(res["w"]), int(res["h"]), str(res["arquivo"]))
	await _capturar_painel(1920, 1080, "Tab_moedas", "painel_moedas_overlay.png")
	await _capturar_painel(1920, 1080, "Tab_cronicas", "painel_cronicas_overlay.png")
	await _capturar_painel(1920, 1080, "Tab_contas", "painel_contas_overlay.png")
	await _capturar_painel(1920, 1080, "Tab_mochila", "painel_mochila_overlay.png")
	await _capturar_mochila_atual()
	print("CAPTURE_OK")
	quit(0)


func _capturar_lobby(largura: int, altura: int, arquivo: String) -> void:
	DisplayServer.window_set_size(Vector2i(largura, altura))
	if root != null:
		root.size = Vector2i(largura, altura)
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(36)
	await _salvar(arquivo)


func _capturar_painel(largura: int, altura: int, botao: String, arquivo: String) -> void:
	DisplayServer.window_set_size(Vector2i(largura, altura))
	if root != null:
		root.size = Vector2i(largura, altura)
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(36)
	var lobby := current_scene
	var btn := lobby.find_child(botao, true, false) as Button if lobby != null else null
	if btn != null:
		btn.pressed.emit()
	await _wait(16)
	await _salvar(arquivo)


func _capturar_mochila_atual() -> void:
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
	var slot: Control = null
	if painel != null:
		for node in painel.find_children("*", "Button", true, false):
			var candidato := node as Control
			if candidato != null and candidato.tooltip_text.contains("\n") and candidato.visible:
				slot = candidato
				break
	if slot != null and painel != null and painel.has_method("select_item") and slot.get("item_id") != null:
		painel.call("select_item", str(slot.get("item_id")))
	await _wait(4)
	if slot != null:
		var centro := slot.get_global_rect().get_center()
		DisplayServer.warp_mouse(Vector2i(int(centro.x), int(centro.y)))
		var motion := InputEventMouseMotion.new()
		motion.position = centro
		motion.global_position = centro
		Input.parse_input_event(motion)
		if slot.has_signal("mouse_entered"):
			slot.mouse_entered.emit()
		await _wait(40)
	await _salvar("painel_mochila_atual.png")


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
