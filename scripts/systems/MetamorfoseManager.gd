extends Node
class_name MetamorfoseManager
# Sistema de metamorfose por classe

signal metamorfose_ativada(classe: String, forma: String)

var forma_atual: String = ""

func ativar(classe: String, forma: String) -> Dictionary:
	forma_atual = forma
	metamorfose_ativada.emit(classe, forma)
	return {"success": true, "forma": forma}
