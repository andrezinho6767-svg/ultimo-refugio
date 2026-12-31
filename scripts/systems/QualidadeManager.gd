extends Node
class_name QualidadeManager
# Qualidade v99 — Bronze (0) até Supremo (5). Polimento com Jade + Fragmentos.
# Sem autoload: QualidadeManager.obter(). Registro futuro:
#   QualidadeManager="*res://scripts/systems/QualidadeManager.gd"
#
# Persistência no dicionário do item:
#   qualidade_nivel (int 0..5), qualidade_nome (string), qualidade (int, compatível com ForgeSys).
# Não altera ForgeManager.upgrade_quality (ainda cobra só 2 Fragmentos).

signal sucesso(item: Dictionary, nivel: int, resultado: Dictionary)
signal falha(motivo: String, msg: String, resultado: Dictionary)
signal sem_recurso(custos: Dictionary, faltando: Dictionary)

const Pay := preload("res://scripts/systems/ItemUpgradePay.gd")
const DATA_PATH := "res://data/qualidade.json"
const NOMES_FALLBACK: Array[String] = ["Bronze", "Prata", "Ouro", "Platina", "Diamante", "Supremo"]

static var _instancia = null

var data: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _seed_fixo: int = -1
var _chance_override: float = -1.0


static func obter():
	var t := Pay.tree()
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("QualidadeManager")
		if n != null and n.get_script() == load("res://scripts/systems/QualidadeManager.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/QualidadeManager.gd").new()
		_instancia.load_data()
	return _instancia


func _init() -> void:
	_rng.randomize()
	load_data()


func load_data() -> void:
	data = Pay.read_json(DATA_PATH)
	if data.is_empty():
		push_warning("QualidadeManager: %s ausente; usando fallback" % DATA_PATH)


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
	return int(data.get("max", 5))


func bonus_por_nivel() -> float:
	return float(data.get("bonus_por_nivel", 0.03))


func nome_de_nivel(nivel: int) -> String:
	var n := clampi(nivel, 0, max_nivel())
	var lista: Variant = data.get("niveis", [])
	if lista is Array:
		for row in lista:
			if row is Dictionary and int(row.get("nivel", -1)) == n:
				return str(row.get("nome", NOMES_FALLBACK[n]))
	if n >= 0 and n < NOMES_FALLBACK.size():
		return NOMES_FALLBACK[n]
	return "Bronze"


func nivel_de(item: Dictionary) -> int:
	if item.has("qualidade_nivel"):
		return clampi(int(item.get("qualidade_nivel", 0)), 0, max_nivel())
	var q: Variant = item.get("qualidade", 0)
	if q is int or q is float:
		return clampi(int(q), 0, max_nivel())
	# Saves antigos gravavam raridade em qualidade ("comum"). Isso não é o degrau Bronze→Supremo.
	return 0


func normalize(item: Dictionary) -> Dictionary:
	var n := nivel_de(item)
	item["qualidade_nivel"] = n
	item["qualidade"] = n
	item["qualidade_nome"] = nome_de_nivel(n)
	return item


func custo_proximo(item: Dictionary) -> Dictionary:
	var atual := nivel_de(item)
	if atual >= max_nivel():
		return {}
	var prox := atual + 1
	var row: Variant = data.get("custos", {}).get(str(prox), {})
	if row is Dictionary and not (row as Dictionary).is_empty():
		return {
			"frag": int(row.get("frag", 2 * prox)),
			"jade": int(row.get("jade", 5 + 3 * atual)),
			"ouro": int(row.get("ouro", 50 * prox)),
		}
	return {"frag": 2 * prox, "jade": 5 + 3 * atual, "ouro": 50 * prox}


func chance_proximo(_item: Dictionary) -> float:
	if _chance_override >= 0.0:
		return clampf(_chance_override, 0.0, 1.0)
	return clampf(float(data.get("chance", 1.0)), 0.0, 1.0)


func multiplicador(item: Dictionary) -> float:
	return 1.0 + bonus_por_nivel() * float(nivel_de(item))


func bonus_item(item: Dictionary) -> Dictionary:
	var n := nivel_de(item)
	return {
		"qualidade_nivel": n,
		"qualidade_nome": nome_de_nivel(n),
		"multiplicador": multiplicador(item),
		"bonus_pct": bonus_por_nivel() * float(n),
	}


func aplicar_em_stats(stats: Dictionary, item: Dictionary) -> Dictionary:
	var out: Dictionary = stats.duplicate(true)
	var mult := multiplicador(item)
	for k in out:
		var v: Variant = out[k]
		if v is int or v is float:
			out[k] = int(roundf(float(v) * mult)) if float(v) >= 1.0 else float(v) * mult
	return out


func bonus_personagem(equipados: Dictionary = {}) -> Dictionary:
	var eq := equipados if not equipados.is_empty() else Pay.equipped()
	var pecas := 0
	var soma_pct := 0.0
	var nomes: Array = []
	for slot in eq:
		var it: Variant = eq[slot]
		if it is Dictionary and Pay.is_equipment(it):
			pecas += 1
			soma_pct += bonus_por_nivel() * float(nivel_de(it))
			nomes.append(nome_de_nivel(nivel_de(it)))
	return {
		"pecas": pecas,
		"bonus_pct_medio": (soma_pct / float(pecas)) if pecas > 0 else 0.0,
		"nomes": nomes,
	}


func preview(item: Dictionary) -> Dictionary:
	normalize(item)
	var custos := custo_proximo(item)
	return {
		"nivel": nivel_de(item),
		"nome": nome_de_nivel(nivel_de(item)),
		"max": max_nivel(),
		"custos": custos,
		"chance": chance_proximo(item),
		"multiplicador": multiplicador(item),
		"pode": nivel_de(item) < max_nivel() and Pay.can_pay(custos),
	}


func can_apply(item: Dictionary) -> bool:
	if not Pay.is_equipment(item):
		return false
	if nivel_de(item) >= max_nivel():
		return false
	return Pay.can_pay(custo_proximo(item))


func aplicar(item: Dictionary) -> Dictionary:
	if not Pay.is_equipment(item):
		return _emit_falha("item", "Só equipamentos recebem qualidade", item)
	normalize(item)
	if nivel_de(item) >= max_nivel():
		return _emit_falha("max", "Qualidade máxima (Supremo)", item)
	var custos := custo_proximo(item)
	var faltando := Pay.missing(custos)
	if not faltando.is_empty():
		sem_recurso.emit(custos.duplicate(true), faltando.duplicate(true))
		return _emit_falha("sem_recurso", "Recursos insuficientes para o polimento", item, {"custos": custos, "faltando": faltando})
	var chance := chance_proximo(item)
	var rolou := _roll()
	if not Pay.pay(custos, "qualidade"):
		sem_recurso.emit(custos.duplicate(true), Pay.missing(custos))
		return _emit_falha("sem_recurso", "Não foi possível debitar Jade, Fragmentos e ouro", item, {"custos": custos})
	if rolou > chance:
		var res_falha := {
			"success": false, "ok": false, "motivo": "chance",
			"msg": "O polimento falhou", "item": item,
			"nivel": nivel_de(item), "chance": chance, "rolagem": rolou, "custos": custos,
		}
		falha.emit("chance", str(res_falha["msg"]), res_falha)
		return res_falha
	var novo := nivel_de(item) + 1
	item["qualidade_nivel"] = novo
	item["qualidade"] = novo
	item["qualidade_nome"] = nome_de_nivel(novo)
	var res := {
		"success": true, "ok": true,
		"msg": "Qualidade %s" % nome_de_nivel(novo),
		"item": item, "nivel": novo, "nome": nome_de_nivel(novo),
		"multiplicador": multiplicador(item),
		"custos": custos, "chance": chance, "rolagem": rolou,
	}
	sucesso.emit(item, novo, res)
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
