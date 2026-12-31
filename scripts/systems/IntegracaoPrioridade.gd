extends Node
class_name IntegracaoPrioridade
# Ponto central de integração dos sistemas prioritários
# Conecta Forja, Economia, Itens Avançados, Lobby e Equipamentos

func _ready() -> void:
	_conectar_sinais()

func _conectar_sinais() -> void:
	var forge := get_node_or_null("/root/ForgeSys")
	var economia := get_node_or_null("/root/EconomiaManager")
	var avancado := get_node_or_null("/root/ItemAvancadoManager")
	if forge and forge.has_signal("forged"):
		forge.forged.connect(_on_item_forjado)

func _on_item_forjado(item: Dictionary, sucesso: bool) -> void:
	if sucesso:
		# Notificar conquistas, missões, etc.
		var conquistas := get_node_or_null("/root/ConquistaManager")
		if conquistas and conquistas.has_method("desbloquear"):
			conquistas.desbloquear("primeira_forja")
