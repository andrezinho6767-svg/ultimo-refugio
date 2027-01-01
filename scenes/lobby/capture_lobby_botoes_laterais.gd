extends SceneTree
## Capturas 1920x1080 do Lobby Altar e de cada painel aberto pelos medalhões.

const OUT_DIR := "/opt/cursor/artifacts"
const Icones := preload("res://scripts/ui/IconeMaterialCatalogo.gd")

const PASSOS := [
	{"id": "lobby", "botao": "", "arquivo": "lobby_titulo_unico.png"},
	{"id": "set", "botao": "Tab_set", "arquivo": "painel_meu_set.png"},
	{"id": "acampamento", "botao": "Tab_acampamento", "arquivo": "painel_acampamento.png"},
	{"id": "jogar", "botao": "Tab_jogar", "arquivo": "painel_jogar_modos.png"},
	{"id": "heroi", "botao": "Tab_heroi", "arquivo": "painel_heroi_p4.png"},
	{"id": "loja", "botao": "Tab_loja", "arquivo": "painel_loja.png"},
	{"id": "mochila", "botao": "Tab_mochila", "arquivo": "painel_mochila.png"},
	{"id": "habilidades", "botao": "Tab_habilidades", "arquivo": "painel_habilidades.png"},
	{"id": "ferreiro", "botao": "Tab_ferreiro", "arquivo": "painel_ferreiro.png"},
	{"id": "forja_espiritual", "botao": "Tab_forja_espiritual", "arquivo": "painel_forja_espiritual.png"},
	{"id": "compose", "botao": "", "arquivo": "forja_espiritual_compose.png", "secao": "compose"},
	{"id": "evolucao", "botao": "", "arquivo": "forja_espiritual_evolucao.png", "secao": "evolucao"},
	{"id": "refino", "botao": "", "arquivo": "forja_espiritual_refino.png", "secao": "refino"},
	{"id": "oficina", "botao": "", "arquivo": "painel_oficina_pedras.png", "oficina": "pedras"},
	{"id": "oficina_gemas", "botao": "", "arquivo": "painel_oficina_gemas.png", "oficina": "gemas"},
	{"id": "oficina_materiais", "botao": "", "arquivo": "painel_oficina_materiais.png", "oficina": "materiais"},
]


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
	var router := lobby.get_node_or_null("LobbyPainelRouter") if lobby != null else null
	print("ICONES_LOBBY:")
	for tab_id in ["jogar", "heroi", "loja", "loteria", "set", "mochila", "moedas", "habilidades", "trajes", "ferreiro", "forja_espiritual", "cronicas", "missoes", "ranking", "contas"]:
		print("  %s -> %s" % [tab_id, Icones.arquivo_botao_lobby(tab_id)])
	print("FALLBACKS: %s" % ", ".join(Icones.ids_em_fallback()))

	for passo in PASSOS:
		if router != null:
			router.call("close_panel")
		await _wait(4)
		var oficina_aba := str(passo.get("oficina", ""))
		var secao := str(passo.get("secao", ""))
		var botao_nome := str(passo.get("botao", ""))
		if oficina_aba != "" and router != null:
			router.call("open_oficina", oficina_aba)
		elif secao != "" and router != null:
			var forja := router.call("open_rota", "forja_espiritual") as Control
			if forja != null and forja.has_method("set_section"):
				forja.call("set_section", secao)
		elif botao_nome != "":
			var btn := lobby.find_child(botao_nome, true, false) as Button
			if btn != null:
				btn.pressed.emit()
		await _wait(16)
		await _salvar(str(passo.get("arquivo", "captura.png")))

	if router != null:
		router.call("close_panel")
	print("CAPTURE_OK")
	quit(0)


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
	var path := "%s/%s" % [OUT_DIR, nome]
	var err := img.save_png(path)
	print("CAPTURE %s err=%s size=%sx%s" % [path, str(err), str(img.get_width()), str(img.get_height())])
