extends SceneTree
## Valida carga, parse e comportamento básico do painel de Modos de Jogo.

const Catalog := preload("res://scripts/ui/modos/modos_jogo_catalog.gd")
const Factory := preload("res://scripts/ui/modos/modos_jogo_factory.gd")
const ThemeKit := preload("res://scripts/ui/modos/modos_jogo_theme.gd")

var failed := 0
var _picked: String = ""
var _closed := false


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func check(ok: bool, label: String) -> void:
	if ok:
		print("OK  ", label)
	else:
		failed += 1
		print("FAIL ", label)


func _run() -> void:
	check(Catalog.ids().size() == 7, "catálogo tem 7 modos")
	var esperados := PackedStringArray([
		"campanha", "sobrevivencia", "arena", "torre", "titan", "ascensao", "mundo"
	])
	check(Catalog.ids() == esperados, "ids na ordem pedida")
	check(Catalog.nome("torre") == "Torre do Abismo", "nome informativo da Torre")
	check(Catalog.nome("titan") == "Titã Imortal", "nome informativo do Titã")
	check(str(Catalog.por_id("campanha").get("descricao", "")).contains("300"), "Campanha cita 300 fases")
	check(ThemeKit.PANEL_ALPHA >= 0.69 and ThemeKit.PANEL_ALPHA <= 0.71, "alpha do painel ~0.70")

	var packed := load("res://scenes/ui/modos/ModosJogoPanel.tscn") as PackedScene
	check(packed != null, "cena ModosJogoPanel carrega")
	var preview := load("res://scenes/ui/modos/ModosJogoPreview.tscn") as PackedScene
	check(preview != null, "cena ModosJogoPreview carrega")
	var theme_res := load("res://themes/modos_jogo_theme.tres")
	check(theme_res is Theme, "tema próprio carrega")

	var panel := Factory.instantiate_panel()
	check(panel != null, "fábrica instancia o painel")
	if panel == null:
		_finish()
		return
	root.add_child(panel)
	await _wait(4)

	check(panel.find_child("ModosJogoShell", true, false) != null, "shell do painel existe")
	check(panel.find_child("ModosJogoFechar", true, false) != null, "botão Fechar existe")
	check(panel.find_child("ModosJogoGrade", true, false) != null, "grade de cartões existe")
	check(panel.find_child("Card_mundo", true, false) != null, "Mundo Aberto ocupa a última linha")
	for mode_id in esperados:
		check(panel.find_child("Card_" + mode_id, true, false) != null, "cartão " + mode_id)
		check(panel.find_child("ModoBtn_" + mode_id, true, false) != null, "botão " + mode_id)
		check(panel.find_child("Desc_" + mode_id, true, false) != null, "descrição " + mode_id)

	if panel.has_signal("mode_selected"):
		panel.mode_selected.connect(_on_mode)
	if panel.has_signal("closed"):
		panel.closed.connect(_on_closed)

	var btn := panel.find_child("ModoBtn_campanha", true, false) as Button
	check(btn != null, "botão Campanha encontrado")
	if btn != null:
		btn.emit_signal("pressed")
		await _wait(2)
	check(_picked == "campanha", "sinal mode_selected emite campanha")
	var status := panel.find_child("ModosJogoStatus", true, false) as Label
	check(status != null and status.text.contains("Em breve"), "placeholder Em breve")

	var shell := panel.find_child("ModosJogoShell", true, false) as PanelContainer
	if shell != null:
		var box := shell.get_theme_stylebox("panel") as StyleBoxFlat
		check(box != null and is_equal_approx(box.bg_color.a, 0.70), "fundo do painel com alpha 0.70")

	var fechar := panel.find_child("ModosJogoFechar", true, false) as Button
	if fechar != null:
		if "auto_free_on_close" in panel:
			panel.set("auto_free_on_close", false)
		fechar.emit_signal("pressed")
		await _wait(2)
	check(_closed, "sinal closed dispara ao Fechar")

	if is_instance_valid(panel):
		panel.queue_free()
	await _wait(1)

	var host := Control.new()
	host.name = "HostOverlay"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var overlay := Factory.open_overlay(host)
	check(overlay != null, "fábrica abre overlay no host")
	check(Factory.open_overlay(host) == overlay, "fábrica reusa o painel aberto")
	Factory.close_overlay(host)
	await _wait(2)
	check(host.find_child("ModosJogoPanel", true, false) == null, "fábrica fecha o overlay")
	check(host.find_child("ModosJogoLayer", true, false) == null, "fábrica remove a CanvasLayer")
	host.queue_free()
	await _wait(1)
	_finish()


func _on_mode(mode_id: String) -> void:
	_picked = mode_id


func _on_closed() -> void:
	_closed = true


func _finish() -> void:
	print("MODOS_JOGO failed=%d" % failed)
	quit(0 if failed == 0 else 1)
