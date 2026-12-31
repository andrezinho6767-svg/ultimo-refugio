extends SceneTree
## Valida painéis de Árvore, Trajes e barra de Metamorfose.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const LinhagemFactory := preload("res://ui/linhagem/linhagem_factory.gd")
const TrajesFactory := preload("res://ui/trajes/trajes_factory.gd")
const LinhagemCatalog := preload("res://ui/linhagem/linhagem_catalog.gd")
const TrajesCatalog := preload("res://ui/trajes/trajes_catalog.gd")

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
	check(LinhagemCatalog.NOS.size() == 10, "Árvore tem 10 nós do mapa")
	check(TrajesCatalog.TRAJES.size() == 5, "Há 5 trajes do mapa")
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Tema alpha 0.3")

	var save := root.get_node_or_null("SaveManager")
	if save != null:
		save.save_data["pb"] = 200
		save.save_data["cristais"] = 800
		save.save_data["classe"] = "warrior"
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(2)

	var tree := LinhagemFactory.open_overlay(host)
	await _wait(4)
	check(tree != null, "Painel da Árvore abre")
	check(tree != null and tree.find_child("Node_raiz", true, false) != null, "Nó raiz presente")
	check(tree != null and tree.find_child("Node_mira", true, false) != null, "Nó folha presente")
	check(tree != null and tree.find_child("TreeLinks", true, false) != null, "Conexões da árvore presentes")
	var up := tree.find_child("UpgradeNode", true, false) as Button if tree != null else null
	check(up != null and up.get_node_or_null("HoldButton") != null, "Hold no upgrade da Árvore")
	_check_shell(tree, "LinhagemShell", "Árvore")
	if tree != null and tree.has_method("try_upgrade_selected"):
		var before := LinhagemCatalog.level_of(tree, "raiz")
		tree.call("try_upgrade_selected")
		check(LinhagemCatalog.level_of(tree, "raiz") == before + 1, "Upgrade da raiz sobe 1 nível no preview ou sistema")
	if tree != null:
		tree.queue_free()
	await _wait(2)

	var trajes := TrajesFactory.open_overlay(host)
	await _wait(4)
	check(trajes != null, "Painel de Trajes abre")
	check(trajes != null and trajes.find_child("Traje_dragao", true, false) != null, "Traje do Dragão listado")
	check(trajes != null and trajes.find_child("ComboFeedback", true, false) != null, "Feedback de combo presente")
	var buy := trajes.find_child("BuyTraje", true, false) as Button if trajes != null else null
	check(buy != null and buy.get_node_or_null("HoldButton") != null, "Hold na compra de traje")
	_check_shell(trajes, "TrajesShell", "Trajes")
	if trajes != null and trajes.has_method("buy_selected"):
		trajes.call("buy_selected")
		await _wait(2)
		check(TrajesCatalog.is_owned(trajes, "dragao"), "Compra/preview desbloqueia o traje")
		trajes.call("equip_selected")
		await _wait(2)
		check(TrajesCatalog.equipped(trajes) == "dragao", "Equipar seleciona o traje")
		var combo := trajes.find_child("ComboFeedback", true, false) as Label
		check(combo != null and combo.text.contains("Combo"), "Feedback de combo atualiza")
	if trajes != null:
		trajes.queue_free()
	await _wait(2)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(12)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "set")
		await _wait(6)
		check(tabs.find_child("LinhagemPanel", true, false) != null, "Aba Set abre a Árvore")
		tabs.call("open_tab", "trajes")
		await _wait(6)
		check(tabs.find_child("TrajesPanel", true, false) != null, "Aba Trajes abre o painel novo")

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(16)
	var bar := current_scene.find_child("BarraFuria", true, false) if current_scene != null else null
	check(bar != null, "Barra de fúria entra no combate")
	check(bar != null and bar.find_child("FuriaBar", true, false) != null, "Progresso de fúria presente")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _check_shell(panel: Node, shell_name: String, label: String) -> void:
	if panel == null:
		check(false, "%s shell" % label)
		return
	var shell := panel.get_node_or_null(shell_name) as Control
	if shell == null:
		check(false, "%s %s" % [label, shell_name])
		return
	var sb := shell.get_theme_stylebox("panel")
	var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
	check(alpha <= 0.35 and alpha >= 0.25, "%s fundo ~30%% (%.2f)" % [label, alpha])
