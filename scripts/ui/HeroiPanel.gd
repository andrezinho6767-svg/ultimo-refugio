extends Control
## Painel Herói do Lobby. Reusa CharacterEquipment e aplica o tema 0.7.

signal closed

const Tema := preload("res://scripts/ui/PainelTema.gd")
const HERO_SCENE := preload("res://scenes/ui/CharacterEquipment.tscn")

var _overlay_host: Node = null
var _inner: Control = null


func _ready() -> void:
	name = "HeroiPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_priority = -100
	theme = Tema.shared_theme()
	_inner = HERO_SCENE.instantiate() as Control
	_inner.name = "CharacterEquipment"
	_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_inner)
	if _inner.has_method("setup_as_overlay"):
		_inner.call("setup_as_overlay", self)
	_aplicar_tema()
	call_deferred("_aplicar_tema")


func _process(_delta: float) -> void:
	# O binder visual do projeto reaplica alpha 0.30 no CharacterEquipment.
	# Mantém o fundo em 0.7 enquanto o painel Herói estiver aberto.
	_aplicar_tema()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func close_tab() -> void:
	_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _aplicar_tema() -> void:
	if _inner == null:
		return
	Tema.apply_to_tree(_inner)
	var dim := _inner.get_node_or_null("Dim") as ColorRect
	if dim != null:
		dim.color = Tema.SCENE_DIM
	var shell := _inner.find_child("Shell", true, false) as Control
	if shell != null:
		Tema.apply_panel(shell)


func _go_back() -> void:
	closed.emit()
	if _overlay_host != null and is_instance_valid(_overlay_host) and _overlay_host.has_method("close_panel"):
		return
	queue_free()
