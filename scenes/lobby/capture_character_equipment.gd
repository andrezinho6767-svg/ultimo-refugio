extends SceneTree
## Captura o painel AR de Personagem: visão geral, comparação e detalhe de stats.

const Data := preload("res://ui/character/character_data.gd")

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
		save.save_data["nome"] = "Herói"
		save.save_data["classe"] = "warrior"
		save.save_data["nivel"] = 8
		save.save_data["xp_prog"] = 55
		save.save_data["ouro"] = 1850
		save.save_data["pb"] = 420
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()
	# Garante um item já equipado para a visão geral mostrar borda de raridade.
	if save != null and inv != null:
		var item_equip := root.get_node_or_null("ItemEquip")
		var eq: Dictionary = save.save_data.get("eq", {})
		if eq.is_empty() or not (eq.get("armadura", {}) is Dictionary) or (eq.get("armadura", {}) as Dictionary).is_empty():
			var bag: Array = inv.get_raw_inventory()
			for i in bag.size():
				if bag[i] is Dictionary and str(bag[i].get("slot", "")) == "armadura":
					if item_equip != null:
						item_equip.equip_from_inventory(i, "armadura")
					break
			for i in inv.get_raw_inventory().size():
				var it: Variant = inv.get_raw_inventory()[i]
				if it is Dictionary and str(it.get("slot", "")) == "capacete":
					if item_equip != null:
						item_equip.equip_from_inventory(i, "capacete")
					break

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	if tabs != null:
		tabs.call("open_tab", "heroi")
		await _wait(8)
		await _snap("personagem_visao_geral.png")
		var panel := tabs.find_child("CharacterEquipment", true, false)
		if panel != null and panel.has_method("select_slot"):
			panel.call("select_slot", "arma")
			await _wait(4)
			if panel.has_method("select_bag_index") and inv != null:
				var compat: Array = Data.compatible_bag_items(panel, "arma")
				if compat.size() > 0:
					panel.call("select_bag_index", int(compat[0].get("inv_index", -1)))
					await _wait(4)
			var tip := panel.find_child("HoverTooltip", true, false)
			if tip != null and tip.has_method("hide_tip"):
				tip.call("hide_tip")
			await _wait(2)
			await _snap("personagem_slot_comparacao.png")
			tabs.call("close_tab")
			await _wait(3)
			tabs.call("open_tab", "heroi")
			await _wait(6)
			panel = tabs.find_child("CharacterEquipment", true, false)
			if panel != null and panel.has_method("expand_stats"):
				panel.call("expand_stats", true)
				await _wait(4)
			await _snap("personagem_stats_detalhe.png")
	quit(0)
