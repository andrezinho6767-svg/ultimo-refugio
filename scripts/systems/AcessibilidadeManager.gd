extends Node
class_name AcessibilidadeManager
# Opções de acessibilidade

var alto_contraste: bool = false
var texto_grande: bool = false
var reducao_efeitos: bool = false

func set_alto_contraste(v: bool) -> void:
	alto_contraste = v

func set_texto_grande(v: bool) -> void:
	texto_grande = v
