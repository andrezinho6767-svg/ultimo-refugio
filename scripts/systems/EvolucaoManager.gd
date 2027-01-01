extends Node
class_name EvolucaoManager
# Evolução de raridade v99 — Divino → Celestial → Ancestral → Primordial.
# Sem autoload: EvolucaoManager.obter(). Registro futuro:
#   EvolucaoManager="*res://scripts/systems/EvolucaoManager.gd"
#
# Persistência no dicionário do item:
#   raridade, raridade_nivel, mult_evo, evoluido.
# Transcendente / evoluido=true migram para Celestial (nível 8, mult 2.70).
# Não altera EvolutionSystem.gd nem SaveManager. SaveManager ainda prende
# forge em 12; o plus efetivo lê forge, plus e compose.

signal sucesso(item: Dictionary, raridade: String, resultado: Dictionary)
signal falha(motivo: String, msg: String, resultado: Dictionary)
signal sem_recurso(custos: Dictionary, faltando: Dictionary)

const Pay := preload("res://scripts/systems/ItemUpgradePay.gd")
const DATA_PATH := "res://data/evolucao.json"

static var _instancia = null

var data: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _seed_fixo: int = -1
var _chance_override: float = -1.0


static func obter():
	var t := Pay.tree()
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("EvolucaoManager")
		if n != null and n.get_script() == load("res://scripts/systems/EvolucaoManager.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/EvolucaoManager.gd").new()
		_instancia.load_data()
	return _instancia


func _init() -> void:
	_rng.randomize()
	load_data()


func load_data() -> void:
	data = Pay.read_json(DATA_PATH)
	if data.is_empty():
		push_warning("EvolucaoManager: %s ausente; usando fallback" % DATA_PATH)


func set_rng_seed(semente: int) -> void:
	_seed_fixo = semente
	_rng.seed = semente


func clear_rng_seed() -> void:
	_seed_fixo = -1
	_rng.randomize()


func set_chance_override(chance: float) -> void:
	_chance_override = chance


func clear_chance_override() -> void:
	_chance_override = -1.0


func raridade_max() -> int:
	return 8


func plus_de(item: Dictionary) -> int:
	var forge := int(item.get("forge", 0))
	var plus := int(item.get("plus", 0))
	var compose := int(item.get("compose", 0))
	return maxi(forge, maxi(plus, compose))


func _alias_raridade(raw: String) -> String:
	var r := raw.strip_edges().to_lower()
	r = r.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o").replace("ú", "u")
	match r:
		"transcendente", "evoluido", "evoluído":
			return "celestial"
		"comum", "common", "normal":
			return "comum"
		"refinado", "incomum", "uncommon":
			return "refinado"
		"unico", "único", "raro", "rare":
			return "unico"
		"elite":
			return "elite"
		"super", "epico", "epic":
			return "super"
		"divino", "lendario", "legendary", "mitico", "mythic":
			return "divino"
		"celestial":
			return "celestial"
		"ancestral":
			return "ancestral"
		"primordial":
			return "primordial"
		_:
			return r


func r_base_de(item: Dictionary) -> int:
	# Raridade de drop 0..5. Evolução fica em evo 0..3.
	if item.has("r"):
		return clampi(int(item.get("r", 0)), 0, 5)
	var id := _alias_raridade(str(item.get("raridade", "comum")))
	match id:
		"refinado":
			return 1
		"unico":
			return 2
		"elite":
			return 3
		"super":
			return 4
		"divino", "celestial", "ancestral", "primordial":
			return 5
		_:
			return 0


func evo_de(item: Dictionary) -> int:
	if item.has("evo"):
		return clampi(int(item.get("evo", 0)), 0, 3)
	var id := _alias_raridade(str(item.get("raridade", "")))
	match id:
		"celestial":
			return 1
		"ancestral":
			return 2
		"primordial":
			return 3
		_:
			if bool(item.get("evoluido", false)):
				return 1
			return 0


func nivel_de(item: Dictionary) -> int:
	# r efetivo 0..8 = raridade base + evo, limitado a 8.
	return clampi(r_base_de(item) + evo_de(item), 0, 8) if r_base_de(item) >= 5 else r_base_de(item)


func id_de_nivel(nivel: int) -> String:
	var row: Variant = data.get("raridades", {}).get(str(nivel), {})
	if row is Dictionary:
		return str(row.get("id", "comum"))
	return "comum"


func nome_de_nivel(nivel: int) -> String:
	var row: Variant = data.get("raridades", {}).get(str(nivel), {})
	if row is Dictionary:
		return str(row.get("nome", id_de_nivel(nivel)))
	return "Comum"


func mult_evo_de(item: Dictionary) -> float:
	var tabela: Variant = data.get("mult_evo", [1, 1.35, 1.8, 2.5])
	var evo := evo_de(item)
	if tabela is Array and evo < (tabela as Array).size():
		return float(tabela[evo])
	return 1.0


func mult_raridade_de(item: Dictionary) -> float:
	var r := r_base_de(item)
	var row: Variant = data.get("raridades", {}).get(str(r), {})
	if row is Dictionary and (row.get("mult") is float or row.get("mult") is int):
		return float(row.get("mult", 1.0))
	return 1.0


func normalize(item: Dictionary) -> Dictionary:
	var raw := str(item.get("raridade", "")).to_lower()
	if raw == "transcendente" or (bool(item.get("evoluido", false)) and evo_de(item) == 0 and r_base_de(item) >= 5):
		item["evo"] = maxi(evo_de(item), 1)
	var r := r_base_de(item)
	var evo := evo_de(item)
	item["r"] = r
	item["evo"] = evo
	var efetivo := r + evo if r >= 5 else r
	item["raridade_nivel"] = efetivo
	item["raridade"] = id_de_nivel(efetivo)
	item["mult_evo"] = mult_evo_de(item)
	item["mult_raridade"] = mult_raridade_de(item)
	if evo > 0:
		item["evoluido"] = true
	return item


func passo_proximo(item: Dictionary) -> Dictionary:
	if r_base_de(item) < 5:
		return {}
	var evo := evo_de(item)
	if evo >= 3:
		return {}
	var tabela: Variant = data.get("EVO", [])
	if tabela is Array and evo + 1 < (tabela as Array).size():
		var row: Variant = tabela[evo + 1]
		return row if row is Dictionary else {}
	return {}


func custo_proximo(item: Dictionary) -> Dictionary:
	var passo := passo_proximo(item)
	if passo.is_empty():
		return {}
	var custos := {}
	var ess := int(passo.get("ess", passo.get("essencia", 0)))
	if ess > 0:
		custos["essencia"] = ess
	return custos


func chance_proximo(_item: Dictionary) -> float:
	if _chance_override >= 0.0:
		return clampf(_chance_override, 0.0, 1.0)
	return clampf(float(data.get("chance", 1.0)), 0.0, 1.0)


func bonus_item(item: Dictionary) -> Dictionary:
	normalize(item)
	return {
		"raridade": str(item.get("raridade", "comum")),
		"raridade_nivel": nivel_de(item),
		"r": r_base_de(item),
		"evo": evo_de(item),
		"effR": nivel_de(item),
		"mult_evo": mult_evo_de(item),
		"mult_raridade": mult_raridade_de(item),
		"plus": plus_de(item),
		"xp": int(item.get("xp", 0)),
		"nome": nome_de_nivel(nivel_de(item)),
	}


func stats_evoluidos(item: Dictionary) -> Dictionary:
	# v99 seção 2.3.
	normalize(item)
	var base: Dictionary = {}
	if item.get("stats_base", null) is Dictionary:
		base = item["stats_base"]
	elif item.get("stats", null) is Dictionary:
		base = item["stats"]
	var plus := plus_de(item)
	var pct := float(data.get("percent_por_plus", 0.08))
	var mult := mult_evo_de(item)
	var flat_map: Dictionary = data.get("flat", {"atk": 2, "def": 2, "vida": 6, "vel": 1})
	var pd := clampi(int(item.get("pd", 0)), 0, 5)
	var pd_bonus: Variant = data.get("PD_BONUS", [0, 0.05, 0.10, 0.18, 0.28, 0.40])
	var pd_mult := 1.0
	if pd_bonus is Array and pd < (pd_bonus as Array).size():
		pd_mult = 1.0 + float(pd_bonus[pd])
	var star := maxi(0, int(item.get("star", 0)))
	var ref: Dictionary = item.get("espiritual", {}) if item.get("espiritual", null) is Dictionary else {}
	var refinos := {"atk": 3, "def": 3, "vida": 15, "vel": 2}
	var out: Dictionary = {}
	for k in base:
		var key := str(k)
		if key == "hp":
			key = "vida"
		var b := float(base[k])
		var flat := float(flat_map.get(key, 0))
		var parcial := b + float(int(round(b * pct * float(plus)))) + flat * float(plus)
		var v := float(int(round(parcial * mult)))
		v *= pd_mult
		var ref_n := int(ref.get(key, item.get("esp_" + key, 0)))
		v += float(ref_n * int(refinos.get(key, 0)))
		if star > 0 and key != "vel":
			v *= 1.0 + 0.20 * float(star)
		out[k] = int(round(v))
	return out


func bonus_personagem(equipados: Dictionary = {}) -> Dictionary:
	var eq := equipados if not equipados.is_empty() else Pay.equipped()
	var pecas: Array = []
	var maior := 0
	for slot in eq:
		var it: Variant = eq[slot]
		if it is Dictionary and Pay.is_equipment(it):
			normalize(it)
			var n := nivel_de(it)
			maior = maxi(maior, n)
			pecas.append({"slot": str(slot), "raridade": id_de_nivel(n), "mult_evo": mult_evo_de(it)})
	return {"pecas": pecas, "maior_nivel": maior, "maior_raridade": id_de_nivel(maior)}


func preview(item: Dictionary) -> Dictionary:
	normalize(item)
	var passo := passo_proximo(item)
	var custos := custo_proximo(item)
	var plus_min := int(passo.get("plus", 0))
	var xp_min := int(passo.get("xp", 0))
	return {
		"nivel": nivel_de(item),
		"raridade": id_de_nivel(nivel_de(item)),
		"proximo": str(passo.get("id", "")),
		"plus": plus_de(item),
		"plus_min": plus_min,
		"xp": int(item.get("xp", 0)),
		"xp_min": xp_min,
		"custos": custos,
		"chance": chance_proximo(item),
		"pode": not passo.is_empty() and plus_de(item) >= plus_min and int(item.get("xp", 0)) >= xp_min and Pay.can_pay(custos),
	}


func can_apply(item: Dictionary) -> bool:
	if not Pay.is_equipment(item):
		return false
	normalize(item)
	var passo := passo_proximo(item)
	if passo.is_empty():
		return false
	if plus_de(item) < int(passo.get("plus", 0)):
		return false
	if int(item.get("xp", 0)) < int(passo.get("xp", 0)):
		return false
	return Pay.can_pay(custo_proximo(item))


func aplicar(item: Dictionary) -> Dictionary:
	if not Pay.is_equipment(item):
		return _emit_falha("item", "Só equipamentos evoluem", item)
	normalize(item)
	var passo := passo_proximo(item)
	if passo.is_empty():
		return _emit_falha("max", "Raridade máxima (Primordial) ou item abaixo de Divino", item)
	if r_base_de(item) < 5:
		return _emit_falha("raridade", "Só itens Divinos (r=5) evoluem", item)
	var plus_min := int(passo.get("plus", 0))
	if plus_de(item) < plus_min:
		return _emit_falha("plus", "Precisa de +%d para evoluir" % plus_min, item)
	var xp_min := int(passo.get("xp", 0))
	if int(item.get("xp", 0)) < xp_min:
		return _emit_falha("xp", "Precisa de %d XP no item" % xp_min, item)
	var custos := custo_proximo(item)
	var faltando := Pay.missing(custos)
	if not faltando.is_empty():
		sem_recurso.emit(custos.duplicate(true), faltando.duplicate(true))
		return _emit_falha("sem_recurso", "Recursos insuficientes para evoluir", item, {"custos": custos, "faltando": faltando})
	var chance := chance_proximo(item)
	var rolou := _roll()
	if not custos.is_empty() and not Pay.pay(custos, "evolucao"):
		sem_recurso.emit(custos.duplicate(true), Pay.missing(custos))
		return _emit_falha("sem_recurso", "Não foi possível debitar os custos da evolução", item, {"custos": custos})
	if rolou > chance:
		var res_falha := {
			"success": false, "ok": false, "motivo": "chance",
			"msg": "A evolução falhou", "item": item,
			"raridade": str(item.get("raridade", "")),
			"chance": chance, "rolagem": rolou, "custos": custos,
		}
		falha.emit("chance", str(res_falha["msg"]), res_falha)
		return res_falha
	var novo := int(passo.get("para", nivel_de(item) + 1))
	item["r"] = 5
	item["evo"] = evo_de(item) + 1
	item["raridade_nivel"] = novo
	item["raridade"] = str(passo.get("id", id_de_nivel(novo)))
	item["mult_evo"] = float(passo.get("m", mult_evo_de(item)))
	item["evoluido"] = true
	var res := {
		"success": true, "ok": true,
		"msg": "Evoluiu para %s" % nome_de_nivel(novo),
		"item": item,
		"raridade": str(item["raridade"]),
		"nivel": novo,
		"mult_evo": float(item["mult_evo"]),
		"custos": custos, "chance": chance, "rolagem": rolou,
	}
	sucesso.emit(item, str(item["raridade"]), res)
	return res


func aplicar_no_inventario(item_index: int) -> Dictionary:
	var item := Pay.item_at(item_index)
	if item.is_empty():
		return _emit_falha("item", "Item inválido", {})
	var res := aplicar(item)
	if bool(res.get("success", false)) or str(res.get("motivo", "")) == "chance":
		Pay.write_item(item_index, item)
	res["item"] = item
	return res


func _roll() -> float:
	if _seed_fixo >= 0:
		_rng.seed = _seed_fixo
	return _rng.randf()


func _emit_falha(motivo: String, msg: String, item: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var res := {"success": false, "ok": false, "motivo": motivo, "msg": msg, "item": item}
	for k in extra:
		res[k] = extra[k]
	falha.emit(motivo, msg, res)
	return res
