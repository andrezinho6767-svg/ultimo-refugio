extends SceneTree
## Abre o painel de Personagem pela aba Herói e confere slots, stats e classes.

const Data := preload("res://ui/character/character_data.gd")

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


func _run() -> void:
	var expected_slots := ["capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira", "botas", "acessorio", "asas", "montaria", "reliquia", "mascote", "cinto", "luvas"]
	var expected_classes := ["warrior", "trojan", "archer", "taoist", "ninja"]
	var slots := Data.slot_ids()
	var classes := Data.class_ids()
	check(slots.size() >= 15, "slots.json define pelo menos 15 slots (%d)" % slots.size())
	for sid in expected_slots:
		check(slots.has(sid), "Slot %s presente em data/slots.json" % sid)
	check(classes.size() == 5, "classes.json tem 5 classes")
	for cid in expected_classes:
		check(classes.has(cid), "Classe %s presente" % cid)

	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	check(save != null, "SaveManager presente")
	check(inv != null, "InventorySys presente")
	if save != null:
		if save.has_method("reset_progress"):
			save.reset_progress()
		save.save_data["tutorial_visto"] = true
		save.save_data["nome"] = "Herói"
		save.save_data["classe"] = "warrior"
		save.save_data["nivel"] = 8
		save.save_data["xp_prog"] = 40
		save.save_data["eq"] = {}
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	var lobby := current_scene
	check(lobby != null and str(lobby.scene_file_path).ends_with("Lobby.tscn"), "Lobby carregou")
	var tabs := lobby.get_node_or_null("LobbyTabs") if lobby != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs == null:
		_finish()
		return

	tabs.call("open_tab", "heroi")
	await _wait(6)
	var panel := tabs.find_child("CharacterEquipment", true, false)
	check(panel != null, "Aba Herói abre o painel CharacterEquipment")
	if panel == null:
		_finish()
		return

	check(panel.find_child("HeroName", true, false) != null, "Nome do personagem visível")
	check(panel.find_child("HeroClass", true, false) != null, "Classe visível")
	check(panel.find_child("HeroLevel", true, false) != null, "Nível/XP visível")
	check(panel.find_child("HeroPower", true, false) != null, "Poder total visível")
	check(panel.find_child("ClassPortrait", true, false) != null, "Retrato/silhueta presente")
	check(panel.find_child("ClassDesc", true, false) != null, "Descrição de classe presente")
	check(panel.find_child("StatsBody", true, false) != null, "Painel de stats presente")
	check(panel.find_child("RarityLegend", true, false) != null, "Legenda de raridades presente")
	check(panel.find_child("SetsBody", true, false) != null, "Bônus de set presente")

	for sid in expected_slots:
		var slot_node := panel.find_child("EquipSlot_" + sid, true, false)
		check(slot_node != null, "Slot visual %s existe" % sid)

	for cid in expected_classes:
		check(panel.find_child("Class_" + cid, true, false) != null, "Seletor da classe %s existe" % cid)

	if panel.has_method("select_slot"):
		panel.call("select_slot", "arma")
		await _wait(3)
	check(panel.has_method("comparison_visible") and bool(panel.call("comparison_visible")), "Clique no slot abre a lista/comparação")
	check(panel.find_child("ItemPicker", true, false) != null and (panel.find_child("ItemPicker", true, false) as CanvasItem).visible, "Picker de itens visível")
	check(panel.find_child("CompareBody", true, false) != null, "Comparação de stats presente")

	if inv != null:
		var compat: Array = Data.compatible_bag_items(panel, "arma")
		check(compat.size() > 0, "Há item compatível de arma na mochila (%d)" % compat.size())
		if compat.size() > 0 and panel.has_method("select_bag_index"):
			panel.call("select_bag_index", int(compat[0].get("inv_index", -1)))
			await _wait(2)
			var cmp := panel.find_child("CompareBody", true, false) as RichTextLabel
			check(cmp != null and str(cmp.text).find("Comparação") >= 0, "Comparação preenchida após escolher item")

	if panel.has_method("expand_stats"):
		panel.call("expand_stats", true)
		await _wait(2)
	var detail := panel.find_child("StatsDetail", true, false)
	check(detail != null and (detail as CanvasItem).visible, "Detalhe de stats expansível abre")
	var detail_body := panel.find_child("StatsDetailBody", true, false) as RichTextLabel
	check(detail_body != null and str(detail_body.text).find("Base") >= 0, "Detalhe lista base/equipamento/gemas/sets")

	var eq_before: Dictionary = {}
	if save != null and save.save_data.get("eq", {}) is Dictionary:
		eq_before = (save.save_data.get("eq", {}) as Dictionary).duplicate(true)
	var inv_before := 0
	if inv != null:
		inv_before = int(inv.item_count())

	if panel.has_method("try_equip_selected"):
		var equipped_ok := bool(panel.call("try_equip_selected"))
		await _wait(3)
		if equipped_ok:
			check(true, "Equipar usou a API ItemEquip")
			var arma := Data.equipped_item(panel, "arma")
			check(not arma.is_empty(), "Slot arma ficou ocupado após equipar (%s)" % str(arma.get("nome", "")))
			if arma.is_empty() and save != null:
				print("DEBUG eq=", save.save_data.get("eq", {}))
				var eqs := root.get_node_or_null("EquipSys")
				if eqs != null:
					print("DEBUG equipped=", eqs.get("equipped"))
			if panel.has_method("try_unequip_selected"):
				var uneq := bool(panel.call("try_unequip_selected"))
				await _wait(3)
				check(uneq, "Desequipar devolveu o item pela API")
		else:
			check(save != null and str(save.save_data.get("eq", eq_before)) == str(eq_before), "Sem API, o save de equipamento permanece intacto")
			check(inv == null or int(inv.item_count()) == inv_before, "Sem API, a mochila permanece intacta")

	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_ESCAPE
	if panel.has_method("_unhandled_input"):
		panel._unhandled_input(ev)
	else:
		tabs._unhandled_input(ev)
	await _wait(4)
	check(tabs.find_child("CharacterEquipment", true, false) == null, "ESC fecha o painel de Personagem")
	var tab_panel := tabs.find_child("TabPanel", true, false)
	check(tab_panel == null or not (tab_panel as CanvasItem).visible, "ESC devolve o lobby sem painel aberto")

	tabs.call("open_tab", "heroi")
	await _wait(4)
	var back := tabs.find_child("BackBtn", true, false) as Button
	check(back != null, "Botão Voltar existe no painel")
	if back != null:
		back.pressed.emit()
		await _wait(4)
	check(tabs.find_child("CharacterEquipment", true, false) == null, "Voltar fecha o painel e retorna ao lobby")

	_finish()


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
