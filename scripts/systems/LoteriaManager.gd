extends Node
class_name LoteriaManager
## Loteria v99 — giro real (pagamento + entrega).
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


func _saldo_cristais(eco: Node) -> int:
	if eco.has_method("get_balance"):
		return int(eco.get_balance("cristais"))
	if eco.has_method("saldo"):
		return int(eco.saldo("cristais"))
	return 0


var _girando: bool = false


func girar(caixa: String) -> Dictionary:
	if _girando:
		return {"ok": false, "motivo": "giro_em_andamento"}
	_girando = true
	var resultado := _girar(caixa)
	_girando = false
	return resultado


func _girar(caixa: String) -> Dictionary:
	var check := pode_girar(caixa)
	if not check.get("ok", false):
		if check.get("motivo") == "faltam_cristais":
			falta_cristais.emit(int(check.get("necessario", 0)), int(check.get("atual", 0)))
		return check

	var save := _save()
	if save == null:
		return {"ok": false, "motivo": "sem_save"}
	var preco := int(check.get("preco", 0))
	var eco := _economy()
	if eco == null:
		return {"ok": false, "motivo": "sem_economia"}

	# Pagamento transacional: não entrega prêmio se o débito falhar.
	var pagou := false
	if eco.has_method("spend"):
		var pagamento: Variant = eco.spend("cristais", preco, "loteria_" + caixa)
		pagou = pagamento is Dictionary and bool(pagamento.get("ok", false))
	elif eco.has_method("gastar"):
		var pagamento: Variant = eco.gastar("cristais", preco, "loteria_" + caixa)
		pagou = _operacao_ok(pagamento)
	elif eco.has_method("debitar"):
		var pagamento: Variant = eco.debitar("cristais", preco)
		pagou = _operacao_ok(pagamento)
	if not pagou:
		return {"ok": false, "motivo": "pagamento_falhou"}
	giro_iniciado.emit(caixa)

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


var _sequencia: int = 0

func _proximo_id() -> int:
	_sequencia += 1
	return _sequencia


func _gerar_item_equipamento(raridade: String, plus: int) -> Dictionary:
	# Placeholder: gera um item genérico. Integração real com EquipmentManager/ItemFactory pode ser feita depois.
	var slots := ["capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira", "botas"]
	var slot: String = slots[_rng.randi() % slots.size()]
	return {
		"id": "lot_%s_%d_%d" % [slot, Time.get_ticks_usec(), _proximo_id()],
		"slot": slot,
		"raridade": raridade,
		"plus": plus,
		"nome": "%s +%d (%s)" % [slot.capitalize(), plus, raridade.capitalize()],
		"origem": "loteria",
	}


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


func _operacao_ok(v: Variant) -> bool:
	if v is Dictionary:
		return bool(v.get("ok", false))
	if v is bool:
		return v
	return v == null


func _aplicar_jackpot(preco: int) -> Dictionary:
	var cristais := preco * 20
	var ouro := preco * 500
	var eco := _economy()
	var result := {"ok": true, "tipo": "jackpot", "cristais": cristais, "ouro": ouro}
	if eco != null:
		if eco.has_method("add_many"):
			var premio: Variant = eco.add_many({"cristais": cristais, "ouro": ouro}, "loteria_jackpot")
			if not (premio is Dictionary and bool(premio.get("ok", false))):
				eco.add("cristais", preco, "estorno_loteria_jackpot")
				result["ok"] = false
				result["motivo"] = "premio_falhou"
		elif eco.has_method("creditar"):
			eco.creditar("cristais", cristais)
			eco.creditar("ouro", ouro)
		elif eco.has_method("adicionar"):
			eco.adicionar("cristais", cristais)
			eco.adicionar("ouro", ouro)
	var save := _save()
	if save != null and save.has_method("store"):
		save.store()
	return result


static func limpar_lot(blob: Variant) -> Array:
	const Persist := preload("res://scripts/systems/PersistenciaUtils.gd")
	var out: Array = []
	if blob is Array:
		for item in blob:
			if item is Dictionary:
				var c: Dictionary = Persist.json_seguro(item)
				if c.has("plus") and not Persist.numero(c["plus"]):
					c["plus"] = 0
				elif c.has("plus"):
					c["plus"] = Persist.inteiro(c["plus"])
				for k in ["id", "nome", "slot", "raridade", "origem", "caixa", "tipo"]:
					if c.has(k) and not (c[k] is String):
						c.erase(k)
				out.append(c)
	return out


func serialize(save_override: Node = null) -> Array:
	var save: Node = save_override if save_override != null else _save()
	if save == null:
		return []
	return limpar_lot(save.save_data.get("lot", []))


func deserialize(blob: Variant, save_override: Node = null) -> Array:
	var save: Node = save_override if save_override != null else _save()
	var clean := limpar_lot(blob)
	if save != null:
		save.save_data["lot"] = clean
	return clean.duplicate(true)


func _entregar(resultado: Dictionary) -> void:
	var save := _save()
	if save == null:
		return
	var lot := serialize(save)
	lot.append((resultado.get("item", {}) as Dictionary).duplicate(true))
	save.save_data["lot"] = lot
	if save.has_method("store"):
		save.store()
	item_entregue.emit(resultado.get("item", {}))


func _economy() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	if t == null:
		return null
	return t.root.get_node_or_null("EconomyManager")


func _save() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	if t == null:
		return null
	return t.root.get_node_or_null("SaveManager")
