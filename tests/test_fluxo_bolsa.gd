extends SceneTree
# Fluxo real por clique: tutorial inicial -> pausa -> continuar -> tutorial -> pausa -> resultados -> lobby.
# Bolsa com 450 itens: grade dentro de ScrollContainer e acesso ao último item.

var passed := 0
var failed := 0
var out_dir := ""

func check(c: bool, msg: String) -> void:
	if c:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.substr(6)
	call_deferred("_run")

func frames(n: int = 6) -> void:
	for i in n:
		await process_frame

func click(b: Control) -> void:
	if b == null:
		return
	var pos := b.get_global_rect().get_center()
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	root.push_input(mm, true)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev, true)
		await process_frame
	await frames(3)

func snap(n: String) -> void:
	if out_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.get_texture().get_image().save_png(out_dir.path_join(n))

func _run() -> void:
	var save := root.get_node("SaveManager")
	save.save_data["tutorial_visto"] = false
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await frames(15)
	var ds := get_nodes_in_group("combat_director")
	check(not ds.is_empty(), "Combate aberto")
	if ds.is_empty():
		quit(1)
		return
	var d = ds[0]
	var tut = d.find_child("TutorialOverlay", true, false)
	check(tut != null and tut.visible, "Tutorial inicial visível")
	d.pause_game()
	await frames(4)
	await snap("16_pausa_com_tutorial.png")
	await click(d._pause.find_child("Resume", true, false))
	check(not paused and not d.is_paused(), "Clique em Continuar funciona mesmo com tutorial inicial")
	check(tut != null and tut.visible and not bool(save.save_data.get("tutorial_visto", false)), "Continuar preserva tutorial ainda não dispensado")
	d.pause_game()
	await frames(4)
	await click(d._pause.find_child("Lobby", true, false))
	check(d.finished and d._results.visible, "Clique em Voltar ao lobby na pausa abre resultados")
	await click(d._results.find_child("BackToLobby", true, false))
	await frames(12)
	check(current_scene.scene_file_path == "res://scenes/lobby/Lobby.tscn" and not paused, "Pausa -> Lobby concluído e jogo despausado")
	var fader = root.get_node("GameFlow").get_node_or_null("SceneFader")
	if fader != null:
		await create_timer(0.3, true).timeout
		check((fader.get_child(0) as ColorRect).color.a < 0.01, "Transição termina totalmente transparente")

	var inv: Array = []
	for i in 450:
		inv.append({"nome": "Item de teste %d" % (i + 1), "slot": "anel", "stats": {"atk": 1}, "forge": 0, "raridade": "comum"})
	save.save_data["inv"] = inv
	change_scene_to_file("res://scenes/ui/Bag.tscn")
	await frames(15)
	var bag := current_scene
	var scroll := bag.get_node_or_null("Panel/ItemScroll") as ScrollContainer
	check(scroll != null, "Bolsa possui ScrollContainer")
	if scroll != null:
		var grid := scroll.get_node("GridContainer") as GridContainer
		check(grid.get_child_count() == 450, "Bolsa carrega 450 itens")
		var vr := root.get_visible_rect()
		var back := bag.get_node("Panel/Back") as Control
		var bar := bag.get_node("ActionBar") as Control
		check(vr.encloses(scroll.get_global_rect()), "Área de rolagem dentro da tela")
		check(not scroll.get_global_rect().intersects(back.get_global_rect()) and not scroll.get_global_rect().intersects(bar.get_global_rect()), "Rolagem não sobrepõe Voltar nem barra de ações")
		check(grid.size.x <= scroll.size.x + 1.0, "Grade ajustada à largura da rolagem")
		var sb := scroll.get_v_scroll_bar()
		check(sb.max_value > sb.page, "Barra de rolagem vertical ativa")
		await create_timer(0.3, true).timeout
		await snap("17_bolsa_450_topo.png")
		scroll.scroll_vertical = int(sb.max_value)
		await frames(5)
		var last := grid.get_node("Item_449") as Button
		check(scroll.get_global_rect().intersects(last.get_global_rect()), "Último item alcançável pela rolagem")
		var before := scroll.scroll_vertical
		await click(last)
		await frames(4)
		check(str(save.save_data.inv[449].nome) in (bag._detail.text), "Seleção do último item funciona")
		check(scroll.scroll_vertical > 0 and abs(scroll.scroll_vertical - before) < 10, "Selecionar item preserva posição da rolagem")
		await snap("18_bolsa_450_fim.png")
	print("RESULTADO FLUXO E BOLSA: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
