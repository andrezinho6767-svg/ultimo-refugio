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
	await _capturar_painel(1920, 1080, "Tab_trajes", "painel_trajes_overlay.png")
	await _capturar_painel(1920, 1080, "Tab_loteria", "painel_loteria_overlay.png")
	await _capturar_painel(1920, 1080, "Tab_diario", "painel_diario_overlay.png")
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
