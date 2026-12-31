extends SceneTree
## Valida tema 30%, fontes, hold e painéis principais do Lobby.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const LotteryFactory := preload("res://ui/lottery/lottery_factory.gd")
const SkillsFactory := preload("res://ui/skills/skills_factory.gd")
const MissionsFactory := preload("res://ui/missions/missions_factory.gd")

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
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Tema compartilhado alpha 0.3")
	check(Scale.FONT_MIN >= 16 and Scale.FONT_BODY >= 16 and Scale.FONT_TITLE >= 20, "Fontes mínimas 16/17/20")
	check(ResourceLoader.exists("res://ui/quantity/hold_action.gd"), "Componente HoldAction presente")

	var host := Control.new()
	host.name = "ValidateHost"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(2)

	var lottery := LotteryFactory.open_overlay(host)
	await _wait(4)
	check(lottery != null, "Loteria abre")
	check(lottery != null and lottery.find_child("Box_comum", true, false) != null, "4 caixas: Comum")
	check(lottery != null and lottery.find_child("Box_lendaria", true, false) != null, "4 caixas: Lendária")
	check(lottery != null and lottery.find_child("LotteryBanner", true, false) != null, "Banner de estado da Loteria")
	_check_shell(lottery, "LotteryShell", "Loteria")
	_check_fonts(lottery, "Loteria")
	if lottery != null:
		lottery.queue_free()
	await _wait(2)

	var skills := SkillsFactory.open_overlay(host)
	await _wait(4)
	check(skills != null, "Habilidades abre")
	var upgrade := skills.find_child("UpgradeBtn", true, false) as Button if skills != null else null
	check(upgrade != null and upgrade.get_node_or_null("HoldButton") != null, "Hold no upgrade de Habilidades")
	_check_shell(skills, "Shell", "Habilidades")
	_check_fonts(skills, "Habilidades")
	if skills != null:
		skills.queue_free()
	await _wait(2)

	var missions := MissionsFactory.open_overlay(host)
	await _wait(4)
	check(missions != null, "Missões abre")
	_check_shell(missions, "Shell", "Missões")
	_check_fonts(missions, "Missões")
	if missions != null:
		missions.queue_free()
	await _wait(2)

	change_scene_to_file("res://scenes/ui/Bag.tscn")
	await _wait(10)
	var bag := current_scene
	check(bag != null, "Mochila abre")
	var bag_panel := bag.get_node_or_null("Panel") as Panel if bag != null else null
	_check_panel_alpha(bag_panel, "Mochila")
	var sell := bag.get_node_or_null("ActionBar/SellBtn") as Button if bag != null else null
	check(sell != null, "Botão Vender Item presente")
	await _wait(8)
	check(sell != null and sell.get_node_or_null("HoldButton") != null, "Hold em Vender Item")

	change_scene_to_file("res://scenes/forge/Forge.tscn")
	await _wait(10)
	var forge := current_scene
	check(forge != null, "Forja abre")
	var forge_panel := forge.get_node_or_null("Panel") as Panel if forge != null else null
	_check_panel_alpha(forge_panel, "Forja")
	var fuse := forge.get_node_or_null("Panel/FuseBtn") as Button if forge != null else null
	var forge_btn := forge.get_node_or_null("Panel/ForgeBtn") as Button if forge != null else null
	await _wait(8)
	check(fuse != null and fuse.get_node_or_null("HoldButton") != null, "Hold em Fundir Pedras")
	check(forge_btn != null and forge_btn.get_node_or_null("HoldButton") != null, "Hold em Forjar")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "moedas")
		await _wait(6)
		var body := tabs.find_child("TabBody", true, false) as RichTextLabel
		check(body != null and body.get_theme_font_size("normal_font_size") >= 16, "TabBody fonte >= 16")
		var tab_panel := tabs.find_child("TabPanel", true, false) as PanelContainer
		_check_panel_alpha(tab_panel, "Aba Moedas")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _check_shell(panel: Node, shell_name: String, label: String) -> void:
	if panel == null:
		check(false, "%s shell" % label)
		return
	_check_panel_alpha(panel.get_node_or_null(shell_name) as Control, label)


func _check_panel_alpha(panel: Control, label: String) -> void:
	if panel == null:
		check(false, "%s painel presente" % label)
		return
	var sb := panel.get_theme_stylebox("panel")
	var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
	check(alpha <= 0.35 and alpha >= 0.25, "%s fundo ~30%% (%.2f)" % [label, alpha])


func _check_fonts(panel: Node, label: String) -> void:
	if panel == null:
		check(false, "%s fontes" % label)
		return
	var small := 0
	for node in panel.find_children("*", "Label", true, false):
		var lbl := node as Label
		if lbl != null and lbl.get_theme_font_size("font_size") > 0 and lbl.get_theme_font_size("font_size") < 16:
			small += 1
	check(small == 0, "%s sem fonte abaixo de 16 (%d)" % [label, small])
