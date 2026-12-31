extends Node
class_name LobbyManager
# Gerenciador do Lobby completo com abas (v99)

signal aba_aberta(aba: String)
signal aba_fechada(aba: String)

const ABAS := [
	"jogar", "heroi", "loja", "loteria", "set",
	"mochila", "moedas", "habilidades", "trajes",
	"ferreiro", "forja_espiritual", "cronicas",
	"missoes", "ranking", "contas"
]

var aba_atual: String = ""

func abrir_aba(aba: String) -> void:
	if not ABAS.has(aba):
		push_warning("Lobby: aba inválida %s" % aba)
		return
	aba_atual = aba
	aba_aberta.emit(aba)

func fechar_aba() -> void:
	if aba_atual != "":
		aba_fechada.emit(aba_atual)
		aba_atual = ""

func get_abas() -> Array:
	return ABAS.duplicate()
