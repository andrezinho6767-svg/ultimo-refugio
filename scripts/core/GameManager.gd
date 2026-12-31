extends Node

# Gerenciador central do jogo

func _ready() -> void:
	# Inicializa sistemas se necessário
	pass

func change_to_lobby() -> void:
	get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")

func change_to_combat() -> void:
	get_tree().change_scene_to_file("res://scenes/combat/Combat.tscn")

func change_to_forge() -> void:
	get_tree().change_scene_to_file("res://scenes/forge/Forge.tscn")
