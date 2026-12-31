extends SceneTree
## Captura offscreen dos 7 painéis avançados.

var out_dir: String = "/opt/cursor/artifacts"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _snap(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute(out_dir)
		img.save_png(out_dir.path_join(fname))
		print("SNAP: " + fname)
	else:
		print("SNAP_FAIL: " + fname)


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	if save != null:
		save.save_data["tutorial_visto"] = true
		save.save_data["ouro"] = 4200
		save.save_data["jade"] = 60
		if not (save.save_data.get("mat", null) is Dictionary):
			save.save_data["mat"] = {}
		save.save_data.mat["frag"] = 18
		save.save_data.mat["selo"] = 5
		save.save_data.mat["essencia"] = 3
		save.save_data.mat["perola"] = 2
		save.save_data.mat["pedra_encaixada"] = 6
		if not (save.save_data.get("gem", null) is Dictionary):
			save.save_data["gem"] = {}
		save.save_data.gem["dragao"] = 6
		save.save_data.gem["fenix"] = 3
		save.save_data.gem["tartaruga"] = 2
		save.save_data.gem["furia"] = 1
		var bag: Array = save.save_data.get("inv", [])
		bag.append({
			"nome": "Lâmina Divina",
			"slot": "arma",
			"stats": {"atk": 22, "crit": 4, "def": 3, "vida": 18},
			"forge": 12,
			"raridade": "divino",
			"sockets": 2,
			"gems": ["dragao"],
			"qualidade": 1,
			"pd": 1,
			"bencao": 1,
			"esp_atk": 2,
		})
		save.save_data["inv"] = bag
		save.store()
	if inv != null:
		inv.ensure_ready()
		inv.select(save.save_data.inv.size() - 1)

	change_scene_to_file("res://scenes/ui/AdvancedItems.tscn")
	await _wait(12)
	var hub := current_scene
	if save != null and hub != null:
		var bag2: Array = save.save_data.get("inv", [])
		if not bag2.is_empty() and bag2[bag2.size() - 1] is Dictionary:
			bag2[bag2.size() - 1]["raridade"] = "divino"
			bag2[bag2.size() - 1]["forge"] = 12
			save.save_data["inv"] = bag2
		hub.set("item_index", bag2.size() - 1)
		hub.call("refresh")
		await _wait(2)
	var shots := {
		"pd": "painel_pedra_encaixada.png",
		"bencao": "painel_bencao.png",
		"polimento": "painel_polimento.png",
		"espiritual": "painel_refino_espiritual.png",
		"compose": "painel_compose.png",
		"evolucao": "painel_evolucao_raridade.png",
		"gemas": "painel_fusao_gemas.png",
	}
	if hub != null:
		for id in shots.keys():
			hub.call("open_panel", str(id))
			await _wait(6)
			await _snap(str(shots[id]))
		await _snap("hub_itens_avancados.png")
	quit(0)
