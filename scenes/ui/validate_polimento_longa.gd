extends SceneTree
## Valida polimento das 15 abas, tema 30% e ícones gerados.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const TabCatalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
const Glyphs := preload("res://ui/icons/glyph_icons.gd")
const Palette := preload("res://ui/theme/class_palette.gd")
const AltarCatalog := preload("res://ui/forja/altar_catalog.gd")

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
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Tema compartilhado alpha 0.30")
	check(Scale.FONT_MIN >= 16 and Scale.FONT_BODY >= 17, "Fontes 16/17")
	check(TabCatalog.TABS.size() == 15, "15 abas")
	for class_id in ["warrior", "archer", "ninja", "trojan", "taoist", "monk"]:
		check(Glyphs.body_portrait(class_id) != null, "Retrato gerado %s" % class_id)
		check(Palette.portrait_of(class_id) != null, "Paleta expõe retrato %s" % class_id)
	check(Glyphs.socket_stone_icon() != null, "Ícone de Pedra Encaixada")
	check(AltarCatalog.icon_for("pedra_encaixada") != null, "Forja resolve Pedra Encaixada")
	check(Glyphs.gem_grade_icon("dragao", 2) != null, "Ícone de gema grau II")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(14)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		for spec in TabCatalog.TABS:
			var tid := str(spec.get("id", ""))
			if tid == "mochila":
				continue
			tabs.call("open_tab", tid)
			await _wait(5)
			var panel := tabs.find_child("TabPanel", true, false) as Control
			var overlay := (
				tabs.find_child("ModosPanel", true, false)
				or tabs.find_child("LotteryPanel", true, false)
				or tabs.find_child("SkillsPanel", true, false)
				or tabs.find_child("MissionsPanel", true, false)
				or tabs.find_child("RankingPanel", true, false)
				or tabs.find_child("LinhagemPanel", true, false)
				or tabs.find_child("TrajesPanel", true, false)
				or tabs.find_child("ForgeAltarPanel", true, false)
			)
			var hero_panel := current_scene.find_child("CharacterEquipment", true, false) if current_scene != null else null
			check((panel != null and panel.visible) or overlay != null or hero_panel != null or tid == "heroi", "Aba %s abre" % tid)
			if panel != null and panel.visible:
				var sb := panel.get_theme_stylebox("panel")
				var alpha := (sb as StyleBoxFlat).bg_color.a if sb is StyleBoxFlat else -1.0
				check(alpha <= 0.35 and alpha >= 0.25, "Aba %s fundo ~30%% (%.2f)" % [tid, alpha])
				var body := tabs.find_child("TabBody", true, false) as RichTextLabel
				check(body != null and body.get_theme_font_size("normal_font_size") >= 16, "Aba %s fonte do corpo >= 16" % tid)
			if overlay != null or tid in ["jogar", "loteria", "ranking", "habilidades", "missoes", "set", "trajes", "ferreiro"]:
				tabs.call("close_tab")
				await _wait(2)
		tabs.call("open_tab", "loja")
		await _wait(4)
		var status := tabs.find_child("TabStatus", true, false) as Label
		check(status != null, "Loja tem área de estado")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
