extends Node
## Sobe a barra de navegação e o HUD do Lobby. Só UI.

const TopBarScript := preload("res://ui/nav/top_bar.gd")

var _layer: CanvasLayer
var _top: PanelContainer
var _toast: Label


func _ready() -> void:
	name = "NavHudBoot"
	call_deferred("_montar")


func _montar() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	_esconder_legado(lobby)
	_layer = CanvasLayer.new()
	_layer.name = "NavHudLayer"
	_layer.layer = 18
	add_child(_layer)

	var raiz := Control.new()
	raiz.name = "NavHudRoot"
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(raiz)

	_top = TopBarScript.new()
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.offset_left = 8.0
	_top.offset_right = -8.0
	_top.offset_top = 6.0
	_top.offset_bottom = 50.0
	raiz.add_child(_top)
	_top.call("setup", lobby)
	_top.connect("config_pedida", _abrir_config)

	_toast = Label.new()
	_toast.name = "NavToast"
	_toast.visible = false
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.offset_top = -140.0
	_toast.offset_bottom = -116.0
	_toast.offset_left = -180.0
	_toast.offset_right = 180.0
	_toast.add_theme_font_size_override("font_size", 18)
	raiz.add_child(_toast)


func _esconder_legado(lobby: Node) -> void:
	var ui := lobby.get_node_or_null("LobbyUI")
	if ui != null:
		var panel := ui.get_node_or_null("Panel")
		if panel is CanvasItem:
			(panel as CanvasItem).visible = false
	var nivel := lobby.get_node_or_null("LevelDisplay")
	if nivel is CanvasItem:
		(nivel as CanvasItem).visible = false


func _abrir_config() -> void:
	var caminho := "res://scenes/ui/Settings.tscn"
	if not ResourceLoader.exists(caminho):
		_mostrar_toast("Em breve")
		return
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", caminho, true)
		return
	get_tree().change_scene_to_file(caminho)


func _mostrar_toast(texto: String) -> void:
	if _toast == null:
		return
	_toast.text = texto
	_toast.visible = true
