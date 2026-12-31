extends Node
class_name ProjetilManager
# Sistema de projéteis

signal projetil_criado(tipo: String, dano: float)

func criar(tipo: String, dano: float, origem: Vector2, direcao: Vector2) -> Dictionary:
	projetil_criado.emit(tipo, dano)
	return {"tipo": tipo, "dano": dano, "origem": origem, "direcao": direcao}
