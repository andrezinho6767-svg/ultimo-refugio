extends Node
# DifficultyScaler (autoload "Difficulty") — curva de dificuldade das ondas.
# Modelo (ver CHANGELOG_balanceamento.md):
#   ondas 1-3: suaves (vida x0.80..0.92, dano x0.70..0.84)
#   onda 4+:   crescimento linear moderado
#   tetos:     vida x6.0, dano x3.0 (a curva para de crescer por volta da onda 45)
# A variedade (EnemyVariety) entra como MULTIPLICADOR sobre a base do inimigo,
# normalizada pela média dos tipos, para não apagar a escala da onda.

@export var hp_growth: float = 0.12
@export var dmg_growth: float = 0.08
@export var boss_every: int = 5

const EARLY_WAVES := 3
const EARLY_HP_BASE := 0.80
const EARLY_HP_STEP := 0.06
const EARLY_DMG_BASE := 0.70
const EARLY_DMG_STEP := 0.07
const HP_CAP := 6.0
const DMG_CAP := 3.0

# Chefes: vida = base x (1 + 0.35 x (nº do chefe - 1)); dano = base x (1 + 0.10 x (nº do chefe - 1))
const BOSS_BASE_HP := 420.0
const BOSS_HP_STEP := 0.35
const BOSS_HP_CAP := 6000.0
const BOSS_BASE_DMG := 11.0
const BOSS_DMG_STEP := 0.08
const BOSS_DMG_CAP := 40.0

# Médias de EnemyVariety (hp 28/22/18/55/70, dmg 5/9/7/14/12)
const VARIETY_AVG_HP := 38.6
const VARIETY_AVG_DMG := 9.4


func hp_multiplier(wave: int) -> float:
	var w := maxi(wave, 1)
	var m: float
	if w <= EARLY_WAVES:
		m = EARLY_HP_BASE + EARLY_HP_STEP * (w - 1)
	else:
		m = EARLY_HP_BASE + EARLY_HP_STEP * (EARLY_WAVES - 1) + hp_growth * (w - EARLY_WAVES)
	return minf(m, HP_CAP)


func dmg_multiplier(wave: int) -> float:
	var w := maxi(wave, 1)
	var m: float
	if w <= EARLY_WAVES:
		m = EARLY_DMG_BASE + EARLY_DMG_STEP * (w - 1)
	else:
		m = EARLY_DMG_BASE + EARLY_DMG_STEP * (EARLY_WAVES - 1) + dmg_growth * (w - EARLY_WAVES)
	return minf(m, DMG_CAP)


func is_boss_wave(wave: int) -> bool:
	return wave > 0 and wave % boss_every == 0


## Inimigo comum: base (Enemy.gd) x curva da onda x variedade (multiplicador).
func apply_to_enemy(enemy: Node, wave: int, is_boss: bool = false, variety: Dictionary = {}) -> void:
	var hp_m := hp_multiplier(wave)
	var dmg_m := dmg_multiplier(wave)
	if not variety.is_empty():
		hp_m *= float(variety.get("hp", VARIETY_AVG_HP)) / VARIETY_AVG_HP
		dmg_m *= float(variety.get("dmg", VARIETY_AVG_DMG)) / VARIETY_AVG_DMG
		if "speed" in enemy and variety.has("speed"):
			enemy.speed = float(variety.speed)
	if is_boss:
		hp_m *= 4.0
		dmg_m *= 1.8
	if "max_health" in enemy:
		enemy.max_health = maxf(1.0, roundf(float(enemy.max_health) * hp_m))
		enemy.health = enemy.max_health
	if "damage" in enemy:
		enemy.damage = maxf(1.0, roundf(float(enemy.damage) * dmg_m))


## Chefe da onda (chamado pelo BossSpawner depois que o chefe entra na árvore).
func apply_to_boss(boss: Node, wave: int) -> void:
	var n := maxi(1, int(wave / boss_every))  # 1º chefe na onda 5, 2º na 10...
	if "max_health" in boss:
		boss.max_health = minf(BOSS_HP_CAP, roundf(BOSS_BASE_HP * (1.0 + BOSS_HP_STEP * (n - 1))))
		boss.health = boss.max_health
	if "damage" in boss:
		boss.damage = minf(BOSS_DMG_CAP, roundf(BOSS_BASE_DMG * (1.0 + BOSS_DMG_STEP * (n - 1))))
