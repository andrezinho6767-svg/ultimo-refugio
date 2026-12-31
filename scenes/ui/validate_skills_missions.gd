extends SceneTree
## Abre Habilidades, Missões (3 abas) e confere slots, fontes, botões e tema.

const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const SkillsFactory := preload("res://ui/skills/skills_factory.gd")
const MissionsFactory := preload("res://ui/missions/missions_factory.gd")
const SkillsCatalog := preload("res://ui/skills/skills_catalog.gd")
const V99Skills := preload("res://ui/skills/skills_v99.gd")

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
	SkillsCatalog.reset_preview()
	var save := root.get_node_or_null("SaveManager")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
		save.save_data["classe"] = "warrior"
		save.save_data["nivel"] = 1

	check(ResourceLoader.exists("res://scenes/ui/Skills.tscn"), "Cena Skills.tscn existe")
	check(ResourceLoader.exists("res://scenes/ui/Missions.tscn"), "Cena Missions.tscn existe")
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Tema compartilhado alpha 0.3")

	var skills := SkillsFactory.instantiate_panel()
	check(skills != null, "Painel de Habilidades instancia")
	root.add_child(skills)
	await _wait(6)
	ThemeBoot.ensure(self)
	await _wait(3)

	check(skills.find_child("Title", true, false) != null, "Título Habilidades presente")
	var title := skills.find_child("Title", true, false) as Label
	check(title != null and title.text == "Habilidades", "Título Habilidades")
	check(title != null and title.get_theme_font_size("font_size") >= 20, "Título Habilidades ≥ 20")
	check(int(skills.call("slot_count")) == 4, "4 slots de habilidade")
	check(skills.find_child("SkillSlot_0", true, false) != null, "Slot 0 presente")
	check(skills.find_child("SkillSlot_3", true, false) != null, "Slot 3 presente")
	check(skills.find_child("SkillClass_warrior", true, false) != null, "Seletor Guerreiro")
	check(skills.find_child("SkillClass_monk", true, false) != null, "Seletor Monge do mapa v99")
	var class_btn := skills.find_child("SkillClass_warrior", true, false) as Button
	check(class_btn != null and class_btn.text.contains("Guerreiro"), "Seletor mostra o nome da classe")
	var points := skills.find_child("SkillPoints", true, false) as Label
	check(points != null and points.text.contains("Pontos de habilidade"), "Skill points visíveis")
	check(int(skills.call("skill_points_value")) == 3, "Pontos = nível 1 + 2 − 0 = 3")
	var slot0 := skills.find_child("SkillSlot_0", true, false) as Button
	check(slot0 != null and slot0.tooltip_text.contains("Efeito atual"), "Tooltip com efeito atual")
	check(slot0 != null and slot0.tooltip_text.contains("Efeito no próximo nível"), "Tooltip com próximo nível")
	check(slot0 != null and slot0.tooltip_text.contains("Golpe do Dragão"), "Nome v99 do slot 0 warrior")
	var icon := slot0.find_child("Icon", true, false) as TextureRect if slot0 != null else null
	check(icon != null and icon.custom_minimum_size.x >= 48.0, "Ícone do slot ≥ 48")
	var detail_icon := skills.find_child("DetailIcon", true, false) as TextureRect
	check(detail_icon != null and detail_icon.custom_minimum_size.x >= 64.0, "Ícone de detalhe ≥ 64")
	var upgrade := skills.find_child("UpgradeBtn", true, false) as Button
	check(upgrade != null and upgrade.text == "Melhorar Nível 0 → 1", "Botão Melhorar Nível 0 → 1")
	check(upgrade != null and not upgrade.disabled, "Upgrade habilitado com pontos")
	var before_save := str(save.save_data) if save != null else ""
	skills.call("try_upgrade_selected")
	await _wait(2)
	check(int(skills.call("selected_level")) == 1, "Preview sobe nível 0 → 1")
	check(save == null or str(save.save_data) == before_save, "Preview de upgrade não grava save")
	upgrade = skills.find_child("UpgradeBtn", true, false) as Button
	check(upgrade != null and upgrade.text == "Melhorar Nível 1 → 2", "Botão Melhorar Nível 1 → 2")
	skills.call("select_class", "ninja")
	await _wait(2)
	check(str(skills.call("current_class_id")) == "ninja", "Seletor troca para Ninja")
	var ninja0 := skills.find_child("SkillSlot_0", true, false) as Button
	check(ninja0 != null and ninja0.tooltip_text.contains("Leque de Sombras"), "Ninja slot 0 do mapa v99")
	_check_fonts(skills, "Habilidades")
	_check_shell_alpha(skills, "Habilidades")
	var back := skills.find_child("BackBtn", true, false) as Button
	check(back != null and back.text == "Voltar", "Habilidades: Voltar")
	skills.queue_free()
	await _wait(2)

	var missions := MissionsFactory.instantiate_panel()
	check(missions != null, "Painel de Missões instancia")
	root.add_child(missions)
	await _wait(6)
	ThemeBoot.ensure(self)
	await _wait(3)
	check(missions.find_child("TabDiarias", true, false) != null, "Aba Diárias")
	check(missions.find_child("TabHistoria", true, false) != null, "Aba História")
	check(missions.find_child("TabSemanais", true, false) != null, "Aba Semanais")
	check(str(missions.call("current_mode")) == "diarias", "Missões abre em Diárias")
	check(int(missions.call("card_count")) > 0, "Aba Diárias tem cards")
	check(_has_progress(missions), "Aba Diárias tem ProgressBar")
	check(_has_reward_icon(missions), "Aba Diárias tem ícone de recompensa")
	var claim_all := missions.find_child("ClaimAllBtn", true, false) as Button
	check(claim_all != null and claim_all.text == "Resgatar Todas", "Botão Resgatar Todas")
	check(claim_all != null and claim_all.get_node_or_null("HoldButton") != null, "Resgatar Todas tem modo segurar")
	check(_has_button_text(missions, "Resgatar") or _has_button_text(missions, "Em progresso") or _has_button_text(missions, "Coletada"), "Cards diários têm botão de resgate")

	missions.call("set_mode", "historia")
	await _wait(3)
	check(str(missions.call("current_mode")) == "historia", "Troca para História")
	check(int(missions.call("card_count")) > 0, "Aba História tem cards")
	check(_has_label(missions, "O Chamado das Cidades Gêmeas"), "Crônica 1 do mapa v99")
	check(_has_progress(missions), "Aba História tem ProgressBar")
	check(int(missions.call("claimable_on_tab")) == 0, "História sem resgate real")

	missions.call("set_mode", "semanais")
	await _wait(3)
	check(str(missions.call("current_mode")) == "semanais", "Troca para Semanais")
	check(int(missions.call("card_count")) > 0, "Aba Semanais tem cards")
	check(_has_progress(missions), "Aba Semanais tem ProgressBar")
	check(missions.find_child("WeeklyClaim_0", true, false) != null, "Card semanal 0 presente")
	_check_fonts(missions, "Missões")
	_check_shell_alpha(missions, "Missões")
	var mtitle := missions.find_child("Title", true, false) as Label
	check(mtitle != null and mtitle.get_theme_font_size("font_size") >= 20, "Título Missões ≥ 20")
	missions.queue_free()
	await _wait(2)

	var host := Control.new()
	host.name = "OverlayHost"
	root.add_child(host)
	var ov_s := SkillsFactory.open_overlay(host)
	var ov_m := MissionsFactory.open_overlay(host)
	await _wait(3)
	check(ov_s != null and host.find_child("SkillsPanel", true, false) != null, "Factory Habilidades abre overlay")
	check(ov_m != null and host.find_child("MissionsPanel", true, false) != null, "Factory Missões abre overlay")
	SkillsFactory.close_overlay(host)
	MissionsFactory.close_overlay(host)
	host.queue_free()

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _check_fonts(panel: Node, label: String) -> void:
	var small := false
	for node in panel.find_children("*", "Label", true, false):
		var lbl := node as Label
		if lbl != null and lbl.get_theme_font_size("font_size") < Scale.FONT_MIN:
			small = true
			print("FONT_LT_16: %s %s" % [lbl.name, lbl.text])
	check(not small, "%s: Labels ≥ 16" % label)


func _check_shell_alpha(panel: Node, label: String) -> void:
	var shell := panel.get_node_or_null("Shell") as PanelContainer
	if shell == null:
		check(false, "%s: Shell presente" % label)
		return
	var sb := shell.get_theme_stylebox("panel")
	var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
	check(alpha <= 0.35 and alpha >= 0.25, "%s: fundo ~30%% (%.2f)" % [label, alpha])


func _has_progress(panel: Node) -> bool:
	return panel.find_child("MissionProgress", true, false) != null


func _has_reward_icon(panel: Node) -> bool:
	for node in panel.find_children("*", "TextureRect", true, false):
		var tex := node as TextureRect
		if tex != null and tex.texture != null and tex.custom_minimum_size.x >= 48.0:
			return true
	return false


func _has_button_text(panel: Node, text: String) -> bool:
	for node in panel.find_children("*", "Button", true, false):
		if node is Button and (node as Button).text == text:
			return true
	return false


func _has_label(panel: Node, text: String) -> bool:
	for node in panel.find_children("*", "Label", true, false):
		if node is Label and (node as Label).text.contains(text):
			return true
	return false
