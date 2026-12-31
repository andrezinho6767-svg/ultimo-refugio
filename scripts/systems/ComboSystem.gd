extends Node
# Combo (autoload "Combo") — multiplicador de dano por acertos seguidos.
# Cada uso de ataque/habilidade que acerta conta como 1 acerto de combo
# (Tiro Triplo e áreas contam uma vez, não por golpe/alvo).

signal combo_changed(count: int, multiplier: float)

var count: int = 0
var timer: float = 0.0
var window: float = 2.0

func register_hit() -> void:
	count += 1
	timer = window
	combo_changed.emit(count, get_multiplier())

func get_multiplier() -> float:
	if count >= 20:
		return 1.5
	elif count >= 10:
		return 1.25
	elif count >= 5:
		return 1.1
	return 1.0

func break_combo() -> void:
	count = 0
	timer = 0.0
	combo_changed.emit(0, 1.0)

## Zera o combo sem emitir sinal de quebra (início de combate).
func reset() -> void:
	count = 0
	timer = 0.0

func _process(delta: float) -> void:
	if count > 0:
		timer -= delta
		if timer <= 0:
			break_combo()
