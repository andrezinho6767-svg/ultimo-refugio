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
	return int(data.get("raridade_max", 10))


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
		"mitico", "mythic":
			return "divino"
		"epico", "epic":
			return "epico"
		"lendario", "legendary":
			return "lendario"
		"comum", "common", "normal":
			return "comum"
		"incomum", "uncommon":
			return "incomum"
		"raro", "rare":
			return "raro"
		_:
			return r


func nivel_de(item: Dictionary) -> int:
	if item.has("raridade_nivel"):
		return clampi(int(item.get("raridade_nivel", 0)), 0, raridade_max())
	if bool(item.get("evoluido", false)):
		return 8
	var id := _alias_raridade(str(item.get("raridade", item.get("qualidade", "comum"))))
	var tabela: Dictionary = data.get("raridades", {})
	for k in tabela:
		var row: Variant = tabela[k]
		if row is Dictionary and str(row.get("id", "")) == id:
			return int(k)
	return 0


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
	if item.has("mult_evo"):
		return float(item.get("mult_evo", 1.0))
	var n := nivel_de(item)
	var row: Variant = data.get("raridades", {}).get(str(n), {})
	if row is Dictionary:
		return float(row.get("mult_evo", 1.0))
	return 1.0


func normalize(item: Dictionary) -> Dictionary:
	var n := nivel_de(item)
	# Migra Transcendente / evoluido para Celestial sem perder o multiplicador 2.70.
	var raw := str(item.get("raridade", "")).to_lower()
	if raw == "transcendente" or bool(item.get("evoluido", false)):
		n = maxi(n, 8)
	item["raridade_nivel"] = n
	item["raridade"] = id_de_nivel(n)
	item["mult_evo"] = float(data.get("raridades", {}).get(str(n), {}).get("mult_evo", 1.0))
	if n >= 8:
		item["evoluido"] = true
	return item


func passo_proximo(item: Dictionary) -> Dictionary:
	var n := nivel_de(item)
	var prox := n + 1
	var row: Variant = data.get("passos", {}).get(str(prox), {})
	return row if row is Dictionary else {}


func custo_proximo(item: Dictionary) -> Dictionary:
	var passo := passo_proximo(item)
	if passo.is_empty():
		return {}
	var custos := {}
	for k in ["essencia", "frag_maior", "perola", "ouro"]:
		var v := int(passo.get(k, 0))
		if v > 0:
			custos[k] = v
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
		"mult_evo": mult_evo_de(item),
		"plus": plus_de(item),
		"nome": nome_de_nivel(nivel_de(item)),
	}


func stats_evoluidos(item: Dictionary) -> Dictionary:
	# Aplica a fórmula do PR #3 sobre stats_base (ou stats) * mult_evo.
	normalize(item)
	var base: Dictionary = {}
	if item.get("stats_base", null) is Dictionary:
		base = item["stats_base"]
	elif item.get("stats", null) is Dictionary:
		base = item["stats"]
	var plus := plus_de(item)
	var pct := float(data.get("percent_por_plus", 0.08))
	var mult := mult_evo_de(item)
	var flat_map: Dictionary = item.get("flat", {}) if item.get("flat", null) is Dictionary else {}
	var out: Dictionary = {}
	for k in base:
		var b := float(base[k])
		var flat := float(flat_map.get(k, 0))
		var v := (b + pct * b * float(plus) + flat * float(plus)) * mult
		out[k] = int(roundf(v)) if absf(v) >= 1.0 else v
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
	var plus_min := int(passo.get("plus_min", 0))
	return {
		"nivel": nivel_de(item),
		"raridade": id_de_nivel(nivel_de(item)),
		"proximo": str(passo.get("id", "")),
		"plus": plus_de(item),
		"plus_min": plus_min,
		"custos": custos,
		"chance": chance_proximo(item),
		"pode": not passo.is_empty() and plus_de(item) >= plus_min and Pay.can_pay(custos),
	}


func can_apply(item: Dictionary) -> bool:
	if not Pay.is_equipment(item):
		return false
	normalize(item)
	var passo := passo_proximo(item)
	if passo.is_empty():
		return false
	if plus_de(item) < int(passo.get("plus_min", 0)):
		return false
	return Pay.can_pay(custo_proximo(item))


func aplicar(item: Dictionary) -> Dictionary:
	if not Pay.is_equipment(item):
		return _emit_falha("item", "Só equipamentos evoluem", item)
	normalize(item)
	var passo := passo_proximo(item)
	if passo.is_empty():
		return _emit_falha("max", "Raridade máxima (Primordial) ou item abaixo de Divino", item)
	var plus_min := int(passo.get("plus_min", 0))
	if plus_de(item) < plus_min:
		return _emit_falha("plus", "Precisa de +%d para evoluir" % plus_min, item)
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
	item["raridade_nivel"] = novo
	item["raridade"] = str(passo.get("id", id_de_nivel(novo)))
	item["mult_evo"] = float(data.get("raridades", {}).get(str(novo), {}).get("mult_evo", 1.0))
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
