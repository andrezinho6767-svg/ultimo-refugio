extends Node
class_name AccountLevel

# Nível de conta v99 (mapa seção 1.4)
static func nivel_de_xp(xp: int) -> int:
	return 1 + int(floor(sqrt(float(xp) / 40.0)))

static func xp_para_nivel(nivel: int) -> int:
	var L := maxi(1, nivel)
	return int(40.0 * float(L - 1) * float(L - 1))
