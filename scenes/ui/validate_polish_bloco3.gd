extends SceneTree
## Valida gemas por grau, transmog salvo, persistência visual, combate e layout.

const Catalog := preload("res://ui/forja/altar_catalog.gd")
const Palette := preload("res://ui/theme/class_palette.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const TabCatalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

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
	var forge := root.get_node_or_null("ForgeSys")
	check(forge != null and forge.has_method("get_gemas_por_grau"), "ForgeSys expõe gemas por grau")
	var rows := Catalog.gem_grade_rows(root)
	check(rows.size() == 12, "Catálogo lista 4 gemas x 3 graus (%d)" % rows.size())
	check(Catalog.icon_for("gema-dragao-2") != null, "Ícone da gema do Dragão grau III")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(16)
	ThemeBoot.ensure(self)
	await _wait(4)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(12)
		var altar := current_scene.find_child("ForgeAltarPanel", true, false)
		check(altar != null and altar.find_child("Mat_dragao_g0", true, false) != null, "Forja mostra Dragão grau I")
		check(altar != null and altar.find_child("Mat_furia_g2", true, false) != null, "Forja mostra Fúria grau III")
		tabs.call("close_tab")
		await _wait(2)
		tabs.call("open_tab", "mochila")
		await _wait(14)
		var bag := current_scene.find_child("BagOverlay", true, false)
		check(bag != null and bag.find_child("GemGradeStrip", true, false) != null, "Mochila mostra faixa de gemas por grau")
		tabs.call("close_tab")
		await _wait(2)
		tabs.call("open_tab", "contas")
		await _wait(8)
		var save_btn := _find_button(tabs, "Salvar agora")
		var load_btn := _find_button(tabs, "Carregar save")
		check(save_btn != null, "Contas tem Salvar agora")
		check(load_btn != null, "Contas tem Carregar save")
		if save_btn != null:
			save_btn.emit_signal("pressed")
			await _wait(2)
			var status := tabs.find_child("TabStatus", true, false) as Label
			check(status != null and status.text.contains("salvo"), "Salvar mostra feedback de sucesso")
		if load_btn != null:
			load_btn.emit_signal("pressed")
			await _wait(3)
			var status2 := tabs.find_child("TabStatus", true, false) as Label
			check(status2 != null and (status2.text.contains("carregado") or status2.text.contains("Carregando")), "Carregar mostra feedback")

	var bridge := root.get_node_or_null("VisualThemeBoot/TransmogBridge")
	check(bridge != null, "TransmogBridge presente")
	if bridge != null and bridge.has_method("aplicar"):
		bridge.call("aplicar", "ninja")
		await _wait(2)
		check(Palette.current_class(root) == "ninja", "Retrato e Lobby seguem a classe do transmog")
		var save := root.get_node_or_null("SaveManager")
		var bloco: Variant = save.save_data.get("transmog_estilo", {}) if save != null else {}
		check(bloco is Dictionary and str((bloco as Dictionary).get("classe", "")) == "ninja", "TransmogManager gravou a classe escolhida")

	for size in [Vector2i(1280, 720), Vector2i(2560, 1440)]:
		DisplayServer.window_set_size(size)
		await _wait(4)
		if tabs != null:
			for spec in TabCatalog.TABS:
				tabs.call("open_tab", str(spec.get("id", "")))
				await _wait(3)
				var icon := tabs.find_child("Tab_" + str(spec.get("id", "")), true, false) as Control
				check(icon != null and icon.position.x >= 0.0 and icon.position.y >= 0.0, "Aba %s cabe em %dx%d" % [str(spec.get("id", "")), size.x, size.y])
			tabs.call("close_tab")

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(18)
	ThemeBoot.ensure(self)
	await _wait(6)
	var boot := root.get_node_or_null("VisualThemeBoot/CombatPolishBoot")
	check(boot != null, "CombatPolishBoot ativo")
	var mana := current_scene.find_child("ManaBarPolish", true, false) if current_scene != null else null
	check(mana != null, "Barra de mana polida no combate")
	var skill := current_scene.find_child("SkillBar", true, false) if current_scene != null else null
	var iconed := 0
	if skill != null:
		for child in skill.get_children():
			if child is Button and (child as Button).icon != null:
				iconed += 1
	check(iconed >= 3, "Slots de habilidade com ícone (%d)" % iconed)
	var fury := current_scene.find_child("BarraFuria", true, false) if current_scene != null else null
	check(fury != null, "Barra de fúria presente")
	var hp := current_scene.find_child("HealthBar", true, false) as ProgressBar if current_scene != null else null
	check(hp != null and hp.has_theme_stylebox_override("fill"), "Barra de vida polida")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _find_button(root_node: Node, caption: String) -> Button:
	if root_node == null:
		return null
	for node in root_node.find_children("*", "Button", true, false):
		if (node as Button).text == caption:
			return node as Button
	return null
