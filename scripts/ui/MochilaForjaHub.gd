extends Control
## Cena de teste dedicada para abrir Mochila e Forja sem passar pelo combate.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(480, 220)
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = "Último Refúgio — Mochila e Forja"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	box.add_child(title)
	var hint := Label.new()
	hint.text = "Atalhos: I abre a Mochila · F abre a Forja · ESC volta"
	box.add_child(hint)
	var bag := Button.new()
	bag.name = "OpenBag"
	bag.text = "Abrir Mochila"
	bag.custom_minimum_size = Vector2(240, 44)
	bag.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/ui/Bag.tscn"))
	box.add_child(bag)
	var forge := Button.new()
	forge.name = "OpenForge"
	forge.text = "Abrir Forja"
	forge.custom_minimum_size = Vector2(240, 44)
	forge.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/forge/Forge.tscn"))
	box.add_child(forge)
	var menu := Button.new()
	menu.text = "Menu principal"
	menu.custom_minimum_size = Vector2(240, 44)
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	box.add_child(menu)
	if has_node("/root/InventorySys"):
		get_node("/root/InventorySys").ensure_ready()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_I:
			get_tree().change_scene_to_file("res://scenes/ui/Bag.tscn")
		elif event.physical_keycode == KEY_F:
			get_tree().change_scene_to_file("res://scenes/forge/Forge.tscn")
		elif event.physical_keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
