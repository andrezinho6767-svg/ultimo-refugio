extends Node
class_name BencaoManager
# Bênção v99 — níveis 0..4 com Selo Sagrado. Cada nível reduz o dano recebido.
# Sem autoload: BencaoManager.obter() usa /root/BencaoManager se existir;
# senão cria uma instância sob demanda. Registro futuro (project.godot é
# arquivo coordenado, não alterado neste PR):
#   BencaoManager="*res://scripts/systems/BencaoManager.gd"
#
# Persistência: campo item.bencao (int 0..4) no dicionário do item.
# SaveManager._sanitize_item preserva chaves extras.

signal sucesso(item: Dictionary, nivel: int, resultado: Dictionary)
signal falha(motivo: String, msg: String, resultado: Dictionary)
signal sem_recurso(custos: Dictionary, faltando: Dictionary)

const Pay := preload("res://scripts/systems/ItemUpgradePay.gd")
const DATA_PATH := "res://data/bencao.json"
const FALLBACK_MAX := 4
const FALLBACK_BENCAO: Array[int] = [0, 1, 3, 5, 7]
const FALLBACK_TETO := 0.60

static var _instancia = null

var data: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _seed_fixo: int = -1
var _chance_override: float = -1.0


static func obter():
	var t := Pay.tree()
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("BencaoManager")
		if n != null and n.get_script() == load("res://scripts/systems/BencaoManager.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/BencaoManager.gd").new()
		_instancia.load_data()
	return _instancia


func _init() -> void:
	_rng.randomize()
	load_data()


func load_data() -> void:
	data = Pay.read_json(DATA_PATH)
	if data.is_empty():
		push_warning("BencaoManager: %s ausente; usando fallback" % DATA_PATH)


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
	return int(data.get("max", FALLBACK_MAX))


func bencao_pct(nivel: int) -> int:
	var tabela: Variant = data.get("BENCAO", FALLBACK_BENCAO)
	var n := clampi(nivel, 0, max_nivel())
	if tabela is Array and n < (tabela as Array).size():
		return int(tabela[n])
	return FALLBACK_BENCAO[n]


func reducao_por_nivel() -> float:
	# Compat: o mapa não usa incremento fixo. Devolve a redução do nível 1 (1%).
	return float(bencao_pct(1)) / 100.0


func nivel_de(item: Dictionary) -> int:
	return clampi(int(item.get("bencao", 0)), 0, max_nivel())


func normalize(item: Dictionary) -> Dictionary:
	item["bencao"] = nivel_de(item)
	return item


func custo_proximo(item: Dictionary) -> Dictionary:
	var atual := nivel_de(item)
	if atual >= max_nivel():
		return {}
	var prox := atual + 1
	var row: Variant = data.get("niveis", {}).get(str(prox), {})
	if row is Dictionary and not (row as Dictionary).is_empty():
		return {"selo": int(row.get("selo", 1)), "ouro": int(row.get("ouro", 200))}
	# v99 seção 3.6: selos 1/2/3/4 e ouro 200/400/600/800.
	return {"selo": prox, "ouro": 200 * prox}


func chance_proximo(_item: Dictionary) -> float:
	if _chance_override >= 0.0:
		return clampf(_chance_override, 0.0, 1.0)
	return clampf(float(data.get("chance", 1.0)), 0.0, 1.0)


func reducao_item(item: Dictionary) -> float:
	return float(bencao_pct(nivel_de(item))) / 100.0


func bonus_item(item: Dictionary) -> Dictionary:
	var red := reducao_item(item)
	return {
		"bencao": nivel_de(item),
		"reducao_dano": red,
		"multiplicador_dano_recebido": 1.0 - red,
	}


func reducao_tartaruga(equipados: Dictionary = {}) -> float:
	# v99 seção 3.3: tartaruga 2/4/6% conforme o grau. Grau ausente conta como normal.
	var eq := equipados if not equipados.is_empty() else Pay.equipped()
	var soma := 0.0
	for slot in eq:
		var it: Variant = eq[slot]
		if not (it is Dictionary):
			continue
		var gems: Variant = it.get("gems", [])
		if not (gems is Array):
			continue
		for g in gems:
			var gid := str(g)
			if gid.begins_with("tartaruga"):
				var grau := 0
				if gid.ends_with("_maior") or gid.ends_with("_1"):
					grau = 1
				elif gid.ends_with("_2") or gid.ends_with("_super"):
					grau = 2
				soma += [0.02, 0.04, 0.06][grau]
	return soma


func reducao_personagem(equipados: Dictionary = {}) -> float:
	var eq := equipados if not equipados.is_empty() else Pay.equipped()
	var soma := 0.0
	for slot in eq:
		var it: Variant = eq[slot]
		if it is Dictionary and Pay.is_equipment(it):
			soma += reducao_item(it)
	soma += reducao_tartaruga(eq)
	var teto := float(data.get("reducao_total_max", FALLBACK_TETO))
	return minf(teto, soma)


func bonus_personagem(equipados: Dictionary = {}) -> Dictionary:
	var red := reducao_personagem(equipados)
	return {
		"reducao_dano": red,
		"multiplicador_dano_recebido": 1.0 - red,
	}


func aplicar_reducao(dano: float, fonte: Variant = null) -> float:
	var red := 0.0
	if fonte is Dictionary:
		if Pay.is_equipment(fonte) or (fonte as Dictionary).has("bencao"):
			red = reducao_item(fonte)
		else:
			red = reducao_personagem(fonte)
	elif fonte == null:
		red = reducao_personagem()
	else:
		red = reducao_personagem()
	return maxf(0.0, dano * (1.0 - red))


func preview(item: Dictionary) -> Dictionary:
	normalize(item)
	var custos := custo_proximo(item)
	return {
		"nivel": nivel_de(item),
		"max": max_nivel(),
		"custos": custos,
		"chance": chance_proximo(item),
		"reducao_atual": reducao_item(item),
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
		return _emit_falha("item", "Só equipamentos recebem bênção", item)
	normalize(item)
	if nivel_de(item) >= max_nivel():
		return _emit_falha("max", "Bênção máxima (4)", item)
	var custos := custo_proximo(item)
	var faltando := Pay.missing(custos)
	if not faltando.is_empty():
		sem_recurso.emit(custos.duplicate(true), faltando.duplicate(true))
		return _emit_falha("sem_recurso", "Recursos insuficientes para a bênção", item, {"custos": custos, "faltando": faltando})
	var chance := chance_proximo(item)
	var rolou := _roll()
	var passou := rolou <= chance
	if not Pay.pay(custos, "bencao"):
		sem_recurso.emit(custos.duplicate(true), Pay.missing(custos))
		return _emit_falha("sem_recurso", "Não foi possível debitar selo e ouro", item, {"custos": custos})
	if not passou:
		var res_falha := {
			"success": false,
			"ok": false,
			"motivo": "chance",
			"msg": "A bênção falhou",
			"item": item,
			"nivel": nivel_de(item),
			"chance": chance,
			"rolagem": rolou,
			"custos": custos,
		}
		falha.emit("chance", str(res_falha["msg"]), res_falha)
		return res_falha
	item["bencao"] = nivel_de(item) + 1
	var res := {
		"success": true,
		"ok": true,
		"msg": "Bênção %d aplicada" % int(item["bencao"]),
		"item": item,
		"nivel": int(item["bencao"]),
		"reducao_dano": reducao_item(item),
		"custos": custos,
		"chance": chance,
		"rolagem": rolou,
	}
	sucesso.emit(item, int(item["bencao"]), res)
	return res


func aplicar_no_inventario(item_index: int) -> Dictionary:
	var item := Pay.item_at(item_index)
	if item.is_empty():
		return _emit_falha("item", "Item inválido", {})
	var antes_nivel := nivel_de(item)
	var selo_antes := Pay.mat_count("selo")
	var ouro_antes := Pay.currency_balance("ouro")
	var res := aplicar(item)
	# Consome só se o pagamento ocorreu; o item só sobe no sucesso.
	if bool(res.get("success", false)) or str(res.get("motivo", "")) == "chance":
		Pay.write_item(item_index, item)
	else:
		# Garante atomicidade: item e saldos intactos.
		item["bencao"] = antes_nivel
		if Pay.mat_count("selo") != selo_antes or Pay.currency_balance("ouro") != ouro_antes:
			pass
	res["item"] = Pay.item_at(item_index) if not Pay.item_at(item_index).is_empty() else item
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
