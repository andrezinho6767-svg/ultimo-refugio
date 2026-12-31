class_name VisualArtDirection
extends RefCounted

## Direção de arte compartilhada do Último Refúgio 3D (v5).
## Lobby e Combate compartilham esta paleta, a mesma direção da Fenda Dourada,
## o mesmo ângulo de luz e a mesma cor de horizonte para fusão atmosférica.
##
## Tema: cidadela élfica (pedra marfim/arenito claro, verdete, filetes dourados),
## outono (dourado, âmbar, carmesim, ferrugem), crepúsculo frio (azul-violeta)
## e FENDA DOURADA como ponto focal quente.

# ---------------------------------------------------------------- paleta
const SKY_ZENITH := Color(0.04, 0.07, 0.22)
const SKY_MID := Color(0.24, 0.20, 0.45)
const SKY_HORIZON_ROSE := Color(0.62, 0.40, 0.54)
const SKY_HORIZON_COMBAT := Color(0.74, 0.54, 0.46)
const SKY_HORIZON_LOBBY := Color(0.78, 0.58, 0.48)

const RIFT_CORE := Color(1.0, 0.98, 0.88)
const RIFT_INNER := Color(1.0, 0.78, 0.32)
const RIFT_OUTER := Color(0.95, 0.54, 0.20)
const RIFT_EDGE_ACCENT := Color(0.72, 0.60, 0.94)

const AUTUMN_GOLD := Color(0.92, 0.70, 0.24)
const AUTUMN_AMBER := Color(0.84, 0.48, 0.16)
const AUTUMN_CRIMSON := Color(0.64, 0.20, 0.16)
const AUTUMN_RUST := Color(0.48, 0.25, 0.14)
const TREE_BARK := Color(0.38, 0.27, 0.20)
const TREE_BARK_DARK := Color(0.30, 0.21, 0.16)

const STONE_IVORY := Color(0.84, 0.80, 0.72)
const STONE_SANDSTONE := Color(0.72, 0.68, 0.61)
const VERDIGRIS := Color(0.38, 0.47, 0.44)
const GOLD_TRIM := Color(0.88, 0.72, 0.36)

const RIM_GOLD := Color(1.0, 0.83, 0.48)
const RIM_AMBER_SHADOW := Color(0.78, 0.60, 0.44)
const LIGHT_WARM := Color(1.0, 0.85, 0.66)
const FILL_COOL := Color(0.48, 0.55, 0.86)
const FOG_DUSK := Color(0.50, 0.48, 0.64)
const FOG_WARM := FOG_DUSK # alias de compatibilidade

## Direção (a partir da cena) para onde está a Fenda Dourada no céu.
## A luz principal vem dessa direção, alinhando o rim light com a fenda.
const RIFT_DIRECTION := Vector3(0.24, 0.22, -0.94)

const PRESET_COMBAT := 0
const PRESET_LOBBY := 1


## Parâmetros que diferenciam Lobby e Combate.
static func preset_params(preset: int) -> Dictionary:
	if preset == PRESET_LOBBY:
		# Cidadela élfica calma ao crepúsculo: mais clara, fenda serena.
		return {
			"key_energy": 1.12,
			"key_color": Color(1.0, 0.87, 0.70),
			"fill_energy": 0.24,
			"rift_light_energy": 0.28,
			"rim_strength": 0.72,
			"exposure": 0.94,
			"horizon_color": SKY_HORIZON_LOBBY,
			"vignette_strength": 0.14,
		}
	# Combate: crepúsculo mais dramático, fenda mais intensa.
	return {
		"key_energy": 1.32,
		"key_color": LIGHT_WARM,
		"fill_energy": 0.22,
		"rift_light_energy": 0.52,
		"rim_strength": 0.82,
		"exposure": 0.93,
		"horizon_color": SKY_HORIZON_COMBAT,
		"vignette_strength": 0.18,
	}


## Rotação (graus) para uma DirectionalLight3D emitir luz VINDO de 'from_dir'.
static func light_rotation_degrees_from_direction(from_dir: Vector3) -> Vector3:
	var d: Vector3 = from_dir.normalized()
	if d.length_squared() < 0.0001:
		d = Vector3(0.0, 0.5, -0.866).normalized()
	var up: Vector3 = Vector3.UP
	if absf(d.dot(up)) > 0.999:
		up = Vector3.FORWARD
	var basis := Basis.looking_at(-d, up)
	return basis.get_euler() * (180.0 / PI)
