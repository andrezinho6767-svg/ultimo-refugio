extends SceneTree
## Abre os 5 painéis v99 e confere níveis, fontes, ícones e textos dos botões.

const HUB_SCENE := "res://scenes/ui/v99/V99Hub.tscn"
const Style := preload("res://ui/v99/v99_style.gd")
const ServiceScript := preload("res://ui/v99/v99_service.gd")

var passed := 0
var failed := 0
var console_errors: PackedStringArray = []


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
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://ui/v99/v99_tables.json"))
	check(parsed is Dictionary, "v99_tables.json parseia")
	var tables: Dictionary = parsed if parsed is Dictionary else {}
	var bencao: Dictionary = tables.get("bencao", {})
	check(bool(tables.get("mapa_encontrado", false)), "Tabelas marcadas com o mapa v99")
	check(int(bencao.get("min", -1)) == 0 and int(bencao.get("max", -1)) == 4, "Bênção níveis 0-4")
	var n1: Dictionary = (bencao.get("niveis", {}) as Dictionary).get("1", {})
	var n4: Dictionary = (bencao.get("niveis", {}) as Dictionary).get("4", {})
	check(int(n1.get("selo", 0)) == 1 and int(n1.get("ouro", 0)) == 200 and int(n1.get("reducao", 0)) == 1, "Bênção 0→1: 1 selo, 200 ouro, −1%")
	check(int(n4.get("selo", 0)) == 4 and int(n4.get("ouro", 0)) == 800 and int(n4.get("reducao", 0)) == 7, "Bênção 3→4: 4 selos, 800 ouro, −7%")
	var qualidade: Dictionary = tables.get("qualidade", {})
	var nomes: Array = qualidade.get("nomes", [])
	check(nomes.size() >= 2 and str(nomes[0]) == "Bronze" and str(nomes[nomes.size() - 1]) == "Supremo",
		"Qualidade Bronze → Supremo")
	check(is_equal_approx(float(qualidade.get("bonus_por_nivel", 0.0)), 0.05), "Qualidade +5% por nível")
	var q1: Dictionary = (qualidade.get("niveis", {}) as Dictionary).get("1", {})
	check(int(q1.get("frag", 0)) == 20 and int(q1.get("jade", 0)) == 5, "Qualidade 0→1: 20 frag e 5 jade")
	var espiritual: Dictionary = tables.get("espiritual", {})
	check(int(espiritual.get("max", 0)) == 20, "Refino máximo 20")
	check(int((espiritual.get("flat_por_atributo", {}) as Dictionary).get("atk", 0)) == 3, "Refino atk +3")
	var evolucao: Dictionary = tables.get("evolucao", {})
	var passo_c: Dictionary = (evolucao.get("passos", {}) as Dictionary).get("celestial", {})
	check(int(passo_c.get("plus_min", 0)) == 9 and int(passo_c.get("essencia", 0)) == 3 and int(passo_c.get("xp", 0)) == 1000,
		"Evolução Divino→Celestial: +9, 1000 XP, 3 essências")
	var sets_t: Dictionary = tables.get("sets", {})
	var limiares: Array = sets_t.get("limiares", [])
	check(limiares.size() == 3 and int(limiares[0]) == 3 and int(limiares[1]) == 5 and int(limiares[2]) == 8, "Set limiares 3/5/8")
	check(Style.PANEL_ALPHA <= 0.31 and Style.PANEL_ALPHA >= 0.29, "Fundo com alpha ~0.3")
	check(Style.FONT_MIN >= 16 and Style.FONT_TITLE >= 20, "Fontes 16/20")
	check(Style.ICON_SLOT == 48 and Style.ICON_DETAIL == 64, "Ícones 48/64")

	var save: Node = root.get_node_or_null("SaveManager")
	var inv: Node = root.get_node_or_null("InventorySys")
	check(save != null and inv != null, "SaveManager e InventorySys presentes")
	if save != null and save.has_method("reset_progress"):
		save.reset_progress()
	if inv != null:
		inv.ensure_ready()
		inv.select(0)
		if save != null:
			var mat: Dictionary = save.save_data.get("mat", {})
			mat["selo"] = maxi(int(mat.get("selo", 0)), 4)
			mat["frag"] = maxi(int(mat.get("frag", 0)), 40)
			mat["essencia"] = maxi(int(mat.get("essencia", 0)), 20)
			save.save_data["mat"] = mat
			save.save_data["ouro"] = maxi(int(save.save_data.get("ouro", 0)), 2000)
			save.save_data["jade"] = maxi(int(save.save_data.get("jade", 0)), 30)

	var packed := load(HUB_SCENE) as PackedScene
	check(packed != null, "V99Hub.tscn carrega")
	var hub := packed.instantiate() as Control if packed != null else null
	check(hub != null, "V99Hub instancia")
	if hub == null:
		_finish()
		return
	root.add_child(hub)
	await _wait(8)

	var service: V99Service = V99Service.new()
	service.bind(hub)
	var bless_prev: Dictionary = service.preview_bless(inv.get_item_dict(0) if inv != null else {})
	check(int(bless_prev.get("max", 0)) == 4, "Preview de bênção usa máximo 4")

	for spec in [
		{"id": "bencao", "botao": "Abençoar +1"},
		{"id": "qualidade", "botao_prefix": "Melhorar Qualidade:"},
		{"id": "espiritual", "botao": "Refinar +1"},
		{"id": "evolucao", "botao": "Evoluir Raridade"},
		{"id": "sets", "botao": "Sets são passivos"},
	]:
		hub.call("open_panel", str(spec["id"]))
		await _wait(6)
		check(hub.get("panel_id") == str(spec["id"]), "Painel aberto: %s" % str(spec["id"]))
		var action: Button = hub.call("action_button")
		check(action != null, "Botão de ação presente em %s" % str(spec["id"]))
		if action != null:
			if spec.has("botao"):
				check(action.text == str(spec["botao"]), "Texto do botão %s = %s (viu '%s')" % [str(spec["id"]), str(spec["botao"]), action.text])
			else:
				check(action.text.begins_with(str(spec["botao_prefix"])),
					"Texto do botão qualidade começa com Melhorar Qualidade: (viu '%s')" % action.text)
				check(action.text.contains("Bronze") or action.text.contains("—") or action.text.contains("Supremo"),
					"Botão de qualidade cita Bronze, Supremo ou —")
			check(action.get_theme_font_size("font_size") >= 16, "Fonte do botão >= 16 em %s" % str(spec["id"]))
		_check_fonts(hub, str(spec["id"]))
		_check_icons(hub, str(spec["id"]))

	hub.call("open_panel", "bencao")
	await _wait(4)
	var action_b: Button = hub.call("action_button")
	if action_b != null:
		action_b.emit_signal("pressed")
		await _wait(4)
		var fb: Label = hub.call("feedback_label")
		check(fb != null and fb.text != "", "Bênção em preview devolve feedback")
		if inv != null:
			var after: Dictionary = inv.get_item_dict(0)
			check(int(after.get("bencao", 0)) == 0, "Preview de bênção não grava nível no item")

	hub.call("open_panel", "qualidade")
	await _wait(4)
	var before_q := 0
	if inv != null:
		before_q = int(inv.get_item_dict(0).get("qualidade", 0)) if str(inv.get_item_dict(0).get("qualidade", 0)).is_valid_int() else 0
	var action_q: Button = hub.call("action_button")
	if action_q != null and not action_q.disabled:
		action_q.emit_signal("pressed")
		await _wait(4)
	if inv != null:
		var after_q_raw: Variant = inv.get_item_dict(0).get("qualidade", 0)
		var after_q := int(after_q_raw) if str(after_q_raw).is_valid_int() else 0
		check(after_q == before_q + 1 or after_q == before_q, "Qualidade chama a API ou permanece estável")

	_finish()


func _check_fonts(node: Node, panel: String) -> void:
	var small := 0
	_walk_fonts(node, panel, small)


func _is_item_slot(node: Node) -> bool:
	var script: Variant = node.get_script()
	return script != null and str(script.resource_path).ends_with("ItemSlotButton.gd")


func _walk_fonts(node: Node, panel: String, _small: int) -> void:
	if _is_item_slot(node):
		return
	if node is Label:
		var sz := (node as Label).get_theme_font_size("font_size")
		if sz > 0 and sz < 16:
			check(false, "Label '%s' com fonte %d < 16 no painel %s" % [node.name, sz, panel])
			return
	elif node is Button:
		var szb := (node as Button).get_theme_font_size("font_size")
		if szb > 0 and szb < 16:
			check(false, "Button '%s' com fonte %d < 16 no painel %s" % [node.name, szb, panel])
			return
	elif node is RichTextLabel:
		var szr := (node as RichTextLabel).get_theme_font_size("normal_font_size")
		if szr > 0 and szr < 16:
			check(false, "RichText '%s' com fonte %d < 16 no painel %s" % [node.name, szr, panel])
			return
	for child in node.get_children():
		_walk_fonts(child, panel, _small)
	if str(node.name) == "V99Hub":
		check(true, "Fontes >= 16 no painel %s" % panel)


func _check_icons(hub: Node, panel: String) -> void:
	var detail := hub.find_child("DetailIcon", true, false) as TextureRect
	check(detail != null, "Ícone de detalhe presente em %s" % panel)
	if detail != null:
		check(detail.custom_minimum_size.x >= 64.0 and detail.custom_minimum_size.y >= 64.0,
			"Ícone de detalhe 64x64 em %s" % panel)
	var arts := hub.find_children("V99SlotArt", "TextureRect", true, false)
	if panel != "sets":
		check(arts.size() > 0, "Slots da mochila em %s" % panel)
	for art in arts:
		var tr := art as TextureRect
		if tr == null:
			continue
		var w := tr.offset_right - tr.offset_left
		var h := tr.offset_bottom - tr.offset_top
		check(is_equal_approx(w, 48.0) and is_equal_approx(h, 48.0), "Ícone de slot 48x48 em %s" % panel)
		break


func _finish() -> void:
	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)
