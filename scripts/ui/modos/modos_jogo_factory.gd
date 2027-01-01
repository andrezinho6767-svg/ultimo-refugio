extends RefCounted
## Instancia o painel de Modos de Jogo. O Lobby ainda não chama esta fábrica.
##
## A fábrica coloca o painel numa CanvasLayer acima do HUD do Lobby (layer 18),
## para o overlay ficar pronto quando outra frente fizer a ligação.
##
## Ligação futura (não fazer nesta branch):
##   const ModosJogoFactory := preload("res://scripts/ui/modos/modos_jogo_factory.gd")
##   var painel := ModosJogoFactory.open_overlay(lobby)
##   painel.mode_selected.connect(_on_modo_escolhido)
##   painel.closed.connect(_on_modos_fechado)

const PANEL_SCENE := preload("res://scenes/ui/modos/ModosJogoPanel.tscn")
const PANEL_NAME := "ModosJogoPanel"
const LAYER_NAME := "ModosJogoLayer"
const LAYER_INDEX := 24


static func instantiate_panel() -> Control:
	var packed := PANEL_SCENE
	if packed == null:
		return null
	var panel := packed.instantiate() as Control
	if panel != null:
		panel.name = PANEL_NAME
	return panel


static func find_panel(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	return existing as Control if existing is Control else null


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := find_panel(host)
	if existing != null:
		return existing
	var panel := instantiate_panel()
	if panel == null:
		return null
	var layer := CanvasLayer.new()
	layer.name = LAYER_NAME
	layer.layer = LAYER_INDEX
	host.add_child(layer)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(panel)
	if panel.has_method("setup_as_overlay"):
		panel.call("setup_as_overlay", host)
	if panel.has_signal("closed"):
		panel.closed.connect(func() -> void:
			if is_instance_valid(layer):
				layer.queue_free()
		)
	return panel


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var layer := host.find_child(LAYER_NAME, true, false)
	if layer != null:
		var parent := layer.get_parent()
		if parent != null:
			parent.remove_child(layer)
		layer.queue_free()
		return
	var existing := find_panel(host)
	if existing != null:
		var parent_panel := existing.get_parent()
		if parent_panel != null:
			parent_panel.remove_child(existing)
		existing.queue_free()
