extends Node
class_name ConfigManager
# Configurações do jogador

var config: Dictionary = {
	"volume_musica": 1.0,
	"volume_sfx": 1.0,
	"qualidade_grafica": "alta",
	"idioma": "pt"
}

func set_config(chave: String, valor) -> void:
	config[chave] = valor

func get_config(chave: String):
	return config.get(chave)
