extends Control

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.08, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	var title := Label.new()
	title.text = "Seleção de Modo"
	title.position = Vector2(40, 20)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	add_child(title)
	
	var y = 80
	var modes = ["campanha", "torre", "arena", "sobrevivencia", "chefes", "ascensao", "acampamento"]
	var nomes = ["Campanha", "Torre do Abismo", "Arena", "Sobrevivência", "Chefes", "Ascensão", "Acampamento"]
	
	for i in modes.size():
		var btn := Button.new()
		btn.text = nomes[i]
		btn.position = Vector2(40, y)
		btn.custom_minimum_size = Vector2(300, 50)
		var mode = modes[i]
		btn.pressed.connect(func(): _start_mode(mode))
		add_child(btn)
		y += 60
	
	var back := Button.new()
	back.text = "Voltar"
	back.position = Vector2(40, y + 20)
	back.custom_minimum_size = Vector2(150, 45)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn"))
	add_child(back)

func _start_mode(mode: String) -> void:
	if has_node("/root/GameFlow"):
		get_node("/root/GameFlow").current_mode = mode
	get_tree().change_scene_to_file("res://scenes/combat/Combat.tscn")
