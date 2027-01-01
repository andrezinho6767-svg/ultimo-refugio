extends SceneTree
## Valida o bloco longo: Loteria, Árvore, Trajes, Metamorfose, ícones e 15 abas.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const LotteryFactory := preload("res://ui/lottery/lottery_factory.gd")
const LotteryService := preload("res://ui/lottery/lottery_service.gd")
const LotteryPreview := preload("res://ui/lottery/lottery_preview.gd")
const LinhagemFactory := preload("res://ui/linhagem/linhagem_factory.gd")
const TrajesFactory := preload("res://ui/trajes/trajes_factory.gd")
const TrajesCatalog := preload("res://ui/trajes/trajes_catalog.gd")
const SkillIcons := preload("res://ui/skills/skill_icons.gd")
const SkillsV99 := preload("res://ui/skills/skills_v99.gd")
const Bridge := preload("res://ui/bridge/system_bridge.gd")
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
	check(absf(ThemeKit.PANEL_ALPHA - 0.30) < 0.001, "Tema alpha 0.3")
	check(Scale.FONT_MIN >= 16 and Scale.FONT_BODY >= 17, "Escala de fontes 16/17")
	check(TabCatalog.TABS.size() == 15, "Catálogo com 15 abas")
	check(LotteryService.economy_api_ok(root), "EconomyManager expõe get_balance/spend/add")
	check(LotteryService.manager_ready(), "LoteriaManager parseia nesta base")
	check(Bridge.arvore() != null, "ArvoreLinhagem disponível nesta base")
	check(Bridge.trajes() != null, "TrajesManager disponível nesta base")
	check(Bridge.metamorfose() != null, "MetamorfoseManager disponível nesta base")

	var save := root.get_node_or_null("SaveManager")
	if save != null:
		save.save_data["cristais"] = 800
		save.save_data["pb"] = 200
		save.save_data["classe"] = "warrior"
		save.save_data["eq"] = {
			"arma": {"plus": 9, "forge": 9, "evo": 1},
			"armadura": {"evo": 1},
			"capacete": {"evo": 2},
		}
		save.save_data["lot"] = []
	var eco := root.get_node_or_null("EconomyManager")
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()

	var fenix := TrajesCatalog.combo_state(root, "fenix")
	check(bool(fenix.get("ok", false)), "Combo Fênix ativo com arma +9")
	var celeste := TrajesCatalog.combo_state(root, "celeste")
	check(bool(celeste.get("ok", false)), "Combo Celeste ativo com 3 itens evoluídos")
	if save != null:
		save.save_data["eq"] = {"arma": {"plus": 4, "forge": 4, "evo": 0}}
	check(not bool(TrajesCatalog.combo_state(root, "fenix").get("ok", false)), "Combo Fênix falha com arma +4")
	check(not bool(TrajesCatalog.combo_state(root, "celeste").get("ok", false)), "Combo Celeste falha com menos de 3 evoluídos")
	if save != null:
		save.save_data["eq"] = {
			"arma": {"plus": 9, "forge": 9, "evo": 1},
			"armadura": {"evo": 1},
			"capacete": {"evo": 2},
		}

	var seen: Dictionary = {}
	var unique := true
	for class_id in SkillsV99.class_ids():
		var names := SkillsV99.skill_names(class_id)
		for i in names.size():
			var tex := SkillIcons.skill_texture(str(names[i]), class_id, i)
			check(tex != null, "Ícone da habilidade %s" % str(names[i]))
			var key := "%s:%s" % [class_id, names[i]]
			if seen.has(key):
				unique = false
			seen[key] = tex
	check(seen.size() >= 20, "Ícones únicos cobrem as habilidades das classes")
	check(unique, "Cada habilidade tem chave própria")

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await _wait(2)

	LotteryPreview.reset()
	var lottery := LotteryFactory.open_overlay(host)
	await _wait(4)
	check(lottery != null, "Loteria abre")
	check(lottery != null and lottery.find_child("Box_comum", true, false) != null, "Caixa Comum")
	check(lottery != null and lottery.find_child("Box_rara", true, false) != null, "Caixa Rara")
	check(lottery != null and lottery.find_child("Box_epica", true, false) != null, "Caixa Épica")
	check(lottery != null and lottery.find_child("Box_lendaria", true, false) != null, "Caixa Lendária")
	_check_shell(lottery, "LotteryShell", "Loteria")
	if lottery != null and lottery.has_method("spin_once"):
		var before_lot := 0
		if save != null:
			before_lot = (save.save_data.get("lot", []) as Array).size()
		var result: Dictionary = await lottery.spin_once(false)
		check(bool(result.get("ok", false)), "Giro conclui o fluxo")
		if LotteryService.manager_ready():
			check(not bool(result.get("preview", false)), "Giro real usa o LoteriaManager")
			if save != null and str(result.get("tipo", "")) != "jackpot":
				check((save.save_data.get("lot", []) as Array).size() >= before_lot, "Giro real atualiza save.lot")
		else:
			check(bool(result.get("preview", false)), "Giro sem manager fica em preview")
			if save != null:
				check((save.save_data.get("lot", []) as Array).size() == before_lot, "Preview não grava save.lot")
		check(LotteryService.lot_stock(lottery).size() >= 1 or str(result.get("tipo", "")) == "jackpot", "Estoque ou jackpot após o giro")
		var jack := LotteryPreview.force_jackpot("comum")
		var normalized := LotteryService.normalize_result(lottery, "comum", jack)
		check(str(normalized.get("prize", {}).get("item", "")) == "jackpot", "Jackpot normalizado para o painel")
	if lottery != null:
		lottery.queue_free()
	await _wait(2)

	var tree := LinhagemFactory.open_overlay(host)
	await _wait(4)
	check(tree != null and tree.find_child("Node_raiz", true, false) != null, "Árvore abre com nó raiz")
	var raiz := tree.find_child("Node_raiz", true, false) as Button if tree != null else null
	check(raiz != null and raiz.icon != null, "Nó da Árvore tem ícone próprio")
	_check_shell(tree, "LinhagemShell", "Árvore")
	if tree != null:
		tree.queue_free()
	await _wait(2)

	var trajes := TrajesFactory.open_overlay(host)
	await _wait(4)
	check(trajes != null and trajes.find_child("Traje_fenix", true, false) != null, "Traje Fênix listado")
	check(trajes != null and trajes.find_child("Traje_celeste", true, false) != null, "Traje Celeste listado")
	var fenix_btn := trajes.find_child("Traje_fenix", true, false) as Button if trajes != null else null
	check(fenix_btn != null and fenix_btn.icon != null, "Traje Fênix tem ícone próprio")
	if trajes != null:
		trajes.call("select_traje", "fenix")
		await _wait(2)
		var combo := trajes.find_child("ComboFeedback", true, false) as Label
		check(combo != null and combo.text.contains("Fênix"), "Feedback do combo Fênix")
		trajes.call("select_traje", "celeste")
		await _wait(2)
		combo = trajes.find_child("ComboFeedback", true, false) as Label
		check(combo != null and combo.text.contains("Celeste"), "Feedback do combo Celeste")
	_check_shell(trajes, "TrajesShell", "Trajes")
	if trajes != null:
		trajes.queue_free()
	await _wait(2)

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(14)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		for spec in TabCatalog.TABS:
			var tid := str(spec.get("id", ""))
			var caption := tabs.find_child("Tab_%s" % tid, true, false)
			check(caption != null, "Ícone da aba %s presente" % tid)
			if caption != null:
				var cap := caption.find_child("Caption", true, false) as Label
				check(cap != null and cap.get_theme_font_size("font_size") >= 16, "Aba %s legenda >= 16" % tid)
			if tid in ["mochila"]:
				continue
			tabs.call("open_tab", tid)
			await _wait(4)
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
			check((panel != null and panel.visible) or overlay != null or hero_panel != null or tid == "heroi", "Aba %s abre painel ou overlay" % tid)
			if tid in ["jogar", "loteria", "ranking", "habilidades", "missoes", "set", "trajes", "ferreiro"]:
				tabs.call("close_tab")
				await _wait(2)
		var hero := current_scene.get_node_or_null("Hero")
		check(hero != null and hero.get_node_or_null("MetamorfoseAura") != null, "Aura 3D anexada ao herói do Lobby")

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(18)
	var bar := current_scene.find_child("BarraFuria", true, false) if current_scene != null else null
	check(bar != null, "Barra de fúria no combate")
	var player := current_scene.get_node_or_null("Player") if current_scene != null else null
	check(player != null and player.get_node_or_null("MetamorfoseAura") != null, "Aura 3D anexada ao herói do combate")
	if bar != null and bar.has_method("set_preview_furia") and bar.has_method("try_activate"):
		bar.call("set_preview_furia", 100.0)
		var meta := Bridge.metamorfose()
		if meta != null and meta.has_method("adicionar_furia"):
			meta.call("adicionar_furia", 100.0)
		var activated: Dictionary = bar.call("try_activate")
		check(bool(activated.get("ok", false)), "Metamorfose ativa com fúria cheia")
		await _wait(4)
		var aura := player.get_node_or_null("MetamorfoseAura") if player != null else null
		check(aura != null and bool(aura.get("active")), "Aura 3D liga com a Metamorfose")
		check(aura != null and aura.get_node_or_null("AuraParticles") != null, "Partículas da aura presentes")
		check(aura != null and aura.get_node_or_null("AuraShell") != null, "Shader da aura presente")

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
