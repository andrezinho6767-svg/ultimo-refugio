extends SceneTree
## Valida parse e estrutura base do painel de Habilidades.

const PANEL_SCENE := "res://scenes/ui/habilidades/HabilidadesPanel.tscn"
const SLOT_SCENE := "res://scenes/ui/habilidades/HabilidadesSkillSlot.tscn"
const SELECTOR_SCENE := "res://scenes/ui/habilidades/HabilidadesClassSelector.tscn"
const PREVIEW_SCENE := "res://scenes/ui/habilidades/HabilidadesPreview.tscn"
const THEME_PATH := "res://themes/habilidades_panel.tres"
const Mock := preload("res://scripts/ui/habilidades/habilidades_mock.gd")
const ThemeKit := preload("res://scripts/ui/habilidades/habilidades_theme.gd")

var passed := 0
var failed := 0
var _upgrade_class := ""
var _upgrade_skill := ""
var _selected_class := ""
var _closed := false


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
	check(ResourceLoader.exists(PANEL_SCENE), "Cena do painel existe")
	check(ResourceLoader.exists(SLOT_SCENE), "Cena do slot existe")
	check(ResourceLoader.exists(SELECTOR_SCENE), "Cena do seletor existe")
	check(ResourceLoader.exists(PREVIEW_SCENE), "Cena de preview existe")
	check(ResourceLoader.exists("res://scripts/ui/habilidades/habilidades_factory.gd"), "Factory existe")
	check(ResourceLoader.exists(THEME_PATH), "Tema próprio existe")
	check(absf(ThemeKit.PANEL_ALPHA - 0.70) < 0.001, "Alpha do painel é 0.70")
	check(Mock.class_ids().size() == 6, "Seis classes no mock")
	check(Mock.skills_for("warrior").size() == 5, "Warrior tem 4 ativas + 1 passiva")

	var packed := load(PANEL_SCENE) as PackedScene
	check(packed != null, "Painel carrega")
	var panel := packed.instantiate() as Control
	check(panel != null, "Painel instancia")
	root.add_child(panel)
	await _wait(4)

	check(panel.find_child("Title", true, false) != null, "Título presente")
	var title := panel.find_child("Title", true, false) as Label
	check(title != null and title.text == "Habilidades", "Título Habilidades")
	check(panel.find_child("CloseBtn", true, false) != null, "Botão Fechar presente")
	check(panel.find_child("Class_warrior", true, false) != null, "Seletor Guerreiro")
	check(panel.find_child("Class_monk", true, false) != null, "Seletor Monge")
	check(int(panel.call("active_slot_count")) == 4, "4 slots ativos")
	check(bool(panel.call("has_passive_slot")), "Slot de passiva presente")
	check(str(panel.call("current_class_id")) == "warrior", "Classe inicial warrior")

	var passive := panel.find_child("PassiveSlot", true, false)
	check(passive != null, "Nó PassiveSlot")
	check(passive != null and bool(passive.call("is_passive")), "Passiva marcada como distinta")

	var max_slot := _find_slot_with_level(panel, 3)
	check(max_slot != null, "Há slot no nível 3 no mock inicial")
	check(max_slot != null and bool(max_slot.call("upgrade_disabled")), "Upar desabilitado no nível 3")

	var low_slot := _find_slot_with_level(panel, 0)
	check(low_slot != null, "Há slot no nível 0 no mock inicial")
	check(low_slot != null and not bool(low_slot.call("upgrade_disabled")), "Upar habilitado abaixo do nível 3")

	panel.skill_upgrade_requested.connect(_on_upgrade)
	panel.class_selected.connect(_on_class)
	panel.close_requested.connect(_on_close)

	if low_slot != null:
		low_slot.upgrade_requested.emit(str(low_slot.get("skill_id")))
		await _wait(1)
		check(_upgrade_class == "warrior", "Sinal de upgrade traz a classe")
		check(_upgrade_skill != "", "Sinal de upgrade traz o skill_id")
		check(int(low_slot.call("current_level")) == 0, "Placeholder não altera o nível sozinho")

	var ninja_btn := panel.find_child("Class_ninja", true, false) as Button
	check(ninja_btn != null, "Botão Ninja")
	if ninja_btn != null:
		ninja_btn.pressed.emit()
		await _wait(2)
	check(str(panel.call("current_class_id")) == "ninja", "Trocar classe atualiza o painel")
	check(_selected_class == "ninja", "Sinal class_selected emitido")
	var ninja_skill := panel.find_child("SkillSlot_leque_de_sombras", true, false)
	check(ninja_skill != null, "Slots do Ninja aparecem após a troca")

	var custom: Array = [
		{"id": "custom_a", "nome": "Custom A", "slot": "ofensiva", "tipo": "ativa", "nivel": 1, "descricao": "A"},
		{"id": "custom_b", "nome": "Custom B", "slot": "defensiva", "tipo": "ativa", "nivel": 1, "descricao": "B"},
		{"id": "custom_c", "nome": "Custom C", "slot": "mobilidade", "tipo": "ativa", "nivel": 1, "descricao": "C"},
		{"id": "custom_d", "nome": "Custom D", "slot": "especial", "tipo": "ativa", "nivel": 1, "descricao": "D"},
		{"id": "custom_p", "nome": "Custom P", "slot": "passiva", "tipo": "passiva", "nivel": 2, "descricao": "P"},
	]
	panel.call("set_class_skills", "ninja", custom)
	await _wait(2)
	check(panel.find_child("SkillSlot_custom_a", true, false) != null, "set_class_skills troca os slots")
	panel.call("set_skill_level", "ninja", "custom_a", 3)
	await _wait(2)
	var custom_a := panel.find_child("SkillSlot_custom_a", true, false)
	check(custom_a != null and int(custom_a.call("current_level")) == 3, "set_skill_level atualiza o indicador")
	check(custom_a != null and bool(custom_a.call("upgrade_disabled")), "Upar trava depois de set_skill_level 3")

	var detail_name := panel.find_child("DetailName", true, false) as Label
	check(detail_name != null and detail_name.text != "", "Área de detalhe preenchida")
	var passive_custom := panel.find_child("PassiveSlot", true, false)
	if passive_custom != null:
		passive_custom.slot_selected.emit(str(passive_custom.get("skill_id")))
		await _wait(1)
		check(str(panel.call("selected_skill_id")) == "custom_p", "Selecionar a passiva atualiza o detalhe")
		check(bool(passive_custom.get("_selected")), "Passiva fica marcada como selecionada")
		check(detail_name != null and detail_name.text == "Custom P", "Detalhe mostra a passiva")

	panel.call("close_panel")
	await _wait(2)
	check(_closed, "close_panel emite close_requested")

	print("RESULT passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _find_slot_with_level(panel: Node, level: int) -> Node:
	var nodes: Array[Node] = []
	_collect_slots(panel, nodes)
	for node in nodes:
		if node.has_method("current_level") and int(node.call("current_level")) == level:
			return node
	return null


func _collect_slots(node: Node, out: Array[Node]) -> void:
	if node.has_method("current_level") and node.has_method("upgrade_disabled"):
		out.append(node)
	for child in node.get_children():
		_collect_slots(child, out)


func _on_upgrade(class_id: String, skill_id: String) -> void:
	_upgrade_class = class_id
	_upgrade_skill = skill_id


func _on_class(class_id: String) -> void:
	_selected_class = class_id


func _on_close() -> void:
	_closed = true
