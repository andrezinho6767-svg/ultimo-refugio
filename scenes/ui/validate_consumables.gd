extends SceneTree
## Abre o painel de Consumíveis, confere itens, ícones, filtros, fallback e ações.

const Catalog := preload("res://ui/consumables/consumable_catalog.gd")
const Icons := preload("res://ui/consumables/consumable_icons.gd")
const Factory := preload("res://ui/consumables/consumables_factory.gd")
const Style := preload("res://ui/consumables/consumable_style.gd")

var passes := 0
var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _seed() -> void:
	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()
	if save == null:
		return
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	var bag: Array = save.save_data["inv"]
	bag.append({
		"uid": "teste_elixir_forca",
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
		"uid": "teste_pocao_vida_extra",
		"nome": "Poção de Vida",
		"tipo": "consumivel",
		"categoria": "consumivel",
		"efeito": "cura",
		"valor": 50,
		"raridade": "comum",
		"quantidade": 1,
	})
	save.save_data["inv"] = bag
	if inv != null and inv.has_method("normalize_inventory"):
		inv.normalize_inventory()
	var buffs := root.get_node_or_null("Buffs")
	if buffs != null and buffs.has_method("apply"):
		buffs.apply("forca", "atk", 0.15, 45.0)


func _run() -> void:
	await _wait(2)
	check(ResourceLoader.exists("res://scenes/ui/Consumables.tscn"), "Cena Consumables.tscn existe")
	check(ResourceLoader.exists("res://scenes/ui/ConsumablesTest.tscn"), "Cena de teste existe")
	check(Catalog.catalog_table().has("pocao_vida"), "data/consumables.json tem pocao_vida")
	check(Catalog.catalog_table().has("elixir_forca"), "data/consumables.json tem elixir_forca")
	check(Style.rarity_color("raro").is_equal_approx(Color(0.30, 0.66, 0.98)), "Cor de raridade rara igual à da Mochila")

	_seed()
	var packed := load("res://scenes/ui/Consumables.tscn") as PackedScene
	check(packed != null, "PackedScene de Consumíveis carrega")
	var panel := packed.instantiate() as Control
	check(panel != null, "Painel instancia")
	root.add_child(panel)
	await _wait(6)

	check(panel.find_child("ItemGrid", true, false) != null, "Grid de itens presente")
	check(panel.find_child("DetailPanel", true, false) != null, "Painel de detalhe presente")
	check(panel.find_child("ActiveBuffs", true, false) != null, "Seção de buffs ativos presente")
	check(panel.find_child("Filter_pocao", true, false) != null, "Filtro Poções presente")
	check(panel.find_child("Filter_buff", true, false) != null, "Filtro Buffs presente")
	check(panel.find_child("Filter_todos", true, false) != null, "Filtro Todos presente")
	check(panel.find_child("UseBtn", true, false) != null, "Botão Usar presente")
	var use_label := panel.find_child("UseBtn", true, false) as Button
	check(use_label != null and use_label.text == "Usar Poção", "Botão Usar Poção")
	check(panel.find_child("QuickslotBtn", true, false) != null, "Botão de atalho presente")
	var quick_label := panel.find_child("QuickslotBtn", true, false) as Button
	check(quick_label != null and quick_label.text == "Definir Atalho", "Botão Definir Atalho")
	check(use_label != null and use_label.get_node_or_null("HoldButton") != null, "Usar Poção tem modo segurar")
	check(panel.find_child("BackBtn", true, false) != null, "Botão Voltar presente")

	var total := int(panel.call("visible_count"))
	check(total >= 3, "Filtro Todos lista poções e elixir (%d)" % total)

	panel.call("set_filter", "pocao")
	await _wait(3)
	var pocoes := int(panel.call("visible_count"))
	check(pocoes >= 2, "Filtro Poções mostra poções (%d)" % pocoes)
	var so_pocao := true
	for slot in panel.find_child("ItemGrid", true, false).get_children():
		if slot is Button and "entry" in slot and not slot.entry.is_empty():
			if str(slot.entry.get("grupo", "")) != "pocao":
				so_pocao = false
	check(so_pocao, "Filtro Poções não mistura buffs")

	panel.call("set_filter", "buff")
	await _wait(3)
	var buffs_n := int(panel.call("visible_count"))
	check(buffs_n >= 1, "Filtro Buffs mostra o elixir (%d)" % buffs_n)

	panel.call("set_filter", "todos")
	await _wait(2)
	panel.call("select_by_name", "Elixir de Força")
	await _wait(2)
	var detail := panel.find_child("DetailName", true, false) as Label
	check(detail != null and detail.text.contains("Elixir"), "Detalhe mostra o nome do elixir")
	var body := panel.find_child("DetailBody", true, false) as RichTextLabel
	check(body != null and body.text.contains("Duração"), "Detalhe mostra duração")
	check(body != null and body.text.contains("Onde se obtém"), "Detalhe mostra origem")
	check(body != null and body.text.contains("Empilhamento"), "Detalhe mostra empilhamento")

	var title := panel.find_child("Title", true, false) as Label
	check(title != null and title.get_theme_font_size("font_size") >= 20, "Título com fonte ≥ 20px")
	var small_font := false
	for lbl in panel.find_children("*", "Label", true, false):
		if lbl is Label and (lbl as Label).get_theme_font_size("font_size") < 16:
			small_font = true
			print("FONT_LT_16: " + str(lbl.name) + " " + str((lbl as Label).text))
	check(not small_font, "Todas as Labels usam fonte ≥ 16px")
	var body_font := panel.find_child("DetailBody", true, false) as RichTextLabel
	check(body_font != null and body_font.get_theme_font_size("normal_font_size") >= 16, "Detalhe com fonte ≥ 16px")

	var sources: PackedStringArray = panel.call("icon_sources")
	check(sources.size() > 0, "Slots reportam origem de ícone")
	var fallback_ok := true
	for src in sources:
		if src != "placeholder" and src != "catalog" and src != "asset":
			fallback_ok = false
	check(fallback_ok, "Ícones usam catalog, asset ou placeholder")

	var slot_ok := true
	var icon_ok := true
	for slot in panel.find_child("ItemGrid", true, false).get_children():
		if slot is Button and slot.has_method("icon_display_size"):
			var sz: Vector2 = slot.call("icon_display_size")
			if sz.x < 48.0 or sz.y < 48.0:
				icon_ok = false
			if str(slot.icon_source) == "placeholder" and (sz.x < 64.0 or sz.y < 64.0):
				slot_ok = false
			var icon_node := slot.get_node_or_null("Icon") as TextureRect
			if icon_node == null or icon_node.texture == null:
				slot_ok = false
	check(icon_ok, "Ícones dos slots têm no mínimo 48x48")
	check(slot_ok, "Placeholder visível de no mínimo 64x64 quando o ícone real falta")
	var detail_icon := panel.find_child("DetailIcon", true, false) as TextureRect
	check(detail_icon != null and detail_icon.custom_minimum_size.x >= 64.0 and detail_icon.custom_minimum_size.y >= 64.0, "Ícone do detalhe ≥ 64x64")
	check(detail_icon != null and detail_icon.texture != null, "Detalhe mostra textura (real ou placeholder)")

	var icons_on_disk := DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://assets/icons")) \
		or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://ui/icons"))
	if Icons.catalog_available() or icons_on_disk:
		var mana: Dictionary = Icons.resolve({"nome": "Poção de Mana", "efeito": "energia", "id": "pocao_mana", "grupo": "pocao", "raw": {"nome": "Poção de Mana", "tipo": "consumivel", "efeito": "energia", "valor": 30}})
		var elixir: Dictionary = Icons.resolve({"nome": "Elixir de Força", "efeito": "atk_temp", "id": "elixir_forca", "grupo": "buff", "raw": {"nome": "Elixir de Força", "tipo": "consumivel", "efeito": "atk_temp", "valor": 0.15}})
		check(str(mana.get("source", "")) != "placeholder", "Poção de Mana carrega ícone real (%s %s)" % [str(mana.get("source", "")), str(mana.get("path", ""))])
		check(str(elixir.get("source", "")) != "placeholder", "Elixir de Força carrega ícone real (%s %s)" % [str(elixir.get("source", "")), str(elixir.get("path", ""))])
		var real_slots := 0
		for src in sources:
			if src != "placeholder":
				real_slots += 1
		check(real_slots >= 1, "Pelo menos um slot do grid mostra ícone real (%d)" % real_slots)
	else:
		var all_ph := true
		for src in sources:
			if src != "placeholder":
				all_ph = false
		check(all_ph, "Sem IconCatalog/assets, todos os ícones caem no placeholder")
		var resolved: Dictionary = Icons.resolve({"nome": "Poção de Vida", "efeito": "cura", "id": "pocao_vida"})
		check(str(resolved.get("source", "")) == "placeholder", "Adaptador resolve placeholder para poção")
		check(resolved.get("texture", null) is Texture2D, "Placeholder gera textura 64x64")
		var ph := resolved.get("texture") as Texture2D
		check(ph != null and ph.get_width() >= 64 and ph.get_height() >= 64, "Textura placeholder ≥ 64x64")

	var use_btn := panel.find_child("UseBtn", true, false) as Button
	var quick_btn := panel.find_child("QuickslotBtn", true, false) as Button
	check(use_btn != null and use_btn.disabled, "Usar fica desabilitado fora de combate / sem API de elixir")
	check(quick_btn != null and quick_btn.disabled, "Atalho rápido desabilitado (sem API)")
	var save := root.get_node_or_null("SaveManager")
	var before := 0
	if save != null and save.save_data.get("inv", null) is Array:
		before = (save.save_data["inv"] as Array).size()
	panel.call("try_use_selected")
	panel.call("try_assign_quickslot")
	await _wait(2)
	var after := before
	if save != null and save.save_data.get("inv", null) is Array:
		after = (save.save_data["inv"] as Array).size()
	check(after == before, "Preview/TODO não altera o inventário (%d)" % after)
	var status := panel.find_child("StatusLabel", true, false) as Label
	check(status != null and (status.text.contains("TODO") or status.text.contains("preview") or status.text.contains("Preview")), "Status deixa o TODO claro")

	check(int(panel.call("active_buff_count")) >= 1, "Buff ativo aparece na seção")
	var buff_row := panel.find_child("Buff_forca", true, false)
	check(buff_row != null, "Linha do buff forca presente")
	if buff_row != null:
		var bar := buff_row.get_node_or_null("BuffBar") as ProgressBar
		var tempo := buff_row.get_node_or_null("BuffTime") as Label
		check(bar != null and bar.value > 0.0, "Barra de tempo restante preenchida")
		check(tempo != null and tempo.text.contains("s"), "Contagem de tempo restante visível")

	var host := Control.new()
	host.name = "OverlayHost"
	root.add_child(host)
	var overlay := Factory.open_overlay(host)
	await _wait(3)
	check(overlay != null and host.find_child("ConsumablesPanel", true, false) != null, "Factory abre overlay independente")
	Factory.close_overlay(host)
	await _wait(2)

	# ESC / Voltar: em standalone o painel tenta voltar ao lobby; aqui só conferimos o método.
	check(panel.has_method("_go_back"), "Painel trata Voltar/ESC")

	panel.queue_free()
	host.queue_free()
	_finish()


func _finish() -> void:
	print("RESULT: %d passed, %d failed" % [passes, fails])
	quit(0 if fails == 0 else 1)
