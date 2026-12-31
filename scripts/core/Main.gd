extends Node

# Script principal de inicialização

func _ready() -> void:
	# Garante que os sistemas existam
	if not has_node("/root/GameData"):
		push_warning("GameData não está como Autoload")
	if not has_node("/root/SaveManager"):
		push_warning("SaveManager não está como Autoload")
