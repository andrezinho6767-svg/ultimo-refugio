extends Node
# Buffs (autoload "Buffs") — buffs temporários por atributo.
# Regras de acúmulo:
#   - mesmo id: não soma; fica o maior valor e a maior duração restante (recarregar renova).
#   - ids diferentes no mesmo atributo: somam, até o teto STAT_CAPS.

signal buff_applied(id: String, stat: String, value: float, duration: float)
signal buff_expired(id: String)

const STAT_CAPS := {"atk": 1.0, "crit": 0.50, "speed": 0.60}   # tetos por atributo
const DEFAULT_CAP := 2.0

var active: Dictionary = {}


func apply(id: String, stat: String, value: float, duration: float) -> void:
	if active.has(id):
		var b: Dictionary = active[id]
		b.stat = stat
		b.value = maxf(float(b.value), value)
		b.restante = maxf(float(b.restante), duration)
	else:
		active[id] = {"stat": stat, "value": value, "restante": duration}
	buff_applied.emit(id, stat, value, duration)


## Aplica um buff composto (múltiplos atributos com a mesma duração), ex.: Esquiva Perfeita.
func add_buff(id: String, duration: float, bonuses: Dictionary) -> void:
	for stat in bonuses:
		var val := float(bonuses[stat])
		if val != 0.0:
			apply("%s:%s" % [id, str(stat)], str(stat), val, duration)


func get_bonus(stat: String) -> float:
	var total = 0.0
	for b in active.values():
		if b.stat == stat:
			total += b.value
	return minf(total, float(STAT_CAPS.get(stat, DEFAULT_CAP)))


func has_buff(id: String) -> bool:
	return active.has(id)


func remaining(id: String) -> float:
	return float(active[id].restante) if active.has(id) else 0.0


func remove(id: String) -> void:
	if active.erase(id):
		buff_expired.emit(id)


func clear() -> void:
	var ids := active.keys()
	active.clear()
	for id in ids:
		buff_expired.emit(id)


func _process(delta: float) -> void:
	var expired = []
	for id in active:
		active[id].restante -= delta
		if active[id].restante <= 0:
			expired.append(id)
	for id in expired:
		active.erase(id)
		buff_expired.emit(id)
