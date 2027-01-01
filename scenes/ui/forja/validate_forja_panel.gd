extends SceneTree
## Valida parse, abas, sinais e API visual do Painel Forja.

const PANEL_SCENE := "res://scenes/ui/forja/ForjaPanel.tscn"
const SLOT_SCENE := "res://scenes/ui/forja/ForjaSlot.tscn"
const THEME_PATH := "res://themes/forja_panel_theme.tres"
const ThemeKit := preload("res://scripts/ui/forja/forja_theme.gd")
const Catalog := preload("res://scripts/ui/forja/forja_catalog.gd")

var passed := 0
var failed := 0
var _last_action: Array = []
var _closed := false
var _section_seen := ""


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
	check(ResourceLoader.exists(PANEL_SCENE), "Cena ForjaPanel existe")
	check(ResourceLoader.exists(SLOT_SCENE), "Cena ForjaSlot existe")
	check(ResourceLoader.exists(THEME_PATH), "Tema próprio da Forja existe")
	check(absf(ThemeKit.PANEL_ALPHA - 0.70) < 0.001, "Alpha do painel 0.70")
	check(Catalog.section_ids().size() == 7, "Sete seções no catálogo")
	check(Catalog.SECOES_ESPIRITUAL.size() == 3, "Roda espiritual tem Compose, Evolução e Refino")

	var packed := load(PANEL_SCENE) as PackedScene
	check(packed != null, "ForjaPanel.tscn carrega")
	if packed == null:
		_finish()
		return

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(1)

	var panel := packed.instantiate() as Control
	check(panel != null, "ForjaPanel instancia")
	if panel == null:
		_finish()
		return
	host.add_child(panel)
	await _wait(3)

	check(panel.has_signal("action_requested"), "Sinal action_requested")
	check(panel.has_signal("section_changed"), "Sinal section_changed")
	check(panel.has_signal("closed"), "Sinal closed")
	check(panel.has_method("set_target_item"), "Método set_target_item")
	check(panel.has_method("set_material_counts"), "Método set_material_counts")
	check(panel.has_method("set_section"), "Método set_section")
	check(panel.has_method("close"), "Método close")

	panel.connect("action_requested", _on_action)
	panel.connect("closed", _on_closed)
	panel.connect("section_changed", _on_section)

	for section_id in Catalog.section_ids():
		var tab := panel.find_child("Tab_%s" % section_id, true, false) as Button
		check(tab != null, "Aba %s existe" % section_id)
		panel.call("set_section", section_id)
		await _wait(1)
		check(str(panel.call("get_section")) == section_id, "Seção ativa %s" % section_id)
		var page := panel.find_child("Page_%s" % section_id, true, false) as CanvasItem
		check(page != null and page.visible, "Página visível %s" % section_id)
		var action_title := panel.find_child("ActionTitle", true, false) as Label
		check(action_title != null and action_title.text == str(Catalog.section_of(section_id).get("label", "")), "Título da ação acompanha %s" % section_id)
		var action_group := panel.find_child("Actions_%s" % section_id, true, false) as CanvasItem
		check(action_group != null and action_group.visible, "Ações visíveis em %s" % section_id)
		for other in Catalog.section_ids():
			if other == section_id:
				continue
			var hidden := panel.find_child("Page_%s" % other, true, false) as CanvasItem
			check(hidden != null and not hidden.visible, "Página oculta %s enquanto %s" % [other, section_id])

	check(panel.find_child("TargetSlot", true, false) != null, "Slot de item alvo")
	check(panel.find_child("CloseBtn", true, false) != null, "Botão Fechar")
	check(panel.find_child("MaterialBar", true, false) != null, "Barra de materiais")
	check(panel.find_child("aprimorar_pedra", true, false) != null, "Slot de pedra")
	check(panel.find_child("gemas_soquete_1", true, false) != null, "Soquete 1")
	check(panel.find_child("gemas_gema", true, false) != null, "Slot de gema")
	check(panel.find_child("bencao_selo", true, false) != null, "Slot de selo")
	check(panel.find_child("qualidade_jade", true, false) != null, "Slot de jade")
	check(panel.find_child("refino_frag", true, false) != null, "Slot de fragmento no refino")
	check(panel.find_child("Action_aprimorar_aprimorar", true, false) != null, "Botão Aprimorar")
	check(panel.find_child("Action_gemas_encaixar_gema", true, false) != null, "Botão Encaixar gema")
	check(panel.find_child("Action_bencao_abencoar", true, false) != null, "Botão Abençoar")
	check(panel.find_child("Action_qualidade_polir", true, false) != null, "Botão Polir")
	check(panel.find_child("Action_refino_refinar", true, false) != null, "Botão Refinar")
	check(panel.find_child("Tab_compose", true, false) != null, "Aba Compose")
	check(panel.find_child("Tab_evolucao", true, false) != null, "Aba Evolução")
	check(panel.find_child("Action_compose_compose", true, false) != null, "Botão Compose")
	check(panel.find_child("Action_evolucao_evoluir_raridade", true, false) != null, "Botão Evoluir raridade")
	var estrela := panel.find_child("Action_evolucao_evoluir_estrela", true, false) as Button
	check(estrela != null and estrela.disabled, "Evoluir estrela fica desabilitado sem sistema")

	panel.call("set_section", "aprimorar")
	panel.call("set_target_item", {
		"nome": "Espada de Teste",
		"forge": 3,
		"qualidade": 2,
		"bencao": 2,
		"raridade": "Raro",
		"sockets": 2,
		"gems": ["fenix"],
		"espiritual": {"atk": 5, "def": 1, "vida": 0, "vel": 2},
	})
	panel.call("set_material_counts", {"ouro": 999, "jade": 7, "frag": 11, "selo": 4, "pedra_4": 6})
	await _wait(1)
	var item_name := panel.find_child("ItemName", true, false) as Label
	check(item_name != null and item_name.text.contains("Espada de Teste"), "set_target_item atualiza o nome")
	var stone_slot := panel.find_child("aprimorar_pedra", true, false)
	check(stone_slot != null and str(stone_slot.get("payload").get("nome", "")).contains("+4"), "Slot de pedra acompanha o + do item")
	panel.call("set_target_item", {"nome": "Item Zero", "forge": 0, "qualidade": 0, "bencao": 0})
	await _wait(1)
	var extra_slot := panel.find_child("aprimorar_pedra_extra", true, false)
	check(extra_slot != null and extra_slot.has_method("is_filled") and bool(extra_slot.call("is_filled")), "Pedra extra aparece no +0")
	panel.call("set_target_item", {
		"nome": "Espada de Teste",
		"forge": 3,
		"qualidade": 2,
		"bencao": 2,
		"raridade": "Raro",
		"sockets": 2,
		"gems": ["fenix"],
	})
	await _wait(1)
	var ouro := panel.find_child("Count_ouro", true, false)
	var ouro_value := ouro.find_child("Value", true, false) as Label if ouro != null else null
	check(ouro_value != null and ouro_value.text.contains("999"), "set_material_counts atualiza ouro")

	var action_btn := panel.find_child("Action_aprimorar_aprimorar", true, false) as Button
	check(action_btn != null, "Ação Aprimorar encontrada para clique")
	if action_btn != null:
		action_btn.pressed.emit()
		await _wait(1)
	check(_last_action == ["aprimorar", "aprimorar"], "action_requested(aprimorar, aprimorar)")

	panel.call("set_section", "gemas")
	var gem_btn := panel.find_child("Action_gemas_encaixar_gema", true, false) as Button
	if gem_btn != null:
		gem_btn.pressed.emit()
		await _wait(1)
	check(_last_action == ["gemas", "encaixar_gema"], "action_requested(gemas, encaixar_gema)")

	panel.call("set_action_enabled", "gemas", "encaixar_gema", false)
	await _wait(1)
	check(gem_btn != null and gem_btn.disabled, "set_action_enabled desliga o botão")

	var close_btn := panel.find_child("CloseBtn", true, false) as Button
	if close_btn != null:
		close_btn.pressed.emit()
		await _wait(1)
	check(_closed, "Fechar emite closed")
	check(panel.visible == false, "Painel fica oculto ao fechar")

	panel.call("open", "refino")
	await _wait(1)
	check(panel.visible, "open reabre o painel")
	check(str(panel.call("get_section")) == "refino", "open aceita seção")
	check(_section_seen == "refino", "section_changed acompanha a troca")

	var shell := panel.find_child("ForjaShell", true, false) as PanelContainer
	check(shell != null, "Casco do painel")
	if shell != null:
		var box := shell.get_theme_stylebox("panel") as StyleBoxFlat
		check(box != null and absf(box.bg_color.a - 0.70) < 0.02, "Fundo do casco com alpha ~0.70")

	_finish()


func _on_action(section: String, action: String) -> void:
	_last_action = [section, action]


func _on_closed() -> void:
	_closed = true


func _on_section(section: String) -> void:
	_section_seen = section


func _finish() -> void:
	print("FORJA_PANEL passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
