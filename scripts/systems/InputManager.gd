extends Node
class_name InputManager
# Gerenciador de inputs e keybinds

var keybinds: Dictionary = {
	"mover_cima": "W",
	"mover_baixo": "S",
	"mover_esquerda": "A",
	"mover_direita": "D",
	"atacar": "MOUSE_LEFT",
	"habilidade_1": "1",
	"habilidade_2": "2",
	"inventario": "I",
	"forja": "F"
}

func get_keybind(acao: String) -> String:
	return str(keybinds.get(acao, ""))
