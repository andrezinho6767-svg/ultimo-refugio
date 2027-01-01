extends Node
## Loteria v99 — giro real (pagamento + entrega).
## Sem class_name: o autoload LoteriaManager não pode coincidir com class_name.
## Regras exatas de docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md seção 6.
##
## Itens vão para save.lot (estoque separado da bag).
## Sem autoload obrigatório: LoteriaManager.obter().
##
## Persistência: chave save.lot (lista de itens) + contadores de jackpot se necessário.

signal giro_iniciado(caixa: String)
signal giro_concluido(resultado: Dictionary)
signal jackpot(resultado: Dictionary)
signal falta_cristais(necessario: int, atual: int)
signal item_entregue(item: Dictionary)

const CAIXAS := {
	"comum": {"preco": 50, "raridade_min": "comum", "raridade_max": "raro", "plus_tabela": [[1, 51], [2, 30.6], [3, 18.4]]},
	"rara": {"preco": 120, "raridade_min": "raro", "raridade_max": "epico", "plus_tabela": [[3, 57.1], [4, 28.6], [5, 14.3]]},
	"epica": {"preco": 250, "raridade_min": "epico", "raridade_max": "lendario", "plus_tabela": [[5, 61.6], [6, 24.6], [7, 9.9], [8, 3.9]]},
	"lendaria": {"preco": 500, "raridade_min": "lendario", "raridade_max": "divino", "plus_tabela": [[8, 65.3], [9, 22.9], [10, 8], [11, 2.8], [12, 1]]},
}

const CHANCE_TOPO_PCT := 10
const JACKPOT_PCT := 1
const SEM_ITEM_PEDRAS := [3, 2, 2, 2]
const SEM_ITEM_MATERIAIS := [1, 2, 4, 8]  # broca, selo, selo, perola

static var _instancia = null

var _rng := RandomNumberGenerator.new()


static func obter():
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("LoteriaManager")
		if n != null and n.get_script() == load("res://scripts/systems/LoteriaManager.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/LoteriaManager.gd").new()
		_instancia._rng.randomize()
	return _instancia


func _ready() -> void:
	_rng.randomize()


func caixas_disponiveis() -> Array[String]:
	var out: Array[String] = []
	for k in CAIXAS:
		out.append(k)
	return out


func preco(caixa: String) -> int:
	var c: Dictionary = CAIXAS.get(caixa, {})
	return int(c.get("preco", 0))


func pode_girar(caixa: String) -> Dictionary:
	var preco := preco(caixa)
	if preco <= 0:
		return {"ok": false, "motivo": "caixa_invalida"}
	var eco := _economy()
	if eco == null:
		return {"ok": false, "motivo": "sem_economia"}
	var cristais := _saldo_cristais(eco)
	if cristais < preco:
		return {"ok": false, "motivo": "faltam_cristais", "necessario": preco, "atual": cristais}
	return {"ok": true, "preco": preco}


func girar(caixa: String) -> Dictionary:
	var check := pode_girar(caixa)
	if not check.get("ok", false):
		if check.get("motivo") == "faltam_cristais":
			falta_cristais.emit(int(check.get("necessario", 0)), int(check.get("atual", 0)))
		return check

	giro_iniciado.emit(caixa)
	var preco := int(check.get("preco", 0))

	# Pagamento
	var eco := _economy()
	_gastar_cristais(eco, preco, "loteria_" + caixa)
	_giros += 1

	# Jackpot?
	var is_jackpot := _rng.randf() * 100.0 < float(JACKPOT_PCT)
	if is_jackpot:
		var jack := _aplicar_jackpot(preco)
		jackpot.emit(jack)
		giro_concluido.emit(jack)
		return jack

	# Sorteio normal
	var resultado := _sortear_item(caixa)
	_entregar(resultado)
	giro_concluido.emit(resultado)
	return resultado


func _sortear_item(caixa: String) -> Dictionary:
	var cfg: Dictionary = CAIXAS.get(caixa, {})
	var plus := _rolar_plus(cfg.get("plus_tabela", []))
	var raridade := _rolar_raridade(cfg)

	# Tenta gerar um item de equipamento na faixa; se falhar, entrega materiais
	var item := _gerar_item_equipamento(raridade, plus)
	if item.is_empty():
		item = _gerar_fallback_materiais(caixa)

	item["origem"] = "loteria"
	item["caixa"] = caixa
	item["plus"] = plus
	return {"ok": true, "tipo": "item", "item": item, "caixa": caixa}


func _rolar_plus(tabela: Array) -> int:
	if tabela.is_empty():
		return 0
	var total := 0.0
	for e in tabela:
		total += float(e[1])
	var roll := _rng.randf() * total
	var acc := 0.0
	for e in tabela:
		acc += float(e[1])
		if roll <= acc:
			return int(e[0])
	return int(tabela[-1][0])


func _rolar_raridade(cfg: Dictionary) -> String:
	var min_r := str(cfg.get("raridade_min", "comum"))
	var max_r := str(cfg.get("raridade_max", "raro"))
	# 10% de chance de puxar o topo da faixa
	if _rng.randf() * 100.0 < float(CHANCE_TOPO_PCT):
		return max_r
	return min_r


func _gerar_item_equipamento(raridade: String, plus: int) -> Dictionary:
	# Placeholder: gera um item genérico. Integração real com EquipmentManager/ItemFactory pode ser feita depois.
	var slots: Array[String] = ["capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira", "botas"]
	var slot: String = slots[_rng.randi() % slots.size()]
	var r_idx := _raridade_idx(raridade)
	var classe := "x"
	var save := _save()
	if save != null and save.get("save_data") is Dictionary and slot in ["arma", "secundaria"]:
		classe = str(save.save_data.get("classe", "x"))
	return {
		"id": "%s-%s-%d" % [slot, classe, r_idx],
		"slot": slot,
		"raridade": raridade,
		"r": r_idx,
		"plus": plus,
		"nome": "%s +%d (%s)" % [slot.capitalize(), plus, raridade.capitalize()],
		"origem": "loteria",
	}


func _raridade_idx(nome: String) -> int:
	match nome.strip_edges().to_lower():
		"refinado", "incomum", "raro":
			return 1
		"unico", "único":
			return 2
		"elite", "epico":
			return 3
		"super", "lendario":
			return 4
		"divino":
			return 5
		_:
			return 0


func _gerar_fallback_materiais(caixa: String) -> Dictionary:
	var idx := ["comum", "rara", "epica", "lendaria"].find(caixa)
	if idx < 0:
		idx = 0
	return {
		"tipo": "materiais",
		"pedras": SEM_ITEM_PEDRAS[idx],
		"materiais": SEM_ITEM_MATERIAIS[idx],
		"caixa": caixa,
	}


func _aplicar_jackpot(preco: int) -> Dictionary:
	var cristais := preco * 20
	var ouro := preco * 500
	var eco := _economy()
	_creditar_moeda(eco, "cristais", cristais)
	_creditar_moeda(eco, "ouro", ouro)
	_jackpots += 1
	_persistir()
	return {"ok": true, "tipo": "jackpot", "cristais": cristais, "ouro": ouro}


func _entregar(resultado: Dictionary) -> void:
	var save := _save()
	if save == null:
		return
	var sd: Dictionary = save.get("save_data") if save.has_method("get") else {}
	if not sd.has("lot"):
		sd["lot"] = []
	var lot: Array = sd["lot"]
	lot.append(resultado.get("item", {}))
	sd["lot"] = lot
	if save.has_method("store"):
		save.store()
	item_entregue.emit(resultado.get("item", {}))


var _save_override: Node = null
var _economy_override: Node = null
var _auto_store: bool = true
var _jackpots: int = 0
var _giros: int = 0


func configurar(save_ref: Node = null, eco_ref: Node = null) -> void:
	_save_override = save_ref
	_economy_override = eco_ref


func set_auto_store(enabled: bool) -> void:
	_auto_store = enabled


func set_seed(semente: int) -> void:
	_rng.seed = semente


func reset_estado() -> void:
	_jackpots = 0
	_giros = 0
	var save := _save()
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["lot"] = []
		save.save_data["loteria"] = serialize_loteria()


func serialize_lot(save_ref: Node = null) -> Array:
	var save := save_ref if save_ref != null else _save()
	if save == null or not (save.get("save_data") is Dictionary):
		return []
	return sanitizar_lot(save.save_data.get("lot", []))


func serialize_loteria() -> Dictionary:
	return {"jackpots": maxi(0, _jackpots), "giros": maxi(0, _giros)}


func deserialize_save(lot_raw: Variant, loteria_raw: Variant, save_ref: Node = null) -> void:
	var save := save_ref if save_ref != null else _save()
	var lot := sanitizar_lot(lot_raw)
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["lot"] = lot
	_jackpots = 0
	_giros = 0
	if loteria_raw is Dictionary:
		_jackpots = maxi(0, int((loteria_raw as Dictionary).get("jackpots", 0)))
		_giros = maxi(0, int((loteria_raw as Dictionary).get("giros", 0)))
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["loteria"] = serialize_loteria()


func sanitizar_lot(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for item in raw:
		if not (item is Dictionary):
			continue
		var it: Dictionary = (item as Dictionary).duplicate(true)
		if it.has("plus"):
			it["plus"] = clampi(int(it.get("plus", 0)), 0, 20)
		out.append(it)
	return out


func _persistir() -> void:
	var save := _save()
	if save == null:
		return
	if save.get("save_data") is Dictionary:
		save.save_data["loteria"] = serialize_loteria()
	if _auto_store and save.has_method("store"):
		save.store()


func _economy() -> Node:
	if _economy_override != null:
		return _economy_override
	var t := Engine.get_main_loop() as SceneTree
	if t == null or t.root == null:
		return null
	return t.root.get_node_or_null("EconomyManager")


func _save() -> Node:
	if _save_override != null:
		return _save_override
	var t := Engine.get_main_loop() as SceneTree
	if t == null or t.root == null:
		return null
	return t.root.get_node_or_null("SaveManager")


func _saldo_cristais(eco: Node) -> int:
	if eco == null:
		return 0
	if eco.has_method("get_balance"):
		return int(eco.get_balance("cristais"))
	if eco.has_method("saldo"):
		return int(eco.saldo("cristais"))
	return 0


func _gastar_cristais(eco: Node, preco: int, motivo: String) -> void:
	if eco == null:
		return
	if eco.has_method("spend"):
		eco.spend("cristais", preco, motivo)
	elif eco.has_method("gastar"):
		eco.gastar("cristais", preco, motivo)
	elif eco.has_method("debitar"):
		eco.debitar("cristais", preco)


func _creditar_moeda(eco: Node, moeda: String, qtd: int) -> void:
	if eco == null:
		return
	if eco.has_method("add"):
		eco.add(moeda, qtd, "loteria")
	elif eco.has_method("creditar"):
		eco.creditar(moeda, qtd)
	elif eco.has_method("adicionar"):
		eco.adicionar(moeda, qtd)
