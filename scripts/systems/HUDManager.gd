extends Control
# HUDManager — mantém o nó HUD e SkillBar ativos, ocultando os rótulos/barras legados
# duplicados no canto superior esquerdo (substituídos pelo painel unificado do CombatDirector).

const LEGACY_NODES := ["HealthBar", "XPBar", "Level", "Gold", "XP", "Wave"]


func _ready() -> void:
	for n in LEGACY_NODES:
		if has_node(n):
			get_node(n).visible = false
	_add_inventory_buttons()


func _add_inventory_buttons() -> void:
	if has_node("MochilaBtn"):
		return
	var bag := Button.new()
	bag.name = "MochilaBtn"
	bag.text = "Mochila"
	bag.position = Vector2(1080, 16)
	bag.custom_minimum_size = Vector2(88, 32)
	bag.pressed.connect(_open_bag)
	add_child(bag)
	var forge := Button.new()
	forge.name = "ForjaBtn"
	forge.text = "Forja"
	forge.position = Vector2(1176, 16)
	forge.custom_minimum_size = Vector2(80, 32)
	forge.pressed.connect(_open_forge)
	add_child(forge)


func _open_bag() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("open_daily_from"):
		flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/Bag.tscn")


func _open_forge() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("open_daily_from"):
		flow.open_daily_from("res://scenes/lobby/Lobby.tscn")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/forge/Forge.tscn")


func _process(_delta: float) -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager").save_data
	if has_node("Level"):
		$Level.text = "Nível " + str(s.get("nivel", 1))
	if has_node("Gold"):
		$Gold.text = "Ouro: " + str(s.get("ouro", 0))
	if has_node("XP"):
		$XP.text = "XP: " + str(s.get("xp", 0))
	var waves = get_tree().get_nodes_in_group("wave_manager")
	if not waves.is_empty() and has_node("Wave"):
		$Wave.text = "Onda: " + str(waves[0].wave)
