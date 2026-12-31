extends Node
# EnemyVariety (autoload) — variedade de inimigos, incluindo 3 arquétipos com comportamento próprio:
#   ranged  (Arqueiro Sombrio): dispara projéteis à distância
#   charger (Bruto Investidor): telegrafa e avança em linha reta
#   healer  (Acólito Curandeiro): cura aliados feridos próximos


func get_enemy_type(wave: int) -> Dictionary:
	var types := get_enemy_types()
	var idx := mini(wave / 2, types.size() - 1)
	return types[idx]


## Lista de tipos (liberados progressivamente pelo WaveManager).
func get_enemy_types() -> Array:
	return [
		{"nome": "Zumbi", "hp": 28, "dmg": 5, "speed": 1.8, "cor": Color(0.35, 0.55, 0.25), "archetype": "melee"},
		{"nome": "Esqueleto", "hp": 22, "dmg": 9, "speed": 3.2, "cor": Color(0.75, 0.75, 0.65), "archetype": "melee"},
		{"nome": "Arqueiro Sombrio", "hp": 22, "dmg": 8, "speed": 2.4, "cor": Color(0.55, 0.28, 0.75), "archetype": "ranged"},
		{"nome": "Goblin", "hp": 18, "dmg": 7, "speed": 4.0, "cor": Color(0.5, 0.7, 0.3), "archetype": "melee"},
		{"nome": "Bruto Investidor", "hp": 52, "dmg": 13, "speed": 2.2, "cor": Color(0.82, 0.36, 0.16), "archetype": "charger"},
		{"nome": "Acólito Curandeiro", "hp": 30, "dmg": 6, "speed": 2.1, "cor": Color(0.22, 0.75, 0.45), "archetype": "healer"},
		{"nome": "Demônio", "hp": 55, "dmg": 14, "speed": 2.4, "cor": Color(0.65, 0.2, 0.2), "archetype": "melee"},
		{"nome": "Cavaleiro Negro", "hp": 70, "dmg": 12, "speed": 2.0, "cor": Color(0.3, 0.3, 0.35), "archetype": "melee"},
	]
