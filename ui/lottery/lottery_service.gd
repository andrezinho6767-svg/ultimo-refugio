extends RefCounted
## Ponte visual com LoteriaManager. Não reescreve o manager e não altera sistemas.
## Lê saldo no EconomyManager (get_balance) só para o painel; o giro chama girar().

const Catalog := preload("res://ui/lottery/lottery_catalog.gd")
const Preview := preload("res://ui/lottery/lottery_preview.gd")
const MANAGER_PATH := "res://scripts/systems/LoteriaManager.gd"

static var last_load_error: String = ""
static var _cached: Node = null


static func reset_cache() -> void:
	_cached = null
	last_load_error = ""


static func manager() -> Node:
	if _cached != null and is_instance_valid(_cached):
		return _cached
	last_load_error = ""
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("LoteriaManager")
		if existing != null and existing.has_method("girar"):
			_cached = existing
			return existing
	if not ResourceLoader.exists(MANAGER_PATH):
		last_load_error = "LoteriaManager.gd não está nesta branch."
		return null
	var script: Variant = load(MANAGER_PATH)
	if script == null or not (script is GDScript):
		last_load_error = "LoteriaManager.gd não carregou. Pedido ao time de sistemas: corrigir o parse."
		return null
	var gd := script as GDScript
	if not gd.can_instantiate():
		last_load_error = "LoteriaManager.gd não instancia. Pedido ao time de sistemas: corrigir o parse."
		return null
	if not gd.has_method("obter") and not _script_has_obter(gd):
		# class_name static funcs live on the script resource
		pass
	var mgr: Variant = null
	if gd.has_method("obter"):
		mgr = gd.call("obter")
	if mgr == null:
		last_load_error = "LoteriaManager.obter() indisponível."
		return null
	if mgr is Node:
		_cached = mgr as Node
		_ensure_in_tree(_cached)
		return _cached
	last_load_error = "LoteriaManager.obter() não devolveu um Node."
	return null


static func manager_ready() -> bool:
	return manager() != null


static func manager_mode() -> String:
	return "real" if manager_ready() else "preview"


static func status_kind(host: Node, box_id: String) -> String:
	var bal := balance(host, box_id)
	var cost := cost_of(box_id)
	if bal < cost:
		return "faltam_cristais"
	if not manager_ready():
		return "preview"
	return "pronto"


static func save_manager(host: Node) -> Node:
	if host == null:
		return null
	return host.get_node_or_null("/root/SaveManager")


static func economy(host: Node) -> Node:
	if host == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			return tree.root.get_node_or_null("EconomyManager")
		return null
	return host.get_node_or_null("/root/EconomyManager")


static func balance(host: Node, _box_id: String = "comum") -> int:
	var eco := economy(host)
	if eco != null and eco.has_method("get_balance"):
		return int(eco.get_balance("cristais"))
	var sm := save_manager(host)
	if sm == null:
		return 0
	var sd: Variant = sm.get("save_data")
	if sd is Dictionary:
		return int((sd as Dictionary).get("cristais", 0))
	return 0


static func cost_of(box_id: String) -> int:
	var mgr := manager()
	if mgr != null and mgr.has_method("preco"):
		var p := int(mgr.call("preco", box_id))
		if p > 0:
			return p
	return Catalog.cost_of(box_id)


static func max_spins(host: Node, box_id: String) -> int:
	var cost := cost_of(box_id)
	if cost <= 0:
		return 0
	return int(balance(host, box_id) / cost)


static func can_spin(host: Node, box_id: String) -> Dictionary:
	var mgr := manager()
	if mgr != null and mgr.has_method("pode_girar"):
		var check: Variant = mgr.call("pode_girar", box_id)
		if check is Dictionary:
			return check
	var cost := cost_of(box_id)
	var bal := balance(host, box_id)
	if bal < cost:
		return {"ok": false, "motivo": "faltam_cristais", "necessario": cost, "atual": bal}
	return {"ok": true, "preco": cost}


static func lot_stock(host: Node) -> Array:
	var saved := _save_lot(host)
	if manager_ready():
		return saved
	var preview := Preview.stock()
	if not preview.is_empty():
		return preview
	return saved


static func spin_once(host: Node, box_id: String) -> Dictionary:
	var mgr := manager()
	if mgr == null:
		var preview := Preview.spin(host, box_id, balance(host, box_id))
		return normalize_result(host, box_id, preview)
	if not mgr.has_method("girar"):
		return {"ok": false, "preview": false, "msg": "LoteriaManager sem método girar()."}
	var before := balance(host, box_id)
	var raw: Variant = mgr.call("girar", box_id)
	var result := normalize_result(host, box_id, raw)
	result["saldo_antes"] = before
	result["saldo_depois"] = balance(host, box_id)
	result["estoque"] = lot_stock(host).size()
	return result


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
		last["msg"] = "%d giros. Último: %s" % [done, str(last.get("msg", ""))]
	elif done == 0 and str(last.get("msg", "")) == "":
		last["msg"] = "Nenhum giro concluído."
	return last


static func normalize_result(host: Node, box_id: String, raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "preview": false, "msg": "LoteriaManager devolveu um resultado inválido."}
	var row: Dictionary = (raw as Dictionary).duplicate(true)
	var ok := bool(row.get("ok", false))
	row["preview"] = bool(row.get("preview", false))
	row["caixa"] = str(row.get("caixa", box_id))
	if not ok:
		row["msg"] = _fail_message(host, box_id, row)
		return row
	var prize := _prize_from_result(box_id, row)
	row["prize"] = prize
	row["msg"] = str(prize.get("resumo", "Giro concluído."))
	return row


static func _fail_message(host: Node, box_id: String, row: Dictionary) -> String:
	var motivo := str(row.get("motivo", ""))
	if motivo == "faltam_cristais":
		var need := int(row.get("necessario", cost_of(box_id)))
		var reported := int(row.get("atual", 0))
		var real := balance(host, box_id)
		if real >= need and reported < need:
			return "LoteriaManager leu %d cristais, mas o EconomyManager tem %d. Pedido ao time de sistemas: usar get_balance/spend/add." % [reported, real]
		return "Faltam cristais: precisa %d, saldo %d." % [need, real]
	if motivo == "caixa_invalida":
		return "Caixa inválida."
	if motivo == "sem_economia":
		return "LoteriaManager não encontrou EconomyManager. Pedido ao time de sistemas: ler get_balance/spend/add."
	if str(row.get("msg", "")) != "":
		return str(row.get("msg"))
	return "O giro foi recusado (%s)." % (motivo if motivo != "" else "sem motivo")


static func _prize_from_result(box_id: String, row: Dictionary) -> Dictionary:
	var tipo := str(row.get("tipo", ""))
	if tipo == "jackpot":
		var cristais := int(row.get("cristais", Catalog.jackpot_cristais(box_id)))
		var ouro := int(row.get("ouro", Catalog.jackpot_ouro(box_id)))
		return {
			"item": "jackpot",
			"qtd": 1,
			"raridade": "lendario",
			"cristais": cristais,
			"ouro": ouro,
			"caixa": box_id,
			"resumo": "Jackpot %d cristais + %d ouro" % [cristais, ouro],
		}
	var item: Dictionary = {}
	if row.get("item") is Dictionary:
		item = row.get("item")
	var plus := int(item.get("plus", row.get("plus", 0)))
	var raridade := str(item.get("raridade", Catalog.box_by_id(box_id).get("rarity", "comum")))
	if str(item.get("tipo", "")) == "materiais":
		var mat_id := Catalog.fallback_material_id(box_id)
		var mat_qty := int(item.get("materiais", Catalog.fallback_material_qty(box_id)))
		var stones := int(item.get("pedras", Catalog.fallback_stones(box_id)))
		return {
			"item": mat_id,
			"qtd": mat_qty,
			"pedras": stones,
			"plus": plus,
			"raridade": raridade,
			"caixa": box_id,
			"resumo": "Sem item na faixa: %d pedras + %d %s" % [stones, mat_qty, Catalog.item_label(mat_id)],
		}
	var slot := str(item.get("slot", "item"))
	var nome := str(item.get("nome", "%s +%d" % [slot.capitalize(), plus]))
	return {
		"item": slot if slot != "" else "item_mais",
		"slot": slot,
		"qtd": 1,
		"plus": plus,
		"raridade": raridade,
		"nome": nome,
		"caixa": box_id,
		"id": str(item.get("id", "")),
		"resumo": nome,
	}


static func _ensure_in_tree(mgr: Node) -> void:
	if mgr == null or mgr.is_inside_tree():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if tree.root.get_node_or_null("LoteriaManager") == null:
		mgr.name = "LoteriaManager"
		tree.root.add_child.call_deferred(mgr)


static func _save_lot(host: Node) -> Array:
	var sm := save_manager(host)
	if sm == null:
		return []
	var sd: Variant = sm.get("save_data")
	if not (sd is Dictionary):
		return []
	var lot: Variant = (sd as Dictionary).get("lot", [])
	return lot if lot is Array else []


static func economy_api_ok(host: Node) -> bool:
	var eco := economy(host)
	if eco == null:
		return false
	return eco.has_method("get_balance") and eco.has_method("spend") and eco.has_method("add")


static func _script_has_obter(gd: GDScript) -> bool:
	return gd != null and gd.has_method("obter")
