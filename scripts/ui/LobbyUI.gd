extends Control

@onready var hero = get_node_or_null("../Hero")
@onready var class_label = $Panel/ClassLabel

var classes = ["warrior", "trojan", "archer", "taoist", "ninja"]
var nomes = ["Guerreiro", "Troiano", "Arqueiro", "Taoísta", "Ninja"]
var current_index = 0
var _icons: Array[Control] = []

func _ready() -> void:
	_setup_fonts()
	_setup_floating_icons()
	$Panel/HBox/Prev.pressed.connect(func(): change(-1))
	$Panel/HBox/Next.pressed.connect(func(): change(1))
	$Panel/StartCombat.pressed.connect(_start_combat)
	$Panel/Back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	load_saved_class()
	update_display()

func _setup_fonts() -> void:
	var theme := Theme.new()
	var font_size := 22
	theme.set_font_size("font_size", "Label", font_size)
	theme.set_font_size("font_size", "Button", 20)
	$Panel.theme = theme
	if class_label:
		class_label.add_theme_font_size_override("font_size", 28)
		class_label.add_theme_color_override("font_color", Color(1, 0.9, 0.6))

func _setup_floating_icons() -> void:
	var icon_data = [
		{"nome": "Mochila", "cena": "res://scenes/ui/Bag.tscn", "pos": Vector2(-180, -60)},
		{"nome": "Forja", "cena": "res://scenes/forge/Forge.tscn", "pos": Vector2(180, -60)},
		{"nome": "Equipar", "cena": "res://scenes/ui/Equipment.tscn", "pos": Vector2(-140, 80)},
		{"nome": "Loja", "cena": "res://scenes/ui/Shop.tscn", "pos": Vector2(140, 80)},
		{"nome": "Missões", "cena": "res://scenes/ui/Achievements.tscn", "pos": Vector2(0, 140)},
	]
	for data in icon_data:
		var btn := Button.new()
		btn.text = data.nome
		btn.custom_minimum_size = Vector2(100, 50)
		btn.position = data.pos
		btn.pressed.connect(func(): get_tree().change_scene_to_file(data.cena))
		btn.modulate = Color(1, 0.95, 0.8, 0.9)
		add_child(btn)
		_icons.append(btn)

func _process(_delta: float) -> void:
	# Keep icons relative to hero/pedestal
	var center = size / 2
	for i in _icons.size():
		var btn = _icons[i]
		if btn:
			btn.position = center + btn.position.normalized() * 160 if btn.position.length() > 10 else center

func load_saved_class() -> void:
	if has_node("/root/SaveManager"):
		var saved = get_node("/root/SaveManager").save_data.get("classe", "warrior")
		current_index = classes.find(saved)
		if current_index < 0:
			current_index = 0

func change(dir: int) -> void:
	current_index = (current_index + dir + classes.size()) % classes.size()
	var classe = classes[current_index]
	if hero and hero.has_method("set_classe"):
		hero.set_classe(classe)
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").save_data.classe = classe
		get_node("/root/SaveManager").store()
	update_display()

func update_display() -> void:
	if class_label:
		class_label.text = nomes[current_index]

func _start_combat() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		flow.endless_mode = false
		flow.go_to_scene("res://scenes/combat/Combat.tscn", true)
	else:
		get_tree().change_scene_to_file("res://scenes/combat/Combat.tscn")

func _add_mode_button() -> void:
	var btn := Button.new()
	btn.text = "Modos de Jogo"
	btn.position = Vector2(40, 200)
	btn.custom_minimum_size = Vector2(180, 45)
	btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/ModeSelect.tscn"))
	add_child(btn)
