extends Control
## Cena isolada para abrir o painel sem passar pelo Lobby.

const PANEL_SCENE := preload("res://scenes/ui/modos/ModosJogoPanel.tscn")
const ThemeKit := preload("res://scripts/ui/modos/modos_jogo_theme.gd")
const FUNDO_PATH := "res://assets/modos/floresta.png"

var _panel: Control
var _reabrir: Button


func _ready() -> void:
	name = "ModosJogoPreview"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_montar_fundo()
	_abrir_painel()
	_montar_reabrir()


func _montar_fundo() -> void:
	var fundo := ColorRect.new()
	fundo.name = "PreviewFundo"
	fundo.color = Color(0.08, 0.12, 0.10, 1.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	if ResourceLoader.exists(FUNDO_PATH):
		var arte := TextureRect.new()
		arte.name = "PreviewArte"
		arte.texture = load(FUNDO_PATH) as Texture2D
		arte.set_anchors_preset(Control.PRESET_FULL_RECT)
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(arte)


func _abrir_painel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.visible = true
		return
	_panel = PANEL_SCENE.instantiate() as Control
	_panel.name = "ModosJogoPanel"
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	if "auto_free_on_close" in _panel:
		_panel.set("auto_free_on_close", false)
	add_child(_panel)
	if _panel.has_signal("closed"):
		_panel.closed.connect(_on_painel_fechado)
	if _reabrir != null:
		_reabrir.visible = false


func _montar_reabrir() -> void:
	_reabrir = Button.new()
	_reabrir.name = "PreviewReabrir"
	_reabrir.text = "Reabrir modos"
	_reabrir.visible = false
	_reabrir.set_anchors_preset(Control.PRESET_CENTER)
	_reabrir.offset_left = -90
	_reabrir.offset_right = 90
	_reabrir.offset_top = -22
	_reabrir.offset_bottom = 22
	_reabrir.pressed.connect(_abrir_painel)
	ThemeKit.style_button(_reabrir)
	add_child(_reabrir)


func _on_painel_fechado() -> void:
	if _reabrir != null:
		_reabrir.visible = true
