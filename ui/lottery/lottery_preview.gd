extends RefCounted
## Fallback visual da Loteria quando LoteriaManager não parseia.
## Não grava save.lot e não debita EconomyManager. O estoque fica só na sessão.

const Catalog := preload("res://ui/lottery/lottery_catalog.gd")

static var session_stock: Array[Dictionary] = []
static var session_spins: int = 0
static var _rng := RandomNumberGenerator.new()
static var _seeded: bool = false


static func reset() -> void:
	session_stock.clear()
	session_spins = 0


static func stock() -> Array:
	return session_stock.duplicate(true)


static func spin(host: Node, box_id: String, balance: int) -> Dictionary:
	_ensure_rng()
	var box := Catalog.box_by_id(box_id)
	var cost := Catalog.cost_of(box_id)
	if cost <= 0:
		return {"ok": false, "preview": true, "motivo": "caixa_invalida", "msg": "Caixa inválida."}
	if balance < cost:
		return {
			"ok": false,
			"preview": true,
			"motivo": "faltam_cristais",
			"necessario": cost,
			"atual": balance,
			"msg": "Preview: faltam cristais. Saldo %d, custo %d. Save intacto." % [balance, cost],
		}
	session_spins += 1
	if _rng.randf() * 100.0 < float(Catalog.PREMIO_MAXIMO_PCT):
		var cristais := cost * Catalog.JACKPOT_CRISTAIS_MULT
		var ouro := cost * Catalog.JACKPOT_OURO_MULT
		return {
			"ok": true,
			"preview": true,
			"tipo": "jackpot",
			"caixa": box_id,
			"cristais": cristais,
			"ouro": ouro,
			"msg": "Preview jackpot: %d cristais + %d ouro. Save intacto até LoteriaManager parsear." % [cristais, ouro],
		}
	var plus := _roll_plus(box_id)
	var rarity := _roll_rarity(box_id)
	var slots: Array[String] = ["capacete", "armadura", "arma", "anel", "colar", "botas"]
	var slot: String = slots[_rng.randi() % slots.size()]
	var item := {
		"id": "preview_%s_%d" % [slot, session_spins],
		"slot": slot,
		"nome": "%s +%d (%s)" % [slot.capitalize(), plus, rarity.capitalize()],
		"plus": plus,
		"raridade": rarity,
		"caixa": box_id,
		"origem": "preview",
	}
	session_stock.append(item)
	return {
		"ok": true,
		"preview": true,
		"tipo": "item",
		"caixa": box_id,
		"item": item,
		"msg": "Preview: %s. Save intacto até LoteriaManager parsear." % str(item.get("nome", "")),
	}


static func force_jackpot(box_id: String) -> Dictionary:
	var cost := Catalog.cost_of(box_id)
	var cristais := cost * Catalog.JACKPOT_CRISTAIS_MULT
	var ouro := cost * Catalog.JACKPOT_OURO_MULT
	return {
		"ok": true,
		"preview": true,
		"tipo": "jackpot",
		"caixa": box_id,
		"cristais": cristais,
		"ouro": ouro,
		"msg": "Preview jackpot forçado para validação visual.",
	}


static func _roll_plus(box_id: String) -> int:
	var rows := Catalog.plus_rows(box_id)
	var total := 0.0
	for row in rows:
		if row is Dictionary:
			total += float(row.get("pct", 0.0))
	var roll := _rng.randf() * maxf(total, 1.0)
	var acc := 0.0
	var last := 0
	for row in rows:
		if not (row is Dictionary):
			continue
		last = int(row.get("plus", 0))
		acc += float(row.get("pct", 0.0))
		if roll <= acc:
			return last
	return last


static func _roll_rarity(box_id: String) -> String:
	var box := Catalog.box_by_id(box_id)
	var base := str(box.get("rarity", "comum"))
	if _rng.randf() * 100.0 < float(Catalog.CHANCE_TOPO_PCT):
		match box_id:
			"comum":
				return "raro"
			"rara":
				return "epico"
			"epica":
				return "lendario"
			"lendaria":
				return "divino"
	return base


static func _ensure_rng() -> void:
	if _seeded:
		return
	_rng.randomize()
	_seeded = true
