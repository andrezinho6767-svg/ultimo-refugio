extends SceneTree
## Confere se itens/classes de exemplo resolvem para texturas reais e se o fallback não quebra.

const Boot := preload("res://ui/icons/icon_binder_boot.gd")

var passed := 0
var failed := 0
var found_items := 0
var fallback_items := 0
var missing: PackedStringArray = []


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
	var inv := root.get_node_or_null("InventorySys")
	var save := root.get_node_or_null("SaveManager")
	check(save != null, "SaveManager presente")
	check(inv != null, "InventorySys presente")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
	if inv != null:
		inv.ensure_ready()

	var samples: Array[ItemData] = []
	if inv != null:
		for entry in inv.get_entries("todos"):
			var item: ItemData = entry.get("item") as ItemData
			if item != null:
				samples.append(item)
	check(samples.size() > 0, "Há itens de exemplo na mochila (%d)" % samples.size())

	for item in samples:
		var path := IconCatalog.path_for_item(item, "warrior")
		var tex := IconCatalog.texture_for_item(item, "warrior")
		if tex != null and path != "":
			found_items += 1
			print("ICON: %s -> %s" % [item.display_name(), path])
		else:
			fallback_items += 1
			missing.append(item.display_name())
			print("FALLBACK: %s" % item.display_name())

	check(found_items > 0, "Pelo menos um item de exemplo resolveu ícone real (%d)" % found_items)
	var gear_ok := 0
	var gear_total := 0
	for item in samples:
		if item.is_equipment():
			gear_total += 1
			if IconCatalog.texture_for_item(item, "warrior") != null:
				gear_ok += 1
	check(gear_ok == gear_total and gear_total > 0, "Todos os equipamentos de exemplo têm ícone (%d/%d)" % [gear_ok, gear_total])

	var mats_ok := 0
	for mid in ["pedra", "pedra_2", "broca", "frag", "perola", "selo"]:
		if IconCatalog.texture_for_material(mid) != null:
			mats_ok += 1
		else:
			missing.append("material:" + mid)
	check(mats_ok >= 5, "Materiais/pedras de exemplo resolvem ícone (%d)" % mats_ok)

	var gems_ok := 0
	for gid in ["dragao", "fenix", "tartaruga", "furia"]:
		if IconCatalog.texture_for_gem(gid) != null:
			gems_ok += 1
		else:
			missing.append("gema:" + gid)
	check(gems_ok == 4, "As 4 gemas resolvem ícone (%d)" % gems_ok)

	var class_ok := 0
	for cid in ["warrior", "trojan", "archer", "taoist", "ninja"]:
		var cpath := IconCatalog.path_for_class(cid)
		var ctex := IconCatalog.texture_for_class(cid)
		if ctex != null:
			class_ok += 1
			print("CLASS: %s -> %s" % [cid, cpath])
		else:
			missing.append("classe:" + cid)
	check(class_ok == 5, "As 5 classes resolvem ícone (%d)" % class_ok)

	var ghost := ItemData.new()
	ghost.nome = "Item Fantasma Sem Arte"
	ghost.slot = "slot_inexistente_xyz"
	ghost.categoria = ItemData.CATEGORIA_EQUIPAMENTO
	ghost.raridade = "comum"
	var ghost_tex := IconCatalog.texture_for_item(ghost)
	check(ghost_tex == null, "Fallback: item sem ícone devolve null")
	check(IconCatalog.texture_for_class("classe_inexistente_xyz") == null, "Fallback: classe sem ícone devolve null")
	check(IconCatalog.texture_for_material("material_inexistente_xyz") == null, "Fallback: material sem ícone devolve null")
	check(IconCatalog.load_texture("res://ui/icons/i/nao_existe.webp") == null, "Fallback: caminho ausente não carrega textura")
	check(FileAccess.file_exists("res://assets/icons/i/arma-warrior-n1.webp"), "assets/icons/i tem a arte da arma")
	check(IconCatalog.path_for_item(samples[0], "warrior").begins_with("res://assets/icons/"), "Catálogo resolve pelo caminho assets/icons")
	var sword := IconCatalog.texture_for_item(samples[0], "warrior")
	check(sword != null and sword.get_width() >= 64 and sword.get_height() >= 64, "Textura real da arma tem pelo menos 64px")

	# Confirma que r/ é recurso, não moldura: pedra1 existe e não há moldura de raridade.
	check(IconCatalog.path_for_material("pedra").ends_with("pedra1.webp") or IconCatalog.path_for_material("pedra").ends_with("pedra1.png"),
		"Pasta r/ resolve Pedra +1")
	check(not FileAccess.file_exists("res://ui/icons/r/comum.webp") and not FileAccess.file_exists("res://assets/icons/r/comum.webp"),
		"Pasta r/ não contém moldura de raridade 'comum'")

	Boot.ensure(self)
	var bag := load("res://scenes/ui/Bag.tscn") as PackedScene
	check(bag != null, "Bag.tscn carrega")
	if bag != null:
		var bag_node := bag.instantiate()
		root.add_child(bag_node)
		await process_frame
		await process_frame
		var binder := Boot.ensure(self)
		if binder != null and binder.has_method("bind_now"):
			binder.call("bind_now")
		await process_frame
		var arts := _count_art(bag_node)
		check(arts > 0, "Mochila recebeu ícones reais via adaptador (%d)" % arts)
		var art := _first_art(bag_node)
		check(art != null and art.size.x >= 48.0 and art.size.y >= 48.0, "Ícone do slot tem pelo menos 48x48 (%.0fx%.0f)" % [art.size.x if art != null else 0.0, art.size.y if art != null else 0.0])
		bag_node.queue_free()
		await process_frame

	print("COVERAGE: icons=%d fallback=%d missing=%s" % [found_items, fallback_items, ", ".join(missing)])
	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _first_art(node: Node) -> TextureRect:
	if node is TextureRect and node.name == "IconArt" and (node as TextureRect).texture != null:
		return node as TextureRect
	for child in node.get_children():
		var found := _first_art(child)
		if found != null:
			return found
	return null


func _count_art(node: Node) -> int:
	var n := 0
	if node is TextureRect and node.name == "IconArt" and (node as TextureRect).texture != null:
		n += 1
	for child in node.get_children():
		n += _count_art(child)
	return n
