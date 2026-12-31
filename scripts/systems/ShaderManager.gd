extends Node
class_name ShaderManager
# Gerenciador de shaders e efeitos pós-processamento

var efeitos_ativos: Array = []

func ativar(efeito: String) -> void:
	if not efeitos_ativos.has(efeito):
		efeitos_ativos.append(efeito)

func desativar(efeito: String) -> void:
	efeitos_ativos.erase(efeito)
