extends Node
class_name ForgeManager
# ForgeSys (autoload) — melhoria de equipamentos com ouro + materiais.
# Regras v99 (data/materials.json):
#   Pedra +(N+1) para subir o item de +N para +(N+1)
#   PEDRA_CUSTO[N] unidades; ouro = ouro_upgrade da pedra
#   Fusão: PEDRA_FUSAO[N-1] pedras +N viram 1 pedra +(N+1)
# Compatibilidade: a chave histórica "pedra" equivale a Pedra +1.
# Faixas antigas ainda pedem Fragmento / Pérola / Selo a partir de +5 / +9.

signal forged(item: Dictionary, success: bool)
signal stones_fused(from_level: int, to_level: int)
signal gem_changed(item: Dictionary)

const MAX_FORGE := 12
const MAX_SOCKETS := 2
const PEDRA_CUSTO_FALLBACK: Array[int] = [2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
const PEDRA_FUSAO_FALLBACK: Array[int] = [10, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
const OURO_FALLBACK: Array[int] = [60, 120, 180, 240, 300, 360, 420, 480, 540, 600, 660, 720]

const MAT_NAMES := {
	"pedra": "Pedra +1",
	"pedra_1": "Pedra +1",
	"pedra_2": "Pedra +2",
	"pedra_3": "Pedra +3",
	"pedra_4": "Pedra +4",
	"pedra_5": "Pedra +5",
	"pedra_6": "Pedra +6",
	"pedra_7": "Pedra +7",
	"pedra_8": "Pedra +8",
	"pedra_9": "Pedra +9",
	"pedra_10": "Pedra +10",
	"pedra_11": "Pedra +11",
	"pedra_12": "Pedra +12",
	"frag": "Fragmento",
	"perola": "Pérola",
	"selo": "Selo",
	"broca": "Broca",
	"essencia": "Essência",
}

var _rules_loaded: bool = false
var _pedra_custo: Array[int] = []
var _pedra_fusao: Array[int] = []
var _ouro_upgrade: Array[int] = []


func _ready() -> void:
	_load_rules()


func _load_rules() -> void:
	_pedra_custo = PEDRA_CUSTO_FALLBACK.duplicate()
	_pedra_fusao = PEDRA_FUSAO_FALLBACK.duplicate()
	_ouro_upgrade = OURO_FALLBACK.duplicate()
	var mats: Dictionary = {}
	var gd := get_node_or_null("/root/GameData")
	if gd != null:
		var raw: Variant = gd.get("materials")
		if raw is Dictionary:
			mats = raw
	if mats.is_empty() and FileAccess.file_exists("res://data/materials.json"):
		var file := FileAccess.open("res://data/materials.json", FileAccess.READ)
		if file != null:
			var json := JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				mats = json.data
			file.close()
	if mats.has("PEDRA_CUSTO") and mats["PEDRA_CUSTO"] is Array:
		_pedra_custo.clear()
		for v in mats["PEDRA_CUSTO"]:
			_pedra_custo.append(maxi(1, int(v)))
	if mats.has("PEDRA_FUSAO") and mats["PEDRA_FUSAO"] is Array:
		_pedra_fusao.clear()
		for v in mats["PEDRA_FUSAO"]:
			_pedra_fusao.append(maxi(0, int(v)))
	if mats.has("pedras") and mats["pedras"] is Dictionary:
		var pedras: Dictionary = mats["pedras"]
		for i in range(1, 13):
			var key := "+%d" % i
			if pedras.has(key) and pedras[key] is Dictionary:
				var info: Dictionary = pedras[key]
				if i - 1 < _ouro_upgrade.size():
					_ouro_upgrade[i - 1] = maxi(1, int(info.get("ouro_upgrade", _ouro_upgrade[i - 1])))
				if i - 1 < _pedra_fusao.size() and info.has("fusao"):
					_pedra_fusao[i - 1] = maxi(0, int(info.get("fusao", _pedra_fusao[i - 1])))
	_rules_loaded = true


func _ensure_rules() -> void:
	if not _rules_loaded:
		_load_rules()


func stone_key(level: int) -> String:
	if level <= 1:
		return "pedra"
	return "pedra_%d" % clampi(level, 2, 12)


func stone_name(level: int) -> String:
	return str(MAT_NAMES.get(stone_key(level), "Pedra +%d" % level))


func required_stone_level(item: Dictionary) -> int:
	return clampi(int(item.get("forge", 0)) + 1, 1, MAX_FORGE)


func stones_needed(item: Dictionary) -> int:
	_ensure_rules()
	var cur := clampi(int(item.get("forge", 0)), 0, MAX_FORGE - 1)
	if cur < _pedra_custo.size():
		return _pedra_custo[cur]
	return 1


func fusion_ratio(from_level: int) -> int:
	_ensure_rules()
	if from_level < 1 or from_level >= MAX_FORGE:
		return 0
	var idx := from_level - 1
	if idx < _pedra_fusao.size():
		return _pedra_fusao[idx]
	return 3 if from_level > 1 else 10


func cost_for(item: Dictionary) -> int:
	_ensure_rules()
	var cur := int(item.get("forge", 0))
	if cur >= MAX_FORGE:
		return 0
	if cur >= 0 and cur < _ouro_upgrade.size():
		return _ouro_upgrade[cur]
	if cur >= 9:
		return 100 + cur * 45
	if cur >= 5:
		return 60 + cur * 35
	return 40 + cur * 25


func materials_for(item: Dictionary) -> Dictionary:
	var cur := int(item.get("forge", 0))
	var req: Dictionary = {}
	if cur >= MAX_FORGE:
		return req
	req[stone_key(cur + 1)] = stones_needed(item)
	if cur >= 9:
		req["perola"] = 1
		req["selo"] = 1
	elif cur >= 5:
		req["frag"] = 1
	return req


func chance_for(item: Dictionary) -> float:
	return maxf(0.25, 0.95 - int(item.get("forge", 0)) * 0.06)


func format_materials(req: Dictionary) -> String:
	var parts: Array[String] = []
	for k in req:
		parts.append("%dx %s" % [int(req[k]), str(MAT_NAMES.get(k, k))])
	return ", ".join(parts)


func _save() -> Node:
	return get_node_or_null("/root/SaveManager")


func _mats(save: Node) -> Dictionary:
	if save == null:
		return {}
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	return save.save_data["mat"]


func get_mat_count(key: String) -> int:
	var save := _save()
	if save == null:
		return 0
	var mats := _mats(save)
	if key == "pedra" or key == "pedra_1":
		# "pedra" é a chave histórica e continua sendo a fonte da verdade.
		if mats.has("pedra"):
			return maxi(0, int(mats.get("pedra", 0)))
		return maxi(0, int(mats.get("pedra_1", 0)))
	return int(mats.get(key, 0))


func get_stone_count(level: int) -> int:
	return get_mat_count(stone_key(level))


func _set_mat_count(mats: Dictionary, key: String, value: int) -> void:
	var v := maxi(0, value)
	if key == "pedra" or key == "pedra_1":
		mats["pedra"] = v
		mats["pedra_1"] = v
	else:
		mats[key] = v


func _consume_mat(mats: Dictionary, key: String, amount: int) -> bool:
	var have := get_mat_count(key)
	if have < amount:
		return false
	_set_mat_count(mats, key, have - amount)
	return true


func has_materials(item: Dictionary) -> bool:
	var req := materials_for(item)
	for k in req:
		if get_mat_count(str(k)) < int(req[k]):
			return false
	return true


func can_forge(item: Dictionary) -> Dictionary:
	if str(item.get("slot", "")) == "":
		return {"ok": false, "msg": "Só equipamentos podem ser forjados"}
	var current := int(item.get("forge", 0))
	if current >= MAX_FORGE:
		return {"ok": false, "msg": "Máximo +12 atingido"}
	var save := _save()
	if save == null:
		return {"ok": false, "msg": "Sem save"}
	var cost := cost_for(item)
	if int(save.save_data.get("ouro", 0)) < cost:
		return {"ok": false, "msg": "Ouro insuficiente (%d)" % cost}
	var req := materials_for(item)
	if not has_materials(item):
		return {"ok": false, "msg": "Material insuficiente: precisa de %s" % format_materials(req)}
	return {"ok": true, "msg": "Pronto para forjar"}


func preview_forge(item: Dictionary) -> Dictionary:
	var current := int(item.get("forge", 0))
	var req := materials_for(item)
	var stone_lv := required_stone_level(item)
	return {
		"nivel_atual": current,
		"proximo_nivel": mini(current + 1, MAX_FORGE),
		"maximo": current >= MAX_FORGE,
		"ouro": cost_for(item),
		"materiais": req,
		"materiais_txt": format_materials(req),
		"pedra_nivel": stone_lv,
		"pedra_nome": stone_name(stone_lv),
		"pedra_qtd": stones_needed(item) if current < MAX_FORGE else 0,
		"pedra_possui": get_stone_count(stone_lv),
		"chance": chance_for(item),
		"pode": bool(can_forge(item).get("ok", false)),
		"motivo": str(can_forge(item).get("msg", "")),
	}


func forge(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if not (item is Dictionary) or str(item.get("slot", "")) == "":
		return {"success": false, "msg": "Só equipamentos podem ser forjados"}
	var current := int(item.get("forge", 0))
	if current >= MAX_FORGE:
		return {"success": false, "msg": "Máximo +12 atingido"}
	var cost := cost_for(item)
	if int(save.save_data.get("ouro", 0)) < cost:
		return {"success": false, "msg": "Ouro insuficiente (%d)" % cost}
	var req := materials_for(item)
	var mats := _mats(save)
	for k in req:
		if get_mat_count(str(k)) < int(req[k]):
			return {"success": false, "msg": "Material insuficiente: precisa de %s" % format_materials(req)}
	save.save_data.ouro = int(save.save_data.get("ouro", 0)) - cost
	for k in req:
		_consume_mat(mats, str(k), int(req[k]))
	var chance := chance_for(item)
	if randf() < chance:
		item["forge"] = current + 1
		if item.has("stats") and item.stats is Dictionary:
			for k in item.stats:
				var old_v := int(item.stats[k])
				if old_v > 0:
					item.stats[k] = maxi(old_v + 1, int(roundf(old_v * 1.12)))
		if save.has_method("add_stat"):
			save.add_stat("forges_total", 1)
		save.store()
		forged.emit(item, true)
		var ach := get_node_or_null("/root/Achievements")
		if ach and ach.has_method("check_all"):
			ach.check_all()
		_notify_inventory()
		return {"success": true, "msg": "Sucesso! %s +%d" % [item.get("nome", "Item"), int(item.forge)]}
	save.store()
	forged.emit(item, false)
	_notify_inventory()
	return {"success": false, "msg": "Falhou! Ouro e materiais perdidos"}


func can_fuse(from_level: int) -> Dictionary:
	var ratio := fusion_ratio(from_level)
	if ratio <= 0:
		return {"ok": false, "msg": "Pedra +%d não pode ser fundida" % from_level}
	var have := get_stone_count(from_level)
	if have < ratio:
		return {"ok": false, "msg": "Precisa de %d× %s (possui %d)" % [ratio, stone_name(from_level), have]}
	return {"ok": true, "msg": "Pronto para fundir"}


func fuse_stones(from_level: int) -> Dictionary:
	var check := can_fuse(from_level)
	if not bool(check.get("ok", false)):
		return {"success": false, "msg": str(check.get("msg", "Fusão indisponível"))}
	var save := _save()
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var mats := _mats(save)
	var ratio := fusion_ratio(from_level)
	if not _consume_mat(mats, stone_key(from_level), ratio):
		return {"success": false, "msg": "Pedras insuficientes"}
	var dest_key := stone_key(from_level + 1)
	_set_mat_count(mats, dest_key, get_mat_count(dest_key) + 1)
	save.store()
	stones_fused.emit(from_level, from_level + 1)
	_notify_inventory()
	return {
		"success": true,
		"msg": "Fundiu %d× %s em 1× %s" % [ratio, stone_name(from_level), stone_name(from_level + 1)],
	}


func forge_spiritual(item_index: int, attribute: String) -> Dictionary:
	if not has_node("/root/SaveManager"):
		return {"success": false, "msg": "Sem save"}
	var save = get_node("/root/SaveManager")
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	var key = "esp_" + attribute
	var current = int(item.get(key, 0))
	if current >= 10:
		return {"success": false, "msg": "Máximo atingido"}
	var cost = 50 + current * 30
	var mats = save.save_data.get("mat", {})
	if int(mats.get("essencia", 0)) < 1:
		return {"success": false, "msg": "Essência insuficiente"}
	if int(save.save_data.get("ouro", 0)) < cost:
		return {"success": false, "msg": "Ouro insuficiente"}
	save.save_data.ouro = int(save.save_data.get("ouro", 0)) - cost
	mats["essencia"] = int(mats.get("essencia", 0)) - 1
	item[key] = current + 1
	save.store()
	return {"success": true, "msg": "%s espiritual +1" % attribute.capitalize()}


func open_socket(item_index: int) -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if str(item.get("slot", "")) == "":
		return {"success": false, "msg": "Só equipamentos têm soquete"}
	var sockets = int(item.get("sockets", 0))
	if sockets >= MAX_SOCKETS:
		return {"success": false, "msg": "Máximo de soquetes (2)"}
	var mats := _mats(save)
	if int(mats.get("broca", 0)) < 1:
		return {"success": false, "msg": "Broca Estelar insuficiente"}
	mats["broca"] = int(mats.get("broca", 0)) - 1
	item["sockets"] = sockets + 1
	if not (item.get("gems", null) is Array):
		item["gems"] = []
	save.store()
	_notify_inventory()
	return {"success": true, "msg": "Soquete aberto!"}


func _gem_bag(save: Node) -> Dictionary:
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	return save.save_data["gem"]


func gem_count(gem_id: String) -> int:
	var save := _save()
	if save == null:
		return 0
	return int(_gem_bag(save).get(gem_id, 0))


func insert_gem(item_index: int, gem_id: String) -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if str(item.get("slot", "")) == "":
		return {"success": false, "msg": "Só equipamentos recebem gema"}
	var sockets = int(item.get("sockets", 0))
	if not (item.get("gems", null) is Array):
		item["gems"] = []
	var gems: Array = item["gems"]
	if gems.size() >= sockets:
		return {"success": false, "msg": "Sem soquete livre"}
	var bag := _gem_bag(save)
	if int(bag.get(gem_id, 0)) < 1:
		return {"success": false, "msg": "Gema indisponível no inventário"}
	bag[gem_id] = int(bag.get(gem_id, 0)) - 1
	gems.append(gem_id)
	item["gems"] = gems
	save.store()
	gem_changed.emit(item)
	_notify_inventory()
	var gname := gem_id
	var gd := get_node_or_null("/root/GameData")
	if gd != null and gd.get("gems") is Dictionary and (gd.gems as Dictionary).has(gem_id):
		gname = str(((gd.gems as Dictionary)[gem_id] as Dictionary).get("nome", gem_id))
	return {"success": true, "msg": "%s encaixada!" % gname}


func remove_gem(item_index: int, socket_index: int = 0) -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if not (item.get("gems", null) is Array):
		return {"success": false, "msg": "Nenhuma gema engastada"}
	var gems: Array = item["gems"]
	if socket_index < 0 or socket_index >= gems.size():
		return {"success": false, "msg": "Soquete vazio"}
	var gem_id := str(gems[socket_index])
	gems.remove_at(socket_index)
	item["gems"] = gems
	var bag := _gem_bag(save)
	bag[gem_id] = int(bag.get(gem_id, 0)) + 1
	save.store()
	gem_changed.emit(item)
	_notify_inventory()
	return {"success": true, "msg": "Gema removida e devolvida à mochila"}


func upgrade_quality(item_index: int) -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	var qual = int(item.get("qualidade", 0))
	if qual >= 5:
		return {"success": false, "msg": "Qualidade máxima"}
	var mats = save.save_data.get("mat", {})
	if int(mats.get("frag", 0)) < 2:
		return {"success": false, "msg": "Fragmentos insuficientes"}
	mats["frag"] = int(mats.get("frag", 0)) - 2
	item["qualidade"] = qual + 1
	save.store()
	return {"success": true, "msg": "Qualidade aumentada!"}


func _notify_inventory() -> void:
	var inv_sys := get_node_or_null("/root/InventorySys")
	if inv_sys != null and inv_sys.has_signal("inventory_changed"):
		inv_sys.inventory_changed.emit()
