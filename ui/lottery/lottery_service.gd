extends RefCounted
## Sorteio da Loteria v99 (4 caixas). Sem API de pagamento/entrega e sem save.lot:
## o giro é preview, registra histórico da sessão e não grava save.

const Catalog := preload("res://ui/lottery/lottery_catalog.gd")

const API_NODES := ["Lottery", "LotterySys", "LotteryManager"]
const API_METHODS := ["spin", "sortear", "draw", "open_box"]


static func find_api(host: Node) -> Node:
	if host == null:
		return null
	for node_name in API_NODES:
		var node := host.get_node_or_null("/root/%s" % node_name)
		if node == null:
			continue
		for method in API_METHODS:
			if node.has_method(method):
				return node
	return null


static func save_manager(host: Node) -> Node:
	if host == null:
		return null
	return host.get_node_or_null("/root/SaveManager")


static func balance(host: Node, box_id: String) -> int:
	var sm := save_manager(host)
	if sm == null:
		return 0
	var sd: Variant = sm.get("save_data")
	if not (sd is Dictionary):
		return 0
	return int((sd as Dictionary).get(Catalog.coin_of(box_id), 0))


static func max_spins(host: Node, box_id: String) -> int:
	var cost := Catalog.cost_of(box_id)
	if cost <= 0:
		return 0
	return int(balance(host, box_id) / cost)


static func has_delivery_api(host: Node) -> bool:
	return find_api(host) != null


static func spin_once(host: Node, box_id: String) -> Dictionary:
	var api := find_api(host)
	if api != null:
		return _spin_via_api(api, box_id)
	return _preview_spin(host, box_id)


static func spin_batch(host: Node, box_id: String, amount: int) -> Dictionary:
	var done := 0
	var prizes: Array = []
	var last: Dictionary = {"ok": false, "msg": "Nenhum giro"}
	var n := maxi(0, amount)
	for _i in n:
		last = spin_once(host, box_id)
		if not bool(last.get("ok", false)):
			break
		done += 1
		if last.get("prize") is Dictionary:
			prizes.append(last.get("prize"))
	last["done"] = done
	last["requested"] = n
	last["prizes"] = prizes
	if done > 1:
		last["msg"] = "%d giros de preview. Último: %s" % [done, str(last.get("msg", ""))]
	return last


static func _spin_via_api(api: Node, box_id: String) -> Dictionary:
	var result: Variant = null
	if api.has_method("open_box"):
		result = api.call("open_box", box_id)
	else:
		for method in API_METHODS:
			if method == "open_box":
				continue
			if api.has_method(method):
				result = api.call(method)
				break
	if result is Dictionary:
		var row: Dictionary = result
		if not row.has("ok"):
			row["ok"] = bool(row.get("success", true))
		row["preview"] = false
		return row
	if result is bool:
		return {"ok": bool(result), "preview": false, "msg": "Sorteio via API" if bool(result) else "A API recusou o giro."}
	return {"ok": false, "msg": "A API de Loteria devolveu um resultado inválido."}


static func _preview_spin(host: Node, box_id: String) -> Dictionary:
	var cost := Catalog.cost_of(box_id)
	var coin := Catalog.coin_of(box_id)
	if save_manager(host) != null and balance(host, box_id) < cost:
		return {"ok": false, "preview": true, "msg": "Saldo insuficiente para girar a caixa %s." % str(Catalog.box_by_id(box_id).get("nome", box_id))}
	var prize := roll_preview(box_id)
	prize["box"] = box_id
	return {
		"ok": true,
		"preview": true,
		"prize": prize,
		"cost": cost,
		"coin": coin,
		"msg": "Preview: %s TODO: falta API de pagamento/entrega e save.lot. Nada foi gravado." % str(prize.get("resumo", "prêmio")),
	}


static func roll_preview(box_id: String) -> Dictionary:
	var jackpot_roll := randf() * 100.0
	if jackpot_roll < float(Catalog.PREMIO_MAXIMO_PCT):
		return {
			"item": "jackpot",
			"qtd": 1,
			"raridade": "lendario",
			"cristais": Catalog.jackpot_cristais(box_id),
			"ouro": Catalog.jackpot_ouro(box_id),
			"resumo": "Jackpot %d cristais + %d ouro" % [Catalog.jackpot_cristais(box_id), Catalog.jackpot_ouro(box_id)],
		}
	# Sem catálogo de itens da loteria neste protótipo: o mapa manda o fallback.
	var stones := Catalog.fallback_stones(box_id)
	var mat_id := Catalog.fallback_material_id(box_id)
	var mat_qty := Catalog.fallback_material_qty(box_id)
	var plus := _roll_plus(box_id)
	var topo := randf() * 100.0 < float(Catalog.CHANCE_TOPO_PCT)
	return {
		"item": mat_id,
		"qtd": mat_qty,
		"pedras": stones,
		"plus": plus,
		"topo": topo,
		"raridade": str(Catalog.box_by_id(box_id).get("rarity", "comum")),
		"resumo": "Sem item na faixa: %d pedras + %d %s (tabela +%d)" % [
			stones, mat_qty, Catalog.item_label(mat_id), plus,
		],
	}


static func _roll_plus(box_id: String) -> int:
	var rows := Catalog.plus_rows(box_id)
	var total := Catalog.plus_weight_sum(box_id)
	if total <= 0.0 or rows.is_empty():
		return 0
	var roll := randf() * total
	var acc := 0.0
	for row in rows:
		if row is Dictionary:
			acc += float(row.get("pct", 0.0))
			if roll <= acc:
				return int(row.get("plus", 0))
	var last: Variant = rows.back()
	return int(last.get("plus", 0)) if last is Dictionary else 0
