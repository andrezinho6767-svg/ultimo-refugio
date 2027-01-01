extends SceneTree
## Valida shaders e efeitos de raridade, forja, caixa, jackpot e ranking.

const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Efeitos := preload("res://ui/vfx/vfx_efeitos.gd")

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
	for caminho in [
		"res://shaders/brilho_raridade.gdshader",
		"res://shaders/brilho_grau.gdshader",
		"res://shaders/clarao_resultado.gdshader",
		"res://shaders/abertura_caixa.gdshader",
		"res://shaders/jackpot_festa.gdshader",
		"res://shaders/subida_ranking.gdshader",
	]:
		var shader := load(caminho) as Shader
		check(shader != null, "Shader carrega: %s" % caminho.get_file())

	check(Efeitos.material_raridade(Color(0.8, 0.4, 1.0)) != null, "Material de raridade monta")
	check(Efeitos.material_grau(3) != null, "Material de grau monta")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	ThemeBoot.ensure(self)
	await _wait(8)
	var boot := root.get_node_or_null("VisualThemeBoot")
	check(boot != null and boot.get_node_or_null("VfxBoot") != null, "VfxBoot sobe no Lobby")

	var tabs := current_scene.get_node_or_null("LobbyTabs")
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "mochila")
		await _wait(24)
		var slot := _primeiro_slot(current_scene)
		check(slot != null, "Mochila tem slot de item")
		check(slot != null and slot.get_node_or_null("BrilhoRaridade") != null, "Slot recebe brilho de raridade")
		var faixa := current_scene.find_child("GemGradeStrip", true, false)
		check(faixa != null, "Faixa de gemas por grau presente")
		var gema := faixa.get_child(0) if faixa != null and faixa.get_child_count() > 0 else null
		var brilho_grau := gema.get_node_or_null("BrilhoGrau") if gema != null else null
		if brilho_grau == null:
			await _wait(12)
			gema = faixa.get_child(0) if faixa != null and faixa.get_child_count() > 0 else null
			brilho_grau = gema.get_node_or_null("BrilhoGrau") if gema != null else null
		check(brilho_grau != null, "Gema recebe brilho de grau")

		tabs.call("open_tab", "ferreiro")
		await _wait(16)
		var altar := current_scene.find_child("ForgeAltarPanel", true, false)
		check(altar != null and altar.has_method("try_forge"), "Altar pode forjar")
		if altar != null:
			altar.call("try_forge")
			await _wait(4)
			check(altar.find_child("VfxClarao", true, false) != null, "Forja dispara clarão de resultado")

		tabs.call("open_tab", "loteria")
		await _wait(16)
		var lottery := current_scene.find_child("LotteryPanel", true, false)
		check(lottery != null, "Loteria abre")
		if lottery != null:
			Efeitos.abrir_caixa(lottery)
			Efeitos.jackpot(lottery)
			await _wait(2)
			check(lottery.find_child("VfxCaixa", true, false) != null, "Abertura de caixa dispara efeito")
			check(lottery.find_child("VfxJackpot", true, false) != null, "Jackpot dispara efeito")

		tabs.call("open_tab", "ranking")
		await _wait(16)
		var ranking := current_scene.find_child("RankingPanel", true, false)
		check(ranking != null, "Ranking abre")
		check(ranking != null and ranking.has_meta("vfx_ranking"), "Ranking dispara efeito de subida")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _primeiro_slot(node: Node) -> ItemSlotButton:
	if node is ItemSlotButton and (node as ItemSlotButton).item_data != null:
		return node as ItemSlotButton
	for child in node.get_children():
		var achado := _primeiro_slot(child)
		if achado != null:
			return achado
	return null
