extends SceneTree
## Captura offscreen os 5 painéis v99.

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
	var save: Node = root.get_node_or_null("SaveManager")
	var inv: Node = root.get_node_or_null("InventorySys")
	if save != null:
		if save.has_method("reset_progress"):
			save.reset_progress()
		save.save_data["tutorial_visto"] = true
		save.save_data["ouro"] = 2400
		save.save_data["jade"] = 40
		var mat: Dictionary = save.save_data.get("mat", {})
		mat["selo"] = 6
		mat["frag"] = 40
		mat["essencia"] = 20
		mat["perola"] = 3
		save.save_data["mat"] = mat
	if inv != null:
		inv.ensure_ready()
		inv.select(0)
		if save != null and inv.get_raw_inventory().size() > 0:
			var inv_list: Array = save.save_data.get("inv", [])
			if inv_list.size() > 0 and inv_list[0] is Dictionary:
				var item: Dictionary = inv_list[0]
				item["bencao"] = 1
				item["qualidade"] = 0
				item["forge"] = 12
				item["xp"] = 1000
				item["raridade"] = "divino"
				item["set"] = "dragao"
				inv_list[0] = item
			if inv_list.size() > 1 and inv_list[1] is Dictionary:
				var item2: Dictionary = inv_list[1]
				item2["set"] = "dragao"
				inv_list[1] = item2
			if inv_list.size() > 2 and inv_list[2] is Dictionary:
				var item3: Dictionary = inv_list[2]
				item3["set"] = "dragao"
				inv_list[2] = item3
			save.save_data["inv"] = inv_list
			save.save_data["eq"] = {
				"arma": inv_list[0] if inv_list.size() > 0 else {},
				"armadura": inv_list[1] if inv_list.size() > 1 else {},
				"capacete": inv_list[2] if inv_list.size() > 2 else {},
			}
			save.store()
			var eq := root.get_node_or_null("EquipSys")
			if eq != null and eq.has_method("_load_from_save"):
				eq.call("_load_from_save")

	var packed := load("res://scenes/ui/v99/V99Hub.tscn") as PackedScene
	var hub := packed.instantiate() as Control
	root.add_child(hub)
	await _wait(10)
	# InventorySys.normalize reduz raridades fora do enum visual; reaplica Divino só para a captura.
	if save != null:
		var inv_after: Array = save.save_data.get("inv", [])
		if inv_after.size() > 0 and inv_after[0] is Dictionary:
			(inv_after[0] as Dictionary)["raridade"] = "divino"
			(inv_after[0] as Dictionary)["forge"] = 12
			(inv_after[0] as Dictionary)["xp"] = 1000
			(inv_after[0] as Dictionary)["bencao"] = 1
			save.save_data["inv"] = inv_after
		hub.call("refresh")
		await _wait(4)

	var shots := {
		"bencao": "painel_v99_bencao.png",
		"qualidade": "painel_v99_qualidade.png",
		"espiritual": "painel_v99_refino_espiritual.png",
		"evolucao": "painel_v99_evolucao_raridade.png",
		"sets": "painel_v99_sets.png",
	}
	for id in ["bencao", "qualidade", "espiritual", "evolucao", "sets"]:
		hub.call("open_panel", id)
		await _wait(8)
		await _snap(str(shots[id]))
	quit(0)
