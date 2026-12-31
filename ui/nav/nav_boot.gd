extends Node
## Sobe a barra de navegação e o HUD do Lobby. Só UI.

const TopBarScript := preload("res://ui/nav/top_bar.gd")
const BottomScript := preload("res://ui/nav/bottom_hud.gd")
const ModosFactory := preload("res://ui/modos/modos_factory.gd")

var _layer: CanvasLayer
var _top: PanelContainer
var _bottom: PanelContainer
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
	_top.connect("modos_pedidos", _abrir_modos)
	_top.connect("aba_pedida", _abrir_aba)
	_top.connect("config_pedida", _abrir_config)

	_bottom = BottomScript.new()
	_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.offset_left = 12.0
	_bottom.offset_right = -12.0
	_bottom.offset_top = -112.0
	_bottom.offset_bottom = -4.0
	raiz.add_child(_bottom)
	_bottom.call("setup", lobby)
	_bottom.connect("lutar_pedido", _abrir_modos)
	_bottom.connect("forjar_pedido", func() -> void: _abrir_aba("forja"))
	_bottom.connect("acampamento_pedido", _abrir_acampamento)
	_bottom.connect("habilidade_pedida", _usar_habilidade)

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

	var botao := Button.new()
	botao.name = "NavAbrirModos"
	botao.text = "Modos"
	botao.custom_minimum_size = Vector2(96, 36)
	botao.set_anchors_preset(Control.PRESET_TOP_LEFT)
	botao.offset_left = 592.0
	botao.offset_top = 54.0
	botao.offset_right = 688.0
	botao.offset_bottom = 88.0
	var ThemeKit := preload("res://ui/theme/panel_theme.gd")
	ThemeKit.style_button(botao)
	botao.pressed.connect(_abrir_modos)
	raiz.add_child(botao)


func _esconder_legado(lobby: Node) -> void:
	var ui := lobby.get_node_or_null("LobbyUI")
	if ui != null:
		var panel := ui.get_node_or_null("Panel")
		if panel is CanvasItem:
			(panel as CanvasItem).visible = false
	var nivel := lobby.get_node_or_null("LevelDisplay")
	if nivel is CanvasItem:
		(nivel as CanvasItem).visible = false


func _tabs() -> Node:
	var lobby := get_parent()
	if lobby == null:
		return null
	return lobby.get_node_or_null("LobbyTabs")


func _abrir_modos() -> void:
	var tabs := _tabs()
	if tabs != null and tabs.has_method("open_tab"):
		tabs.call("open_tab", "jogar")
		if _top != null:
			_top.call("marcar", "jogar")
		return
	ModosFactory.open_overlay(self)


func _abrir_aba(tab_id: String) -> void:
	var mapa := {
		"heroi": "heroi",
		"itens": "mochila",
		"loja": "loja",
		"forja": "ferreiro",
		"jornada": "missoes",
		"premios": "loteria",
	}
	var alvo := str(mapa.get(tab_id, tab_id))
	var tabs := _tabs()
	if tabs != null and tabs.has_method("open_tab"):
		tabs.call("open_tab", alvo)
	if _top != null:
		_top.call("marcar", tab_id)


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


func _abrir_acampamento() -> void:
	_abrir_modos()
	_mostrar_toast("Acampamento do Refúgio")


func _usar_habilidade(slot: int) -> void:
	_mostrar_toast("Habilidade %d" % (slot + 1))


func _mostrar_toast(texto: String) -> void:
	if _toast == null:
		return
	_toast.text = texto
	_toast.visible = true
