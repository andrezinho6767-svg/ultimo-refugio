extends SceneTree
## Valida transmog, forja do altar, ícones e transparência 30%.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Palette := preload("res://ui/theme/class_palette.gd")
const TransmogFactory := preload("res://ui/transmog/transmog_factory.gd")
const ForgeFactory := preload("res://ui/forja/altar_factory.gd")
const AltarCatalog := preload("res://ui/forja/altar_catalog.gd")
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
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Painel alpha 0.30")
	check(ThemeKit.SCENE_DIM.a <= 0.20, "Véu da cena deixa o Altar visível")
	check(Palette.ids().size() == 5, "Cinco classes com estilo")
	for class_id in Palette.ids():
		var style := Palette.style_of(class_id)
		check(str(style.get("descricao", "")) != "", "Descrição de estilo %s" % class_id)
		check(Palette.icon_of(class_id) != null, "Ícone de classe %s" % class_id)
	check(AltarCatalog.STONES.size() == 12, "Grade com 12 pedras")
	for stone in AltarCatalog.STONES:
		check(AltarCatalog.icon_for(str(stone.get("icon", ""))) != null, "Ícone %s" % str(stone.get("nome", "")))
	for mat in AltarCatalog.MATERIALS:
		check(AltarCatalog.icon_for(str(mat.get("icon", ""))) != null, "Ícone %s" % str(mat.get("nome", "")))

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(2)

	var transmog := TransmogFactory.open_overlay(host)
	await _wait(4)
	check(transmog != null, "Painel de Transmogrificação abre")
	check(transmog != null and transmog.find_child("ClassCard_warrior", true, false) != null, "Cartão Warrior")
	check(transmog != null and transmog.find_child("ClassCard_archer", true, false) != null, "Cartão Archer")
	check(transmog != null and transmog.find_child("ClassCard_ninja", true, false) != null, "Cartão Ninja")
	check(transmog != null and transmog.find_child("ClassCard_trojan", true, false) != null, "Cartão Trojan")
	check(transmog != null and transmog.find_child("ClassCard_taoist", true, false) != null, "Cartão Taoist")
	_check_shell(transmog, "TransmogShell", "Transmog")
	if transmog != null and transmog.has_method("select_class"):
		transmog.call("select_class", "ninja")
		await _wait(2)
		var desc := transmog.find_child("StyleDesc", true, false) as Label
		check(desc != null and desc.text.contains("katana"), "Estilo Ninja descreve a katana")
	if transmog != null:
		transmog.queue_free()
	await _wait(2)

	var forge := ForgeFactory.open_overlay(host)
	await _wait(4)
	check(forge != null, "Forja do Altar abre")
	check(forge != null and forge.find_child("StoneGrid", true, false) != null, "Grade de pedras")
	check(forge != null and forge.find_child("MaterialGrid", true, false) != null, "Grade de materiais")
	check(forge != null and forge.find_child("Mat_pedra_1", true, false) != null, "Pedra +1 na grade")
	check(forge != null and forge.find_child("Mat_pedra_12", true, false) != null, "Pedra +12 na grade")
	check(forge != null and forge.find_child("InputSlotA", true, false) != null, "Slot de entrada A")
	check(forge != null and forge.find_child("InputSlotB", true, false) != null, "Slot de entrada B")
	var stone := forge.find_child("Mat_pedra_1", true, false) as Button if forge != null else null
	check(stone != null and stone.icon != null, "Pedra +1 tem ícone")
	if forge != null and forge.has_method("select_material") and forge.has_method("place_selected"):
		forge.call("select_material", "perola")
		forge.call("place_selected", "a")
		await _wait(2)
		var slots: Dictionary = forge.call("input_slots")
		check(str(slots.get("a", "")) == "perola", "Pérola entra no slot A")
	_check_shell(forge, "ForgeAltarShell", "Forja Altar")
	if forge != null:
		forge.queue_free()
	await _wait(2)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(14)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	check(TabCatalog.TABS.size() == 15, "15 abas")
	if tabs != null:
		tabs.call("open_tab", "ferreiro")
		await _wait(6)
		check(tabs.find_child("ForgeAltarPanel", true, false) != null, "Aba Ferreiro abre a Forja do Altar")
		tabs.call("close_tab")
		await _wait(2)
		tabs.call("open_tab", "trajes")
		await _wait(6)
		var trajes := tabs.find_child("TrajesPanel", true, false)
		check(trajes != null, "Aba Trajes abre")
		check(trajes != null and trajes.find_child("OpenTransmog", true, false) != null, "Trajes abre Transmogrificação")
	var hero := current_scene.get_node_or_null("Hero") if current_scene != null else null
	check(hero != null, "Herói 3D do Lobby presente")
	check(root.get_node_or_null("VisualThemeBoot/HeroTintBoot") != null, "Tint do herói ligado")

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
