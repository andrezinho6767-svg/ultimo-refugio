extends SceneTree
## Valida o painel Herói: parse, nós, navegação e placeholders. Sem systems.

const PANEL_SCENE := preload("res://scenes/ui/HeroPanel.tscn")
const Factory := preload("res://scripts/ui/HeroPanelFactory.gd")
const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")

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


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	check(ResourceLoader.exists("res://scenes/ui/HeroPanel.tscn"), "Cena HeroPanel existe")
	check(ResourceLoader.exists("res://scenes/ui/hero/HeroCombatSheet.tscn"), "Subcena da ficha existe")
	check(ResourceLoader.exists("res://scenes/ui/hero/HeroClassSelect.tscn"), "Subcena de classes existe")
	check(ResourceLoader.exists("res://scenes/ui/hero/HeroEquipBoard.tscn"), "Subcena de slots existe")
	check(Catalog.class_ids().size() == 6, "Seis classes no catálogo visual")
	check(Catalog.slot_ids().size() == 15, "Quinze slots no catálogo visual")

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(2)

	var panel := Factory.open_overlay(host)
	await _wait(4)
	check(panel != null, "Factory abre o painel Herói")
	check(panel != null and panel.find_child("HeroShell", true, false) != null, "Shell do painel")
	check(panel != null and panel.find_child("HeroClose", true, false) != null, "Botão Fechar")
	check(panel != null and panel.find_child("HeroCombatSheet", true, false) != null, "Ficha de combate")
	check(panel != null and panel.find_child("PowerValue", true, false) != null, "Poder de Batalha placeholder")
	check(panel != null and panel.find_child("StatValue_hp_max", true, false) != null, "HP máximo na ficha")
	check(panel != null and panel.find_child("StatValue_dps", true, false) != null, "DPS na ficha")
	check(panel != null and panel.find_child("ClassCard_warrior", true, false) != null, "Cartão Guerreiro")
	check(panel != null and panel.find_child("ClassCard_monk", true, false) != null, "Cartão Monge")
	check(panel != null and panel.find_child("EquipSlot_capacete", true, false) != null, "Slot capacete")
	check(panel != null and panel.find_child("EquipSlot_arma", true, false) != null, "Slot arma")
	check(panel != null and panel.find_child("EquipSlot_asas", true, false) != null, "Slot asas")
	check(panel != null and panel.find_child("EquipBest", true, false) != null, "Ação Equipar melhores")
	check(panel != null and panel.find_child("UnequipAll", true, false) != null, "Ação Desequipar tudo")
	check(panel != null and panel.find_child("EvolutionTree", true, false) != null, "Ação Árvore de evolução")
	check(panel != null and panel.has_signal("closed"), "Sinal closed")
	check(panel != null and panel.has_signal("class_previewed"), "Sinal class_previewed")
	check(panel != null and panel.has_signal("class_confirm_requested"), "Sinal class_confirm_requested")
	check(panel != null and panel.has_signal("slot_selected"), "Sinal slot_selected")
	check(panel != null and panel.has_signal("equip_best_requested"), "Sinal equip_best_requested")
	check(panel != null and panel.has_method("apply_combat_sheet"), "Método apply_combat_sheet")
	check(panel != null and panel.has_method("apply_equipment"), "Método apply_equipment")
	check(panel != null and panel.has_method("apply_class_state"), "Método apply_class_state")

	if panel != null and panel.has_method("panel_alpha"):
		check(absf(float(panel.call("panel_alpha")) - 0.70) < 0.02, "Fundo do painel com cerca de 30% de transparência")

	if panel != null and panel.has_method("preview_class"):
		panel.call("preview_class", "archer")
		await _wait(2)
		check(str(panel.call("current_class")) == "archer", "Prévia visual do Arqueiro")
		var card := panel.find_child("ClassCard_archer", true, false)
		check(card != null and card.has_method("is_selected") and bool(card.call("is_selected")), "Cartão Arqueiro selecionado")

	if panel != null and panel.has_method("select_slot"):
		panel.call("select_slot", "arma")
		await _wait(1)
		check(str(panel.call("selected_slot")) == "arma", "Slot arma selecionado")

	if panel != null and panel.has_method("select_section"):
		panel.call("select_section", "habilidades")
		await _wait(1)
		check(str(panel.call("current_section")) == "habilidades", "Navega para Habilidades")
		var hab := panel.find_child("HabilidadesSection", true, false) as CanvasItem
		check(hab != null and hab.visible, "Seção Habilidades visível")
		panel.call("select_section", "trajes")
		await _wait(1)
		var trajes := panel.find_child("TrajesSection", true, false) as CanvasItem
		check(trajes != null and trajes.visible, "Seção Trajes visível")
		panel.call("select_section", "personagem")
		await _wait(1)
		var pers := panel.find_child("PersonagemSection", true, false) as CanvasItem
		check(pers != null and pers.visible, "Volta para Personagem")

	if panel != null and panel.has_method("apply_combat_sheet"):
		panel.call("apply_combat_sheet", {"poder": "1.234", "poder_dica": "Teste", "stats": {"hp_max": "999"}})
		await _wait(1)
		var hp := panel.find_child("StatValue_hp_max", true, false) as Label
		check(hp != null and hp.text == "999", "apply_combat_sheet atualiza placeholder")

	var close_btn := panel.find_child("HeroClose", true, false) as Button if panel != null else null
	if close_btn != null:
		close_btn.pressed.emit()
		await _wait(2)
		check(panel != null and not panel.visible, "Fechar oculta o painel")

	print("RESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
