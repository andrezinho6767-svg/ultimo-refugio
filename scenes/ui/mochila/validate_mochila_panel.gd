extends SceneTree
## Valida a estrutura base do painel isolado da Mochila, sem abrir o Lobby.

const PANEL_SCENE := "res://scenes/ui/mochila/MochilaPanel.tscn"
const SLOT_SCENE := "res://scenes/ui/mochila/MochilaSlot.tscn"
const PREVIEW_SCENE := "res://scenes/ui/mochila/MochilaPreview.tscn"
const Model := preload("res://scripts/ui/mochila/mochila_item_model.gd")
const ThemeKit := preload("res://scripts/ui/mochila/mochila_theme.gd")
const Factory := preload("res://scripts/ui/mochila/mochila_factory.gd")

var passed := 0
var failed := 0
var _equip_id := ""
var _unequip_id := ""
var _break_id := ""
var _selected_id := ""
var _closed := false
var _filter_seen := ""


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	check(absf(ThemeKit.PANEL_ALPHA - 0.70) < 0.001, "Tema da Mochila usa alpha 0.70")
	check(ResourceLoader.exists("res://themes/mochila_theme.tres"), "Recurso themes/mochila_theme.tres existe")

	var slot_packed := load(SLOT_SCENE) as PackedScene
	check(slot_packed != null, "MochilaSlot.tscn carrega")
	if slot_packed != null:
		var slot_probe := slot_packed.instantiate()
		check(slot_probe != null and slot_probe.has_method("setup_item"), "Slot tem setup_item")
		check(slot_probe != null and slot_probe.has_method("setup_empty"), "Slot tem setup_empty")
		if slot_probe != null:
			root.add_child(slot_probe)
			await _wait(1)
			slot_probe.call("setup_empty")
			check(slot_probe.get("occupied") == false, "Slot vazio fica desocupado")
			slot_probe.call("setup_item", Model.mock_items()[0], true)
			check(slot_probe.get("occupied") == true, "Slot ocupado após setup_item")
			check(str(slot_probe.get("item_id")) == "mock_espada", "Slot guarda o uid do item")
			check(Model.texture_for(Model.mock_items()[0]) != null, "Ícone real resolve para Espada de Ferro")
			check(Model.texture_for(Model.mock_items()[11]) != null, "Ícone real resolve para Pedra +1")
			slot_probe.queue_free()
			await _wait(1)

	var preview_packed := load(PREVIEW_SCENE) as PackedScene
	check(preview_packed != null, "MochilaPreview.tscn carrega")

	var panel := Factory.instantiate_panel()
	check(panel != null, "Factory instancia MochilaPanel")
	if panel == null:
		_finish()
		return
	root.add_child(panel)
	await _wait(2)

	check(panel.has_method("set_items"), "Painel expõe set_items")
	check(panel.has_signal("item_equip_requested"), "Sinal item_equip_requested")
	check(panel.has_signal("item_unequip_requested"), "Sinal item_unequip_requested")
	check(panel.has_signal("item_break_requested"), "Sinal item_break_requested")
	check(panel.has_signal("closed"), "Sinal closed")

	panel.set_items(Model.mock_items())
	await _wait(2)
	check(panel.get_items().size() == Model.mock_items().size(), "set_items guarda o mock local")
	check(panel.get_filter() == "todos", "Filtro inicial é Todos")

	var grid := panel.find_child("ItemGrid", true, false) as GridContainer
	check(grid != null, "Grade ItemGrid existe")
	if grid != null:
		check(grid.columns == 8, "Grade com 8 colunas")
		check(grid.get_child_count() >= 40, "Grade preenche slots vazios até o mínimo")
		var occupied := 0
		var empty := 0
		for child in grid.get_children():
			if bool(child.get("occupied")):
				occupied += 1
			else:
				empty += 1
		check(occupied == Model.mock_items().size(), "Um slot ocupado por item do mock")
		check(empty > 0, "Há slots vazios na grade")

	panel.filter_changed.connect(func(fid: String) -> void: _filter_seen = fid)
	panel.set_filter("equipamento")
	await _wait(2)
	check(panel.get_filter() == "equipamento", "Filtro Equipamentos aplica")
	check(_filter_seen == "equipamento", "Sinal filter_changed dispara")
	var eq_count := 0
	for item in panel.get_items():
		if Model.matches_filter(item, "equipamento"):
			eq_count += 1
	check(eq_count == 8, "Mock tem 8 equipamentos")
	if grid != null:
		var vis_occ := 0
		for child in grid.get_children():
			if bool(child.get("occupied")):
				vis_occ += 1
		check(vis_occ == eq_count, "Filtro Equipamentos reduz a grade ocupada")

	panel.set_filter("consumivel")
	await _wait(1)
	check(_occupied_count(grid) == 3, "Filtro Consumíveis mostra 3 itens")
	panel.set_filter("material")
	await _wait(1)
	check(_occupied_count(grid) == 7, "Filtro Materiais inclui materiais e gemas")
	panel.set_filter("todos")
	await _wait(1)

	panel.item_selected.connect(func(iid: String) -> void: _selected_id = iid)
	panel.select_item("mock_luvas")
	await _wait(1)
	check(panel.get_selected_id() == "mock_luvas", "select_item seleciona Luvas")
	check(_selected_id == "mock_luvas", "Sinal item_selected dispara")
	var equip_btn := panel.find_child("EquipBtn", true, false) as Button
	var unequip_btn := panel.find_child("UnequipBtn", true, false) as Button
	var break_btn := panel.find_child("BreakBtn", true, false) as Button
	check(equip_btn != null and not equip_btn.disabled, "Equipar ativo em equipamento livre")
	check(unequip_btn != null and unequip_btn.disabled, "Desequipar inativo se o item não está equipado")
	check(break_btn != null and not break_btn.disabled, "Quebrar ativo com item selecionado")

	panel.select_item("mock_espada")
	await _wait(1)
	check(unequip_btn != null and not unequip_btn.disabled, "Desequipar ativo em item equipado")
	check(equip_btn != null and equip_btn.disabled, "Equipar inativo em item já equipado")

	panel.item_equip_requested.connect(func(iid: String) -> void: _equip_id = iid)
	panel.item_unequip_requested.connect(func(iid: String) -> void: _unequip_id = iid)
	panel.item_break_requested.connect(func(iid: String) -> void: _break_id = iid)
	panel.select_item("mock_luvas")
	await _wait(1)
	if equip_btn != null:
		equip_btn.pressed.emit()
	await _wait(1)
	check(_equip_id == "mock_luvas", "Equipar emite item_equip_requested")
	panel.select_item("mock_espada")
	await _wait(1)
	if unequip_btn != null:
		unequip_btn.pressed.emit()
	await _wait(1)
	check(_unequip_id == "mock_espada", "Desequipar emite item_unequip_requested")
	if break_btn != null:
		break_btn.pressed.emit()
	await _wait(1)
	check(_break_id == "mock_espada", "Quebrar emite item_break_requested")

	var shell := panel.find_child("MochilaShell", true, false) as PanelContainer
	check(shell != null, "Shell do painel existe")
	if shell != null:
		var sb := shell.get_theme_stylebox("panel") as StyleBoxFlat
		check(sb != null and absf(sb.bg_color.a - 0.70) < 0.02, "Fundo do painel com alpha ~0.70")

	panel.closed.connect(func() -> void: _closed = true)
	var close_btn := panel.find_child("CloseBtn", true, false) as Button
	check(close_btn != null, "Botão Fechar existe")
	if close_btn != null:
		close_btn.pressed.emit()
	await _wait(1)
	check(_closed, "Fechar emite closed")
	check(panel.visible == false, "Fechar oculta o painel")

	panel.queue_free()
	await _wait(1)
	_finish()


func _occupied_count(grid: GridContainer) -> int:
	if grid == null:
		return -1
	var n := 0
	for child in grid.get_children():
		if bool(child.get("occupied")):
			n += 1
	return n


func _finish() -> void:
	print("MOCHILA_PANEL passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
