extends Node
# Progression (autoload) — nível e XP do jogador.
# Persistência: save_data["nivel"] (chave lida pelo HUD) e save_data["xp_prog"].
# Antes gravava só "level", que o HUD não lia, e não recarregava ao iniciar.

signal xp_changed(xp: int, xp_to_next: int, level: int)
signal leveled_up(level: int)

const MAX_LEVEL := 99
const MAX_XP_TO_NEXT := 1000000

var level: int = 1
var xp: int = 0
var xp_to_next: int = 100


func _ready() -> void:
	_load_from_save()


func _load_from_save() -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	level = clampi(int(s.save_data.get("nivel", s.save_data.get("level", 1))), 1, MAX_LEVEL)
	xp = maxi(0, int(s.save_data.get("xp_prog", 0)))
	xp_to_next = 100
	for i in range(1, level):
		xp_to_next = mini(MAX_XP_TO_NEXT, maxi(100, int(xp_to_next * 1.35)))
	if xp >= xp_to_next:
		xp = xp_to_next - 1


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	while xp >= xp_to_next and level < MAX_LEVEL:
		xp -= xp_to_next
		level_up()
	if level >= MAX_LEVEL:
		xp = 0
	_sync_save(false)
	xp_changed.emit(xp, xp_to_next, level)


func level_up() -> void:
	level = mini(MAX_LEVEL, level + 1)
	xp_to_next = mini(MAX_XP_TO_NEXT, maxi(100, int(xp_to_next * 1.35)))
	_sync_save(true)
	leveled_up.emit(level)
	print("Level Up! Nível ", level)


func _sync_save(write: bool) -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	s.save_data["nivel"] = level
	s.save_data["level"] = level
	s.save_data["xp_prog"] = xp
	if write:
		s.store()


func xp_for_kill(wave: int) -> int:
	return 4 + wave * 2
