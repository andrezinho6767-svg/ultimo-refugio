extends SceneTree
## Abre os 7 painéis avançados e confere preview, seleção e ausência de mutação indevida.

const ServiceScript := preload("res://ui/advanced/advanced_item_service.gd")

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
	var save := root.get_node_or_null("SaveManager")
	var inv := root.get_node_or_null("InventorySys")
	var forge := root.get_node_or_null("ForgeSys")
	check(save != null, "SaveManager presente")
	check(inv != null, "InventorySys presente")
	check(forge != null, "ForgeSys presente")
	if save == null or inv == null or forge == null:
		_finish()
		return

	save.reset_progress()
	inv.ensure_ready()
	_seed(save)
	inv.ensure_ready()

	var service = ServiceScript.new()
	var bless: Dictionary = service.blessing_table()
	check(not bless.is_empty(), "data/blessing.json carregado")
	check(int(bless.get("max_nivel", 0)) >= 4, "Bênção tem nível máximo em blessing.json")
	check(is_equal_approx(float(bless.get("reducao_por_nivel", 0.0)), 0.02), "Bênção usa 2% por nível")
	var mats: Dictionary = service.materials_table()
	check(str(mats.get("outros", {}).get("perola", {}).get("uso", "")).find("+13") >= 0, "Pérola marcada para +13+")
	check(str(mats.get("outros", {}).get("selo", {}).get("uso", "")).find("Bênção") >= 0 or str(mats.get("outros", {}).get("selo", {}).get("uso", "")).find("Bencao") >= 0, "Selo marcado para Bênção")

	var gear := _first_gear(save)
	check(gear >= 0, "Há equipamento para os painéis")
	var item: Dictionary = save.save_data.inv[gear]
	var polish: Dictionary = service.preview_polish(item)
	check(int(polish.get("custos", [{}])[0].get("precisa", 0)) >= 2, "Polimento mostra custo real de fragmentos")
	var spirit: Dictionary = service.preview_spirit(item, "atk")
	check(int(spirit.get("custos", [{}, {}])[1].get("precisa", 0)) == 50, "Refino espiritual ATK 0 custa 50 de ouro")
	var bless_prev: Dictionary = service.preview_bless(item)
	check((bless_prev.get("custos", []) as Array).size() >= 2, "Bênção lista selo e ouro")
	var evo: Dictionary = service.preview_evolve(item)
	check(str(evo.get("fonte", "")).find("EvolutionSystem") >= 0, "Evolução lê EvolutionSystem")
	var compose: Dictionary = service.preview_compose(item)
	check(str(compose.get("todo", "")).find("TODO") >= 0 or bool(compose.get("executa", false)), "Compose declara TODO ou API")

	var frag_before := int(save.save_data.mat.get("frag", 0))
	var qual_before := int(service.quality_level(item))
	if forge.has_method("upgrade_quality") or forge.has_method("polish_item"):
		var pol_act: Dictionary = service.act_polish(gear)
		check(bool(pol_act.get("success", false)), "Polimento executa pela API existente: " + str(pol_act.get("msg", "")))
		check(int(service.quality_level(save.save_data.inv[gear])) == qual_before + 1, "Qualidade subiu 1 nível")
		check(int(save.save_data.mat.get("frag", 0)) < frag_before, "Polimento consumiu fragmentos")
	var ess_before := int(save.save_data.mat.get("essencia", 0))
	if forge.has_method("forge_spiritual") and ess_before >= 1:
		var sp_act: Dictionary = service.act_spirit(gear, "atk")
		check(bool(sp_act.get("success", false)), "Refino espiritual executa pela API existente: " + str(sp_act.get("msg", "")))
		check(int(service.spirit_level(save.save_data.inv[gear], "atk")) >= 1, "ATK espiritual subiu")

	var pd_before := int(item.get("pd", 0))
	var gold_before := int(save.save_data.get("ouro", 0))
	var pd_act: Dictionary = service.act_pd(gear)
	if not forge.has_method("upgrade_pd"):
		check(not bool(pd_act.get("success", true)), "Pedra Encaixada sem API não altera o save")
		check(int(save.save_data.inv[gear].get("pd", 0)) == pd_before, "pd permanece igual sem API")
		check(int(save.save_data.get("ouro", 0)) == gold_before, "Ouro permanece igual no preview de pd")
	else:
		check(pd_act.has("msg"), "upgrade_pd respondeu")

	var flow := root.get_node_or_null("GameFlow")
	if flow != null and flow.has_method("open_daily_from"):
		flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	change_scene_to_file("res://scenes/ui/AdvancedItems.tscn")
	await _wait(8)
	var hub := current_scene
	check(hub != null and str(hub.scene_file_path).ends_with("AdvancedItems.tscn"), "Cena dos painéis avançados abriu")
	if hub == null:
		_finish()
		return
	check(hub.has_method("open_panel"), "Hub expõe open_panel")
	var ids: Array = hub.panel_ids()
	check(ids.size() == 7, "Hub lista 7 painéis")
	for id in ids:
		hub.call("open_panel", str(id))
		await _wait(2)
		check(str(hub.get("panel_id")) == str(id), "Painel %s abre" % id)
		var title := hub.find_child("Title", true, false) as Label
		check(title != null and title.text != "", "Painel %s tem título" % id)
		var action := hub.find_child("ActionBtn", true, false)
		check(action != null, "Painel %s tem botão de ação" % id)
		var grid := hub.find_child("ItemGrid", true, false)
		check(grid != null, "Painel %s tem seleção de item" % id)

	var back := InputEventKey.new()
	back.pressed = true
	back.keycode = KEY_ESCAPE
	back.physical_keycode = KEY_ESCAPE
	hub._unhandled_input(back)
	await _wait(8)
	check(current_scene != null and str(current_scene.scene_file_path).ends_with("Lobby.tscn"), "ESC retorna ao lobby")

	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs continua presente")
	if tabs != null:
		tabs.call("open_tab", "forja_espiritual")
		await _wait(3)
		var adv := tabs.find_child("AdvancedItemsBtn", true, false)
		if adv == null:
			# O botão é criado como ação dinâmica; procura pelo texto.
			adv = _find_button_with_text(tabs, "Sistemas Avançados")
		check(adv != null, "Aba Forja Espiritual oferece os sistemas avançados")

	_finish()


func _seed(save: Node) -> void:
	save.save_data["ouro"] = 5000
	save.save_data["jade"] = 80
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	save.save_data.mat["frag"] = 20
	save.save_data.mat["selo"] = 6
	save.save_data.mat["essencia"] = 4
	save.save_data.mat["perola"] = 3
	save.save_data.mat["pedra_encaixada"] = 8
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	save.save_data.gem["dragao"] = 6
	save.save_data.gem["fenix"] = 3
	var inv: Array = save.save_data.get("inv", [])
	var has_gear := false
	for it in inv:
		if it is Dictionary and str(it.get("slot", "")) != "":
			has_gear = true
			break
	if not has_gear:
		inv.append({"nome": "Lâmina de Teste", "slot": "arma", "stats": {"atk": 12, "def": 2}, "forge": 3, "raridade": "raro", "sockets": 1, "gems": []})
		save.save_data["inv"] = inv
	save.store()


func _first_gear(save: Node) -> int:
	var inv: Array = save.save_data.get("inv", [])
	for i in inv.size():
		if inv[i] is Dictionary and str(inv[i].get("slot", "")) != "":
			return i
	return -1


func _find_button_with_text(root_node: Node, text: String) -> Button:
	for n in root_node.find_children("*", "Button", true, false):
		if n is Button and text in (n as Button).text:
			return n
	return null


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
