extends RefCounted
class_name ItemUpgradePay
# Pagamento atômico compartilhado pelos managers de item v99.
# Moedas do EconomyManager (ouro, jade, frag, essencia, frag_maior, ...)
# passam por can_afford/spend_many. Materiais de save.mat (selo, perola)
# saem do inventário. Sem autoload, cai no save legado.

const CURRENCY_FALLBACK := {
	"ouro": "ouro", "gold": "ouro", "jade": "jade",
	"cristais": "cristais", "cristal": "cristais",
	"frag": "frag", "essencia": "essencia", "pb": "pb",
	"esp": "pontos_espirituais", "pontos_espirituais": "pontos_espirituais",
	"frag_menor": "frag_menor", "frag_medio": "frag_medio", "frag_maior": "frag_maior",
}


static func tree() -> SceneTree:
	var loop := Engine.get_main_loop()
	return loop as SceneTree if loop is SceneTree else null


static func save_node() -> Node:
	var t := tree()
	if t == null or t.root == null:
		return null
	return t.root.get_node_or_null("SaveManager")


static func economy() -> Node:
	var t := tree()
	if t == null or t.root == null:
		return null
	return t.root.get_node_or_null("EconomyManager")


static func inventory() -> Node:
	var t := tree()
	if t == null or t.root == null:
		return null
	return t.root.get_node_or_null("InventorySys")


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func currency_id(raw: String) -> String:
	var eco := economy()
	if eco != null and eco.has_method("canonical_id") and eco.has_method("currency_def"):
		var cid := str(eco.canonical_id(raw))
		if cid != "" and not eco.currency_def(cid).is_empty():
			return cid
		return ""
	return str(CURRENCY_FALLBACK.get(raw, ""))


static func split(custos: Dictionary) -> Dictionary:
	var currencies: Dictionary = {}
	var materials: Dictionary = {}
	for k in custos:
		var need := int(custos[k])
		if need <= 0:
			continue
		var key := str(k)
		var cid := currency_id(key)
		if cid != "":
			currencies[cid] = int(currencies.get(cid, 0)) + need
		else:
			materials[key] = int(materials.get(key, 0)) + need
	return {"currencies": currencies, "materials": materials}


static func mat_count(mat_id: String) -> int:
	var save := save_node()
	if save == null:
		return 0
	_ensure_mat(save)
	return maxi(0, int(save.save_data["mat"].get(mat_id, 0)))


static func currency_balance(cid: String) -> int:
	var eco := economy()
	if eco != null and eco.has_method("get_balance"):
		return int(eco.get_balance(cid))
	var save := save_node()
	if save == null:
		return 0
	match cid:
		"ouro":
			return maxi(0, int(save.save_data.get("ouro", 0)))
		"jade", "cristais", "pb":
			return maxi(0, int(save.save_data.get(cid, 0)))
		"pontos_espirituais":
			return maxi(0, int(save.save_data.get("esp", 0)))
		_:
			return mat_count(cid)


static func missing(custos: Dictionary) -> Dictionary:
	var faltando: Dictionary = {}
	var split_c := split(custos)
	var currencies: Dictionary = split_c["currencies"]
	var materials: Dictionary = split_c["materials"]
	for cid in currencies:
		var need := int(currencies[cid])
		var have := currency_balance(str(cid))
		if have < need:
			faltando[str(cid)] = need - have
	for mid in materials:
		var need_m := int(materials[mid])
		var have_m := mat_count(str(mid))
		if have_m < need_m:
			faltando[str(mid)] = need_m - have_m
	return faltando


static func can_pay(custos: Dictionary) -> bool:
	return missing(custos).is_empty()


static func pay(custos: Dictionary, motivo: String) -> bool:
	if not can_pay(custos):
		return false
	var save := save_node()
	if save == null:
		return false
	_ensure_mat(save)
	var split_c := split(custos)
	var currencies: Dictionary = split_c["currencies"]
	var materials: Dictionary = split_c["materials"]
	if not currencies.is_empty():
		var eco := economy()
		if eco != null and eco.has_method("spend_many"):
			var res: Dictionary = eco.spend_many(currencies, motivo)
			if not bool(res.get("ok", false)):
				return false
		else:
			if not _legacy_spend_currencies(save, currencies):
				return false
	for mid in materials:
		_add_mat(save, str(mid), -int(materials[mid]))
	_persist(save)
	return true


static func refund(custos: Dictionary, motivo: String) -> void:
	var save := save_node()
	if save == null:
		return
	_ensure_mat(save)
	var split_c := split(custos)
	var currencies: Dictionary = split_c["currencies"]
	var materials: Dictionary = split_c["materials"]
	if not currencies.is_empty():
		var eco := economy()
		if eco != null and eco.has_method("add_many"):
			eco.add_many(currencies, motivo)
		else:
			_legacy_add_currencies(save, currencies)
	for mid in materials:
		_add_mat(save, str(mid), int(materials[mid]))
	_persist(save)


static func item_at(item_index: int) -> Dictionary:
	var save := save_node()
	if save == null:
		return {}
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {}
	var item: Variant = inv[item_index]
	return item if item is Dictionary else {}


static func write_item(item_index: int, item: Dictionary) -> void:
	var save := save_node()
	if save == null:
		return
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return
	inv[item_index] = item
	save.save_data["inv"] = inv
	_persist(save)


static func equipped() -> Dictionary:
	var save := save_node()
	if save == null:
		return {}
	var eq: Variant = save.save_data.get("eq", {})
	if eq is Dictionary and not (eq as Dictionary).is_empty():
		return eq
	var legado: Variant = save.save_data.get("equip", {})
	return legado if legado is Dictionary else {}


static func is_equipment(item: Variant) -> bool:
	return item is Dictionary and str(item.get("slot", "")).strip_edges() != ""


static func _ensure_mat(save: Node) -> void:
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []


static func _add_mat(save: Node, mat_id: String, delta: int) -> void:
	var mats: Dictionary = save.save_data["mat"]
	mats[mat_id] = maxi(0, int(mats.get(mat_id, 0)) + delta)
	save.save_data["mat"] = mats


static func _legacy_spend_currencies(save: Node, currencies: Dictionary) -> bool:
	for cid in currencies:
		var need := int(currencies[cid])
		if currency_balance(str(cid)) < need:
			return false
	for cid in currencies:
		var need := int(currencies[cid])
		match str(cid):
			"ouro":
				save.save_data["ouro"] = maxi(0, int(save.save_data.get("ouro", 0)) - need)
			"jade", "cristais", "pb":
				save.save_data[str(cid)] = maxi(0, int(save.save_data.get(str(cid), 0)) - need)
				_add_mat(save, str(cid), -need)
			"pontos_espirituais":
				save.save_data["esp"] = maxi(0, int(save.save_data.get("esp", 0)) - need)
			_:
				_add_mat(save, str(cid), -need)
	return true


static func _legacy_add_currencies(save: Node, currencies: Dictionary) -> void:
	for cid in currencies:
		var amt := int(currencies[cid])
		match str(cid):
			"ouro":
				save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) + amt
			"jade", "cristais", "pb":
				save.save_data[str(cid)] = int(save.save_data.get(str(cid), 0)) + amt
				_add_mat(save, str(cid), amt)
			"pontos_espirituais":
				save.save_data["esp"] = int(save.save_data.get("esp", 0)) + amt
			_:
				_add_mat(save, str(cid), amt)


static func _persist(save: Node) -> void:
	if save != null and save.has_method("store"):
		save.store()
	var inv := inventory()
	if inv != null and inv.has_signal("inventory_changed"):
		inv.inventory_changed.emit()
