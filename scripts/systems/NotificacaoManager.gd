extends Node
class_name NotificacaoManager
# Sistema de notificações

signal notificacao_enviada(titulo: String, mensagem: String)

func enviar(titulo: String, mensagem: String) -> void:
	notificacao_enviada.emit(titulo, mensagem)
