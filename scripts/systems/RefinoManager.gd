extends Node
class_name RefinoManager
# Refino espiritual v99 — atk/def/vida/vel até 20.
# Custo: 1 Essência Celestial + ouro (50 + 30 * nível atual). +1 flat por nível.
# Sem autoload: RefinoManager.obter(). Registro futuro:
#   RefinoManager="*res://scripts/systems/RefinoManager.gd"
#
# Persistência: item.espiritual = {atk, def, vida, vel}.
# Lê também os campos legados item.esp_atk / esp_def / esp_vida / esp_vel
# gravados por ForgeSys.forge_spiritual, sem alterar ForgeManager.

signal sucesso(item: Dictionary, atributo: String, nivel: int, resultado: Dictionary)
signal falha(motivo: String, msg: String, resultado: Dictionary)
signal sem_recurso(custos: Dictionary, faltando: Dictionary)

const Pay := preload("res://scripts/systems/ItemUpgradePay.gd")
const DATA_PATH := "res://data/refino.json"
const ATTRS: Array[String] = ["atk", "def", "vida", "vel"]

static var _instancia = null

var data: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _seed_fixo: int = -1
var _chance_override: float = -1.0


static func obter():
	var t := Pay.tree()
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("RefinoManager")
		if n != null and n.get_script() == load("res://scripts/systems/RefinoManager.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/RefinoManager.gd").new()
		_instancia.load_data()
	return _instancia


func _init() -> void:
	_rng.randomize()
	load_data()


func load_data() -> void:
	data = Pay.read_json(DATA_PATH)
	if data.is_empty():
		push_warning("RefinoManager: %s ausente; usando fallback" % DATA_PATH)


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


func max_nivel() -> int:
	return int(data.get("max", 20))


func atributos() -> Array:
	var raw: Variant = data.get("atributos", ATTRS)
	return raw if raw is Array else ATTRS


func canon_attr(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	var aliases: Variant = data.get("aliases", {})
	if aliases is Dictionary and aliases.has(key):
		return str(aliases[key])
	if ATTRS.has(key):
		return key
	return ""


func nivel_de(item: Dictionary, atributo: String) -> int:
	var attr := canon_attr(atributo)
	if attr == "":
		return 0
	var bloco: Variant = item.get("espiritual", {})
	var n := 0
	if bloco is Dictionary:
		n = int(bloco.get(attr, 0))
	var legado := int(item.get("esp_" + attr, 0))
	return clampi(maxi(n, legado), 0, max_nivel())


func normalize(item: Dictionary) -> Dictionary:
	var bloco: Dictionary = {}
	if item.get("espiritual", null) is Dictionary:
		bloco = (item["espiritual"] as Dictionary).duplicate(true)
	for attr in ATTRS:
		var n := nivel_de(item, attr)
		bloco[attr] = n
		item["esp_" + attr] = n
	item["espiritual"] = bloco
	return item


func custo_proximo(item: Dictionary, atributo: String) -> Dictionary:
	var attr := canon_attr(atributo)
	if attr == "":
		return {}
	var atual := nivel_de(item, attr)
	if atual >= max_nivel():
		return {}
	# v99 seção 3.8: fragmentos = 1 + floor(q/4), ouro = 100*(q+1), q = nível atual.
	var frag := 1 + int(floor(float(atual) / 4.0))
	var ouro := 100 * (atual + 1)
	return {"frag": frag, "ouro": ouro}


func chance_proximo(_item: Dictionary, _atributo: String) -> float:
	if _chance_override >= 0.0:
		return clampf(_chance_override, 0.0, 1.0)
	return clampf(float(data.get("chance", 1.0)), 0.0, 1.0)


func valor_refino(atributo: String) -> int:
	var attr := canon_attr(atributo)
	var tabela: Variant = data.get("REFINOS", {})
	if tabela is Dictionary and (tabela as Dictionary).has(attr):
		var row: Variant = tabela[attr]
		if row is Dictionary:
			return int(row.get("valor", 0))
	const FALLBACK := {"atk": 3, "def": 3, "vida": 15, "vel": 2}
	return int(FALLBACK.get(attr, 0))


func bonus_item(item: Dictionary) -> Dictionary:
	var out := {"atk": 0, "def": 0, "vida": 0, "vel": 0}
	var niveis := {}
	for attr in ATTRS:
		var n := nivel_de(item, attr)
		niveis[attr] = n
		out[attr] = n * valor_refino(attr)
	return {"niveis": niveis, "flat": out}


func aplicar_em_stats(stats: Dictionary, item: Dictionary) -> Dictionary:
	var out: Dictionary = stats.duplicate(true)
	var bonus: Dictionary = bonus_item(item)["flat"]
	for attr in ATTRS:
		out[attr] = int(out.get(attr, 0)) + int(bonus.get(attr, 0))
	return out


func bonus_personagem(equipados: Dictionary = {}) -> Dictionary:
	var eq := equipados if not equipados.is_empty() else Pay.equipped()
	var total := {"atk": 0, "def": 0, "vida": 0, "vel": 0}
	for slot in eq:
		var it: Variant = eq[slot]
		if it is Dictionary and Pay.is_equipment(it):
			var flat: Dictionary = bonus_item(it)["flat"]
			for attr in ATTRS:
				total[attr] = int(total[attr]) + int(flat.get(attr, 0))
	return total


func preview(item: Dictionary, atributo: String) -> Dictionary:
	normalize(item)
	var attr := canon_attr(atributo)
	var custos := custo_proximo(item, attr)
	return {
		"atributo": attr,
		"nivel": nivel_de(item, attr),
		"max": max_nivel(),
		"custos": custos,
		"chance": chance_proximo(item, attr),
		"pode": attr != "" and nivel_de(item, attr) < max_nivel() and Pay.can_pay(custos),
	}


func can_apply(item: Dictionary, atributo: String) -> bool:
	if not Pay.is_equipment(item):
		return false
	var attr := canon_attr(atributo)
	if attr == "" or nivel_de(item, attr) >= max_nivel():
		return false
	return Pay.can_pay(custo_proximo(item, attr))


func aplicar(item: Dictionary, atributo: String) -> Dictionary:
	if not Pay.is_equipment(item):
		return _emit_falha("item", "Só equipamentos recebem refino espiritual", item)
	var attr := canon_attr(atributo)
	if attr == "":
		return _emit_falha("atributo", "Atributo inválido (use atk/def/vida/vel)", item)
	normalize(item)
	if nivel_de(item, attr) >= max_nivel():
		return _emit_falha("max", "Refino espiritual máximo (20) em %s" % attr, item)
	var custos := custo_proximo(item, attr)
	var faltando := Pay.missing(custos)
	if not faltando.is_empty():
		sem_recurso.emit(custos.duplicate(true), faltando.duplicate(true))
		return _emit_falha("sem_recurso", "Recursos insuficientes para o refino espiritual", item, {"custos": custos, "faltando": faltando})
	var chance := chance_proximo(item, attr)
	var rolou := _roll()
	if not Pay.pay(custos, "refino_espiritual"):
		sem_recurso.emit(custos.duplicate(true), Pay.missing(custos))
		return _emit_falha("sem_recurso", "Não foi possível debitar fragmentos e ouro", item, {"custos": custos})
	if rolou > chance:
		var res_falha := {
			"success": false, "ok": false, "motivo": "chance",
			"msg": "O refino espiritual falhou", "item": item,
			"atributo": attr, "nivel": nivel_de(item, attr),
			"chance": chance, "rolagem": rolou, "custos": custos,
		}
		falha.emit("chance", str(res_falha["msg"]), res_falha)
		return res_falha
	var novo := nivel_de(item, attr) + 1
	var bloco: Dictionary = item["espiritual"]
	bloco[attr] = novo
	item["espiritual"] = bloco
	item["esp_" + attr] = novo
	var res := {
		"success": true, "ok": true,
		"msg": "Refino espiritual %s %d" % [attr, novo],
		"item": item, "atributo": attr, "nivel": novo,
		"custos": custos, "chance": chance, "rolagem": rolou,
	}
	sucesso.emit(item, attr, novo, res)
	return res


func aplicar_no_inventario(item_index: int, atributo: String) -> Dictionary:
	var item := Pay.item_at(item_index)
	if item.is_empty():
		return _emit_falha("item", "Item inválido", {})
	var res := aplicar(item, atributo)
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
