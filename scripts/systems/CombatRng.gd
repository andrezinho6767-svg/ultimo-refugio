extends RefCounted
# RNG semeável/injetável para o combate v99. Testes fixam a semente ou injetam uma fila.

var _rng := RandomNumberGenerator.new()
var _fila: Array[float] = []
var semente: int = 99


func _init(seed_value: int = 99) -> void:
	semear(seed_value)


func semear(seed_value: int) -> void:
	semente = seed_value
	_rng.seed = seed_value
	_fila.clear()


func injetar_fila(valores: Array) -> void:
	_fila.clear()
	for v in valores:
		_fila.append(float(v))


func randf() -> float:
	if not _fila.is_empty():
		return float(_fila.pop_front())
	return _rng.randf()


func randf_range(a: float, b: float) -> float:
	return a + (b - a) * randf()
