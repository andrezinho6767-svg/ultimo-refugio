extends Node
class_name EsquivaManager
# Sistema de esquiva

signal esquiva_sucesso

var chance_base: float = 0.05

func tentar_esquivar(bonus: float = 0.0) -> bool:
	var chance := clampf(chance_base + bonus, 0.0, 0.50)
	var sucesso := randf() < chance
	if sucesso:
		esquiva_sucesso.emit()
	return sucesso
