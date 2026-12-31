extends RefCounted
## Abre a Mochila como overlay no Lobby, sem trocar de cena.
## Não edita BagUI: só instancia a cena e redireciona Voltar/Forja.

const SCENE_PATH := "res://scenes/ui/Bag.tscn"
const PANEL_NAME := "BagOverlay"
const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const ForgeFactory := preload("res://ui/forja/altar_factory.gd")


static func open_overlay(host: Node) -> Control:
	if host == null:
		return null
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		return existing as Control
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var bag := packed.instantiate() as Control
	if bag == null:
		return null
	bag.name = PANEL_NAME
	bag.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(bag)
	_prepare(bag, host)
	return bag


static func close_overlay(host: Node) -> void:
	if host == null:
		return
	var existing := host.find_child(PANEL_NAME, true, false)
	if existing != null:
		existing.queue_free()


static func _prepare(bag: Control, host: Node) -> void:
	bag.set_meta("lobby_overlay", true)
	var dim := ColorRect.new()
	dim.name = "LobbyDim"
	dim.color = ThemeKit.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag.add_child(dim)
	bag.move_child(dim, 0)
	var panel := bag.get_node_or_null("Panel") as Panel
	if panel != null:
		ThemeKit.style_panel(panel)
		panel.offset_top = maxf(panel.offset_top, 64.0)
		panel.offset_bottom = minf(panel.offset_bottom, -78.0)
	var actions := bag.get_node_or_null("ActionBar") as Control
	if actions != null:
		actions.offset_top = -118.0
		actions.offset_bottom = -74.0
	var back := bag.get_node_or_null("Panel/Back") as Button
	if back != null:
		_rewire(back, func() -> void:
			close_overlay(host)
			if host.has_method("close_tab"):
				host.call("close_tab")
		)
	var forge := bag.get_node_or_null("ActionBar/ForgeBtn") as Button
	if forge != null:
		_rewire(forge, func() -> void:
			close_overlay(host)
			ForgeFactory.open_overlay(host)
		)


static func _rewire(btn: Button, cb: Callable) -> void:
	for conn in btn.pressed.get_connections():
		btn.pressed.disconnect(conn.callable)
	btn.pressed.connect(cb)
