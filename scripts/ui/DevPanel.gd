extends Control

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.05, 0.05, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	var title := Label.new()
	title.text = "Painel de Desenvolvedor"
	title.position = Vector2(40, 20)
	title.add_theme_font_size_override("font_size", 28)
	add_child(title)
	
	var y = 80
	var actions = [
		["Adicionar 1000 Ouro", "add_ouro"],
		["Adicionar Materiais", "add_mats"],
		["Imortal", "imortal"],
		["Energia Infinita", "energia"],
		["Ir para Fase 10", "fase10"]
	]
	
	for action in actions:
		var btn := Button.new()
		btn.text = action[0]
		btn.position = Vector2(40, y)
		btn.custom_minimum_size = Vector2(250, 40)
		var act = action[1]
		btn.pressed.connect(func(): _do_action(act))
		add_child(btn)
		y += 50
	
	var back := Button.new()
	back.text = "Voltar"
	back.position = Vector2(40, y + 20)
	back.custom_minimum_size = Vector2(150, 40)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn"))
	add_child(back)

func _do_action(act: String) -> void:
	if not has_node("/root/SaveManager"):
		return
	var save = get_node("/root/SaveManager")
	match act:
		"add_ouro":
			save.save_data.ouro = int(save.save_data.get("ouro", 0)) + 1000
		"add_mats":
			if not (save.save_data.get("mat", null) is Dictionary):
				save.save_data["mat"] = {}
			for m in ["pedra", "pedra_1", "pedra_2", "pedra_3", "pedra_4", "pedra_5", "pedra_6", "pedra_7", "pedra_8", "pedra_9", "pedra_10", "pedra_11", "pedra_12", "perola", "broca", "frag", "essencia", "selo"]:
				save.save_data.mat[m] = int(save.save_data.mat.get(m, 0)) + 10
			save.save_data.mat["pedra_1"] = int(save.save_data.mat.get("pedra", 0))
			if not (save.save_data.get("gem", null) is Dictionary):
				save.save_data["gem"] = {}
			for g in ["dragao", "fenix", "tartaruga", "furia"]:
				save.save_data.gem[g] = int(save.save_data.gem.get(g, 0)) + 5
		"imortal":
			save.save_data["dev_imortal"] = true
		"energia":
			save.save_data["dev_energia"] = true
		"fase10":
			if has_node("/root/GameFlow"):
				get_node("/root/GameFlow").current_stage = 10
	save.store()
