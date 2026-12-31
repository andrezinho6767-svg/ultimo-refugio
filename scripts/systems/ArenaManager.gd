extends Node
class_name ArenaManager
# Sistema de Arena e itens exclusivos

signal partida_iniciada(oponente: String)
signal partida_finalizada(vitoria: bool, pontos: int)

func iniciar_partida(oponente: String) -> Dictionary:
	partida_iniciada.emit(oponente)
	return {"success": true, "oponente": oponente}

func finalizar(vitoria: bool) -> Dictionary:
	var pontos := 25 if vitoria else 5
	partida_finalizada.emit(vitoria, pontos)
	return {"success": true, "pontos": pontos}
