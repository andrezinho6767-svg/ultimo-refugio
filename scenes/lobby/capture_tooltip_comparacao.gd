extends SceneTree
## Capturas do tooltip de comparação na Bag, no Meu Set e em Equipar.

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
	var bag_btn := lobby.find_child("Tab_mochila", true, false) as Button if lobby != null else null
	if bag_btn != null:
		bag_btn.pressed.emit()
	await _wait(16)
	var painel := lobby.find_child("MochilaPanel", true, false) if lobby != null else null
	var melhor := _item(painel, true)
	var pior := _item(painel, false)
	if painel != null and painel.has_method("mostrar_comparacao") and not melhor.is_empty():
		painel.call("select_item", str(melhor.get("uid", "")))
		painel.call("mostrar_comparacao", melhor, Vector2(520, 220))
	await _wait(6)
	await _salvar("tooltip_bag_melhor.png")
	if painel != null and painel.has_method("mostrar_comparacao") and not pior.is_empty():
		painel.call("select_item", str(pior.get("uid", "")))
		painel.call("mostrar_comparacao", pior, Vector2(520, 220))
	await _wait(6)
	await _salvar("tooltip_bag_pior.png")

	var router := lobby.get_node_or_null("LobbyPainelRouter") if lobby != null else null
	if router != null:
		router.call("close_panel")
	await _wait(16)
	var set_btn := lobby.find_child("Tab_set", true, false) as Button if lobby != null else null
	if set_btn != null:
		set_btn.pressed.emit()
	await _wait(16)
	painel = lobby.find_child("MochilaPanel", true, false) if lobby != null else null
	if painel != null and painel.has_method("mostrar_aba"):
		painel.call("mostrar_aba", "meu_set")
	await _wait(6)
	var alvo_set := _item(painel, true)
	if painel != null and painel.has_method("mostrar_comparacao") and not alvo_set.is_empty():
		painel.call("select_item", str(alvo_set.get("uid", "")))
		painel.call("mostrar_comparacao", alvo_set, Vector2(520, 220))
	await _wait(6)
	await _salvar("tooltip_meu_set.png")
	if painel != null and painel.has_method("mostrar_aba"):
		painel.call("mostrar_aba", "equipar")
	await _wait(6)
	var vista := painel.find_child("EquiparPainel", true, false) if painel != null else null
	if vista != null and vista.has_method("selecionar_slot"):
		vista.call("selecionar_slot", "arma")
	await _wait(6)
	var alvo := _item(painel, true)
	if vista != null and vista.has_method("mostrar_comparacao") and not alvo.is_empty():
		vista.call("mostrar_comparacao", str(alvo.get("uid", "")), Vector2(640, 180))
	await _wait(6)
	await _salvar("tooltip_equipar.png")
	print("CAPTURE_OK")
	quit(0)


func _item(painel: Node, melhor: bool) -> Dictionary:
	if painel == null or not painel.has_method("get_items"):
		return {}
	var itens: Array = painel.call("get_items")
	var Tooltip := preload("res://scripts/ui/TooltipComparacao.gd")
	var escolha := {}
	var melhor_delta := -99999.0 if melhor else 99999.0
	for item in itens:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if str(row.get("slot", "")) == "":
			continue
		var equipado: Dictionary = Tooltip.equipado_no_slot(itens, str(row.get("slot", "")))
		if equipado.is_empty() or str(equipado.get("uid", "")) == str(row.get("uid", "")):
			continue
		var poder := 0.0
		for diff in Tooltip.diferencas(row, equipado):
			poder += float(diff.get("delta", 0))
		if melhor and poder > 0.0 and poder > melhor_delta:
			melhor_delta = poder
			escolha = row
		elif not melhor and poder < 0.0 and poder < melhor_delta:
			melhor_delta = poder
			escolha = row
	if escolha.is_empty() and melhor:
		for item in itens:
			if not (item is Dictionary):
				continue
			var row: Dictionary = item
			if str(row.get("slot", "")) == "" or bool(row.get("equipado", false)):
				continue
			var equipado: Dictionary = Tooltip.equipado_no_slot(itens, str(row.get("slot", "")))
			if equipado.is_empty():
				return row
	return escolha


func _salvar(nome: String) -> void:
	await _wait(2)
	var img := root.get_viewport().get_texture().get_image()
	print("CAPTURE ", OUT_DIR.path_join(nome), " err=", img.save_png(OUT_DIR.path_join(nome)))
