extends Node
class_name IdiomaManager
# Sistema de idioma

var idioma_atual: String = "pt"
var traducoes: Dictionary = {}

func set_idioma(idioma: String) -> void:
	idioma_atual = idioma

func traduzir(chave: String) -> String:
	return str(traducoes.get(chave, chave))
