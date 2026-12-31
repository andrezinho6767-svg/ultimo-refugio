extends SceneTree
## Validação ponta a ponta da Mochila e da Forja (headless).

var passed := 0
var failed := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await process_frame
	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	var forge := root.get_node_or_null("ForgeSys")
	check(save != null, "SaveManager autoload presente")
	check(inv != null, "InventorySys autoload presente")
	check(forge != null, "ForgeSys autoload presente")
	if save == null or inv == null or forge == null:
		_finish()
		return

	save.reset_progress()
	inv.ensure_ready()
	check(inv.item_count() > 0, "Mochila gera itens de exemplo quando o save está vazio")
	check(inv.get_gold() >= 300, "Ouro de teste disponível")
	check(int(forge.get_stone_count(1)) >= 2, "Pedra +1 disponível para forjar")

	var entries: Array = inv.get_entries("todos")
	check(entries.size() >= inv.item_count(), "Grid unificado lista itens + materiais/gemas")
	var eq_entries: Array = inv.get_entries("equipamento")
	check(eq_entries.size() > 0, "Filtro de equipamentos retorna itens")
	var cons_entries: Array = inv.get_entries("consumivel")
	check(cons_entries.size() > 0, "Filtro de consumíveis retorna itens")
	var mat_entries: Array = inv.get_entries("material")
	check(mat_entries.size() > 0, "Filtro de materiais retorna pedras/gemas")

	var gear_idx := -1
	var raw: Array = inv.get_raw_inventory()
	for i in raw.size():
		if raw[i] is Dictionary and str(raw[i].get("slot", "")) != "":
			gear_idx = i
			break
	check(gear_idx >= 0, "Há equipamento forjável na mochila")
	var item: Dictionary = raw[gear_idx]
	var preview: Dictionary = forge.preview_forge(item)
	check(int(preview.get("proximo_nivel", 0)) == int(item.get("forge", 0)) + 1, "Preview mostra o próximo nível")
	check(int(preview.get("ouro", 0)) > 0, "Preview informa ouro necessário")
	check(str(preview.get("pedra_nome", "")).begins_with("Pedra"), "Preview informa a pedra necessária")

	var data := ItemData.from_dict(item, gear_idx)
	var desc: String = inv.describe_item(data)
	check(data.display_name() in desc, "Descrição inclui o nome do item")
	check("Raridade" in desc, "Descrição inclui raridade")
	check("Soquetes" in desc, "Descrição inclui soquetes")

	# Forja: falta de material
	var saved_pedra := int(save.save_data.mat.get("pedra", 0))
	save.save_data.mat["pedra"] = 0
	save.save_data.mat["pedra_1"] = 0
	var blocked: Dictionary = forge.forge(gear_idx)
	check(not bool(blocked.get("success", true)) and str(blocked.get("msg", "")).contains("Material insuficiente"),
		"Forja bloqueia sem pedra: " + str(blocked.get("msg", "")))
	save.save_data.mat["pedra"] = maxi(8, saved_pedra)
	save.save_data.mat["pedra_1"] = save.save_data.mat["pedra"]
	save.save_data.ouro = 100000

	var upgraded := false
	var last_msg := ""
	for _t in 24:
		var r: Dictionary = forge.forge(gear_idx)
		last_msg = str(r.get("msg", ""))
		if bool(r.get("success", false)):
			upgraded = true
			break
	check(upgraded, "Forja consegue aprimorar com recursos: " + last_msg)
	check(int(save.save_data.inv[gear_idx].get("forge", 0)) >= 1, "Item persistiu o novo nível de forja")

	# Fusão
	save.save_data.mat["pedra"] = 10
	save.save_data.mat["pedra_1"] = 10
	var before_p2 := int(save.save_data.mat.get("pedra_2", 0))
	var fused: Dictionary = forge.fuse_stones(1)
	check(bool(fused.get("success", false)), "Fusão 10× Pedra +1 → Pedra +2: " + str(fused.get("msg", "")))
	check(int(save.save_data.mat.get("pedra", 0)) == 0, "Fusão consumiu as Pedras +1")
	check(int(save.save_data.mat.get("pedra_2", 0)) == before_p2 + 1, "Fusão gerou Pedra +2")

	# Soquete + gema
	save.save_data.inv[gear_idx]["sockets"] = 0
	save.save_data.inv[gear_idx]["gems"] = []
	save.save_data.mat["perola"] = maxi(1, int(save.save_data.mat.get("perola", 0)))
	save.save_data.gem["dragao"] = maxi(1, int(save.save_data.gem.get("dragao", 0)))
	var sock: Dictionary = forge.open_socket(gear_idx)
	check(bool(sock.get("success", false)), "Abre o 1º soquete com Pérola")
	var gems_before := int(save.save_data.gem.get("dragao", 0))
	var ins: Dictionary = forge.insert_gem(gear_idx, "dragao")
	check(bool(ins.get("success", false)), "Engasta gema do inventário: " + str(ins.get("msg", "")))
	check(int(save.save_data.gem.get("dragao", 0)) == gems_before - 1, "Engaste consome a gema")
	var rem: Dictionary = forge.remove_gem(gear_idx, 0)
	check(bool(rem.get("success", false)), "Remove gema e devolve à mochila")
	check(int(save.save_data.gem.get("dragao", 0)) == gems_before, "Gema voltou ao inventário")

	# Persistência
	var forge_lv := int(save.save_data.inv[gear_idx].get("forge", 0))
	var gold_now := int(save.save_data.ouro)
	save.store()
	save.load_save()
	check(int(save.save_data.inv[gear_idx].get("forge", 0)) == forge_lv, "SaveManager recarrega o nível de forja")
	check(int(save.save_data.ouro) == gold_now, "SaveManager recarrega o ouro")
	check(int(save.save_data.mat.get("pedra_2", 0)) >= 1, "SaveManager recarrega pedras fundidas")

	# Cenas
	var bag_ps: PackedScene = load("res://scenes/ui/Bag.tscn")
	var forge_ps: PackedScene = load("res://scenes/forge/Forge.tscn")
	var hub_ps: PackedScene = load("res://scenes/ui/MochilaForja.tscn")
	check(bag_ps != null, "Cena da Mochila carrega")
	check(forge_ps != null, "Cena da Forja carrega")
	check(hub_ps != null, "Cena de teste Mochila/Forja carrega")
	if bag_ps != null:
		var bag := bag_ps.instantiate()
		root.add_child(bag)
		await process_frame
		await process_frame
		check(bag.get_node_or_null("Panel/ItemScroll/GridContainer") != null, "Mochila tem grid com rolagem")
		check(bag.get_node_or_null("ActionBar/EquipBtn") != null, "Mochila tem botão Equipar")
		check(bag.get_node_or_null("Panel/FilterTabs/Filter_material") != null, "Mochila tem aba Materiais")
		var grid := bag.get_node("Panel/ItemScroll/GridContainer") as GridContainer
		check(grid.get_child_count() > 0, "Grid da Mochila populado")
		bag.queue_free()
		await process_frame
	if forge_ps != null:
		var fp := forge_ps.instantiate()
		root.add_child(fp)
		await process_frame
		await process_frame
		check(fp.get_node_or_null("Panel/List") != null, "Forja mantém lista de itens")
		check(fp.get_node_or_null("Panel/ForgeBtn") != null, "Forja tem botão Forjar")
		check(fp.get_node_or_null("Panel/FuseBtn") != null, "Forja tem botão Fundir")
		check(fp.get_node_or_null("Panel/InsertGemBtn") != null, "Forja tem botão Engastar")
		check(fp.find_child("MaterialsHeader", true, false) != null, "Forja exibe cabeçalho de materiais")
		fp.queue_free()
		await process_frame

	_finish()


func _finish() -> void:
	print("RESULTADO MOCHILA/FORJA: %d PASS, %d FAIL" % [passed, failed])
	quit(0 if failed == 0 else 1)
