extends SceneTree
## Valida os ícones do bloco 6A: modos, Oficina e barra de combate.

const Icons := preload("res://ui/icons/IconCatalog.gd")
const Oficina := preload("res://ui/oficina/oficina_catalog.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Prefs := preload("res://ui/tutorial/tutorial_prefs.gd")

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


func _tex_ok(tex: Texture2D) -> bool:
	return tex != null and tex.get_width() >= 64 and tex.get_height() >= 64


func _run() -> void:
	for id in ["torre", "ascensao", "arena", "titan", "campanha"]:
		check(_tex_ok(Icons.texture_for_mode(id)), "Modo %s tem arte" % id)
	for id in ["bencao", "qualidade", "compose", "estrelas"]:
		check(_tex_ok(Icons.texture_for_material(id)), "Operação %s tem ícone" % id)
	for id in ["sword_iron", "shield_elven", "armor_paladin", "spirit_essence", "potion_hp", "potion_mp"]:
		check(_tex_ok(Icons.texture_for_combat(id)), "Barra de combate tem %s" % id)
		check(FileAccess.file_exists("res://icons/%s.png" % id), "PNG de combate %s existe" % id)
	var com_icone := 0
	for row in Oficina.ACOES:
		if str(row.get("icon", "")) != "":
			com_icone += 1
	check(com_icone == Oficina.ACOES.size(), "As 14 ações da Oficina têm ícone")

	Prefs.marcar("forja")
	Prefs.marcar("loteria")
	Prefs.marcar("missao")
	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	ThemeBoot.ensure(self)
	await _wait(6)
	var tabs := current_scene.get_node_or_null("LobbyTabs") if current_scene != null else null
	check(tabs != null, "LobbyTabs presente")
	if tabs != null:
		tabs.call("open_tab", "jogar")
		await _wait(10)
		for id in ["torre", "ascensao", "arena", "titan"]:
			var btn := current_scene.find_child("Modo_%s" % id, true, false) as Button
			check(btn != null and btn.icon != null, "Aba Jogar mostra o ícone de %s" % id)
		tabs.call("open_tab", "ferreiro")
		await _wait(12)
		var altar := current_scene.find_child("ForgeAltarPanel", true, false)
		var open_btn := altar.find_child("AbrirOficina", true, false) as Button if altar != null else null
		check(open_btn != null, "Forja abre a Oficina")
		if open_btn != null:
			open_btn.emit_signal("pressed")
			await _wait(8)
		for id in ["bencao", "qualidade", "compose", "estrelas"]:
			var acao := current_scene.find_child("Acao_%s" % id, true, false) as Button
			check(acao != null and acao.icon != null, "Oficina mostra o ícone de %s" % id)

	change_scene_to_file("res://scenes/ui/ModeSelect.tscn")
	await _wait(16)
	ThemeBoot.ensure(self)
	await _wait(8)
	var torre_btn: Button = null
	if current_scene != null:
		for child in current_scene.get_children():
			if child is Button and (child as Button).text == "Torre do Abismo":
				torre_btn = child as Button
	check(torre_btn != null and torre_btn.icon != null, "Seleção de modos mostra a arte da Torre")
	var titan_btn := current_scene.find_child("ModoTitan", true, false) as Button if current_scene != null else null
	check(titan_btn != null and titan_btn.icon != null, "Seleção de modos mostra a arte do Titã")

	change_scene_to_file("res://scenes/combat/Combat.tscn")
	await _wait(28)
	ThemeBoot.ensure(self)
	await _wait(10)
	var sword := Icons.texture_for_combat("sword_iron")
	var potion := Icons.texture_for_combat("potion_hp")
	var achou_espada := false
	var achou_pocao := false
	if current_scene != null:
		var rects: Array[TextureRect] = []
		_collect(current_scene, rects)
		for rect in rects:
			if rect.texture == sword:
				achou_espada = true
			if rect.texture == potion:
				achou_pocao = true
	check(achou_espada, "Combate mostra a espada de ferro")
	check(achou_pocao, "Combate mostra a poção de vida")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _collect(node: Node, out: Array[TextureRect]) -> void:
	if node is TextureRect:
		out.append(node as TextureRect)
	for child in node.get_children():
		_collect(child, out)
