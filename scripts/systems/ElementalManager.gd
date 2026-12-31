extends Node
class_name ElementalManager
# Sistema elemental e resistências

const ELEMENTOS := ["fogo", "gelo", "raio", "veneno", "sagrado", "sombrio"]

func calcular_dano(dano_base: float, elemento: String, resistencias: Dictionary) -> float:
	var resist := float(resistencias.get(elemento, 0.0))
	return dano_base * (1.0 - clampf(resist, 0.0, 0.75))
