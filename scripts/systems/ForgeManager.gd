extends Node
class_name ForgeManager
# ForgeSys (autoload) — melhoria de equipamentos com ouro + materiais.
#   +0..+4:  1 pedra                    + 40 + nivel*25 ouro
#   +5..+8:  2 pedra + 1 frag           + 60 + nivel*35 ouro
#   +9..+11: 1 perola + 1 selo          + 100 + nivel*45 ouro

signal forged(item: Dictionary, success: bool)

const MAT_NAMES := {
	"pedra": "Pedra +1",
	"frag": "Fragmento",
	"perola": "Pérola",
	"selo": "Selo",
	"broca": "Broca",
	"essencia": "Essência",
}


func cost_for(item: Dictionary) -> int:
	var cur := int(item.get("forge", 0))
	if cur >= 9:
		return 100 + cur * 45
	if cur >= 5:
		return 60 + cur * 35
	return 40 + cur * 25


func materials_for(item: Dictionary) -> Dictionary:
	var cur := int(item.get("forge", 0))
	if cur >= 9:
		return {"perola": 1, "selo": 1}
	if cur >= 5:
		return {"pedra": 2, "frag": 1}
	return {"pedra": 1}


func chance_for(item: Dictionary) -> float:
	return maxf(0.25, 0.95 - int(item.get("forge", 0)) * 0.06)


func format_materials(req: Dictionary) -> String:
	var parts: Array[String] = []
	for k in req:
		parts.append("%dx %s" % [int(req[k]), str(MAT_NAMES.get(k, k))])
	return ", ".join(parts)


func has_materials(item: Dictionary) -> bool:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return false
	var mats: Dictionary = save.save_data.get("mat", {})
	var req := materials_for(item)
	for k in req:
		if int(mats.get(k, 0)) < int(req[k]):
			return false
	return true


func forge(item_index: int) -> Dictionary:
	if not has_node("/root/SaveManager"):
		return {"success": false, "msg": "Sem save"}
	var save = get_node("/root/SaveManager")
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	if not (item is Dictionary) or str(item.get("slot", "")) == "":
		return {"success": false, "msg": "Só equipamentos podem ser forjados"}
	var current := int(item.get("forge", 0))
	if current >= 12:
		return {"success": false, "msg": "Máximo +12 atingido"}
	var cost := cost_for(item)
	if int(save.save_data.get("ouro", 0)) < cost:
		return {"success": false, "msg": "Ouro insuficiente (%d)" % cost}
	var req := materials_for(item)
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	var mats: Dictionary = save.save_data["mat"]
	for k in req:
		if int(mats.get(k, 0)) < int(req[k]):
			return {"success": false, "msg": "Material insuficiente: precisa de %s" % format_materials(req)}
	# Consome ouro e materiais
	save.save_data.ouro -= cost
	for k in req:
		mats[k] = int(mats.get(k, 0)) - int(req[k])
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
		return {"success": true, "msg": "Sucesso! %s +%d" % [item.get("nome", "Item"), int(item.forge)]}
	else:
		save.store()
		forged.emit(item, false)
		return {"success": false, "msg": "Falhou! Ouro e materiais perdidos"}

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
	var sockets = int(item.get("sockets", 0))
	if sockets >= 2:
		return {"success": false, "msg": "Máximo de soquetes (2)"}
	var mats = save.save_data.get("mat", {})
	if int(mats.get("broca", 0)) < 1:
		return {"success": false, "msg": "Broca Estelar insuficiente"}
	mats["broca"] = int(mats.get("broca", 0)) - 1
	item["sockets"] = sockets + 1
	save.store()
	return {"success": true, "msg": "Soquete aberto!"}

func insert_gem(item_index: int, gem_id: String) -> Dictionary:
	var save = get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false, "msg": "Sem save"}
	var inv = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"success": false, "msg": "Item inválido"}
	var item = inv[item_index]
	var sockets = int(item.get("sockets", 0))
	var gems = item.get("gems", [])
	if gems.size() >= sockets:
		return {"success": false, "msg": "Sem soquete livre"}
	gems.append(gem_id)
	item["gems"] = gems
	save.store()
	return {"success": true, "msg": "Gema encaixada!"}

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
