extends SceneTree
## Captura o painel AR de Consumíveis: visão geral, detalhe e buffs ativos.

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


func _seed() -> void:
	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	if save != null:
		save.save_data["tutorial_visto"] = true
		save.save_data["nome"] = "Herói"
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()
	if save == null:
		return
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	var bag: Array = save.save_data["inv"]
	bag.append({
		"uid": "cap_elixir_forca",
		"nome": "Elixir de Força",
		"tipo": "consumivel",
		"categoria": "consumivel",
		"efeito": "atk_temp",
		"valor": 0.15,
		"duracao": 60,
		"raridade": "raro",
		"quantidade": 2,
	})
	bag.append({
		"uid": "cap_pocao_forca",
		"nome": "Poção de Força",
		"tipo": "consumivel",
		"categoria": "consumivel",
		"efeito": "atk_buff",
		"duracao": 10,
		"raridade": "incomum",
		"quantidade": 1,
	})
	save.save_data["inv"] = bag
	var buffs := root.get_node_or_null("Buffs")
	if buffs != null and buffs.has_method("apply"):
		buffs.apply("forca", "atk", 0.15, 52.0)
		buffs.apply("velocidade", "speed", 0.20, 24.0)


func _run() -> void:
	_seed()
	var packed := load("res://scenes/ui/Consumables.tscn") as PackedScene
	var panel := packed.instantiate() as Control
	root.add_child(panel)
	await _wait(10)
	if panel.has_method("icon_sources"):
		print("ICON_SOURCES: " + ",".join(panel.call("icon_sources")))
	await _snap("consumiveis_visao_geral.png")
	if panel.has_method("select_by_name"):
		panel.call("select_by_name", "Elixir de Força")
	await _wait(6)
	await _snap("consumiveis_detalhe.png")
	if panel.has_method("set_filter"):
		panel.call("set_filter", "buff")
	await _wait(6)
	await _snap("consumiveis_buffs_ativos.png")
	quit(0)
