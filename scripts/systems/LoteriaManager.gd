extends Node
class_name LoteriaManager
# Loteria v99 — 4 caixas, cristais, faixa de raridade, + do item, jackpot e save.lot.
# Lê data/loteria.json. Sem autoload: LoteriaManager.obter() / instancia().
# Não altera SaveManager, ForgeManager, project.godot nem UI.
#
# Persistência (adaptador; SaveManager.gd não é editado neste PR):
# SaveManager.load_save faz merge das chaves do disco e _sanitize não apaga extras.
# SaveManager.store grava save_data inteiro.
# - save.lot: estoque de itens da loteria (v99 seção 6)
# - save.loteria: histórico, pendências de giro pago e metadados
# Unir depois no SaveManager: DEFAULTS.lot = [], DEFAULTS.loteria = {},
# e sanitizar os dois blocos. Até lá o adaptador cria as chaves sob demanda.
# serialize()/deserialize() cobrem os dois blocos.

signal sorteio_feito(resultado: Dictionary)
signal premio_resgatado(premio: Dictionary)
signal pagamento_feito(caixa_id: String, custos: Dictionary, saldos: Dictionary)
signal pity_ativado(raridade: String, premio: Dictionary)
signal sem_saldo(custos: Dictionary, faltando: Dictionary)
signal limite_atingido(limite: int, usado: int, pedido: int)

const DATA_PATH := "res://data/loteria.json"
const SAVE_KEY := "loteria"
const LOT_KEY := "lot"

static var _instancia: LoteriaManager = null

var data: Dictionary = {}
var _loaded: bool = false
var _rng := RandomNumberGenerator.new()
var _seed_fixa: int = -1
var _now_unix: int = -1
var _auto_store: bool = true
var _save_override: Node = null
var _economy_override: Node = null
var _inventory_override: Node = null
var _forcar_sem_item: bool = false
var _estado_mem: Dictionary = {}
var _lot_mem: Array = []


func _ready() -> void:
	_instancia = self
	if _seed_fixa < 0:
		_rng.randomize()
	load_data()
	garantir_estado()


static func obter() -> LoteriaManager:
	return instancia()


static func instancia() -> LoteriaManager:
	if _instancia != null and is_instance_valid(_instancia):
		_instancia.load_data()
		return _instancia
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null:
		var existente := arvore.root.get_node_or_null("LoteriaSys")
		if existente != null and existente.has_method("sortear") and existente.has_method("caixa"):
			_instancia = existente
			_instancia.load_data()
			return _instancia
	var no := LoteriaManager.new()
	no.name = "LoteriaSys"
	_instancia = no
	no.load_data()
	if arvore != null and arvore.root != null:
		if arvore.root.is_inside_tree():
			arvore.root.add_child(no)
		else:
			arvore.root.add_child.call_deferred(no)
	return no


static func registrar(no: LoteriaManager) -> void:
	_instancia = no
	if no != null:
		no.load_data()


func configurar(save: Node = null, economia: Node = null, inventario: Node = null) -> void:
	_save_override = save
	_economy_override = economia
	_inventory_override = inventario


func load_data() -> void:
	data = _read_json(DATA_PATH)
	_loaded = true


func reload_config() -> void:
	load_data()


func set_seed(seed_value: int) -> void:
	_seed_fixa = seed_value
	_rng.seed = seed_value


func clear_seed() -> void:
	_seed_fixa = -1
	_rng.randomize()


func set_now_unix(ts: int) -> void:
	_now_unix = ts


func clear_now_override() -> void:
	_now_unix = -1


func now_unix() -> int:
	if _now_unix >= 0:
		return _now_unix
	var eco := _economy()
	if eco != null and eco.has_method("now_unix"):
		return int(eco.now_unix())
	return int(Time.get_unix_time_from_system())


func set_auto_store(enabled: bool) -> void:
	_auto_store = enabled


func set_forcar_sem_item(ativo: bool) -> void:
	_forcar_sem_item = ativo


func caixas() -> Array:
	_ensure_ready()
	var raw: Variant = data.get("caixas", [])
	return raw.duplicate(true) if raw is Array else []


func caixa(caixa_id: String) -> Dictionary:
	for c in caixas():
		if c is Dictionary and str(c.get("id", "")) == caixa_id:
			return c
	return {}


func tipos() -> Dictionary:
	# Alias para o Visual: as 4 caixas v99 são os tipos de sorteio.
	var out: Dictionary = {}
	for c in caixas():
		if c is Dictionary:
			out[str(c.get("id", ""))] = c
	return out


func custo_de(caixa_id: String, quantidade: int = 1) -> Dictionary:
	var def := caixa(caixa_id)
	if def.is_empty() or quantidade <= 0:
		return {}
	return {"cristais": int(def.get("preco_cristais", 0)) * quantidade}


func jackpot_de(caixa_id: String) -> Dictionary:
	var def := caixa(caixa_id)
	if def.is_empty():
		return {}
	var preco := int(def.get("preco_cristais", 0))
	var jack: Dictionary = data.get("jackpot", {}) if data.get("jackpot", {}) is Dictionary else {}
	return {
		"cristais": preco * int(jack.get("cristais_mult", 20)),
		"ouro": preco * int(jack.get("ouro_mult", 500)),
	}


func tabela_plus(caixa_id: String) -> Array:
	var def := caixa(caixa_id)
	var raw: Variant = def.get("plus", [])
	return raw.duplicate(true) if raw is Array else []


func chances_plus(caixa_id: String) -> Dictionary:
	var out: Dictionary = {}
	for row in tabela_plus(caixa_id):
		if row is Dictionary:
			out[str(int(row.get("plus", 0)))] = float(row.get("pct", 0.0))
	return out


func chances_raridade(caixa_id: String) -> Dictionary:
	var def := caixa(caixa_id)
	if def.is_empty():
		return {}
	var r_min := int(def.get("r_min", 0))
	var r_max := int(def.get("r_max", 0))
	var topo_pct := float(data.get("LOTERIA_CHANCE_TOPO_PCT", 10))
	var out: Dictionary = {}
	if r_max <= r_min:
		out[str(r_max)] = 100.0
		return out
	var baixos := r_max - r_min
	var resto := 100.0 - topo_pct
	for r in range(r_min, r_max):
		out[str(r)] = resto / float(baixos)
	out[str(r_max)] = topo_pct
	return out


func catalogo_itens(caixa_id: String, classe: String = "") -> Array:
	var def := caixa(caixa_id)
	if def.is_empty() or _forcar_sem_item:
		return []
	var cls := classe if classe != "" else _classe_jogador()
	var r_min := int(def.get("r_min", 0))
	var r_max := int(def.get("r_max", 0))
	var out: Array = []
	for slot in _slots():
		if not (slot is Dictionary):
			continue
		var usa_classe := bool(slot.get("classe", false))
		var chave := cls if usa_classe else "x"
		for r in range(r_min, r_max + 1):
			out.append(_montar_item(slot, chave, r, 0))
	return out


func estoque() -> Array:
	_ensure_ready()
	return adaptador_ler_lot()


func adaptador_garantir() -> void:
	# Cria save.lot e save.loteria se o SaveManager ainda não as declara.
	_ensure_ready()
	_bloco()
	_lot()


func adaptador_ler_lot() -> Array:
	_ensure_ready()
	return _lot().duplicate(true)


func adaptador_gravar_lot(itens: Array) -> void:
	_ensure_ready()
	_gravar_lot(itens.duplicate(true))
	_persistir()


func adaptador_ler_meta() -> Dictionary:
	_ensure_ready()
	return _bloco().duplicate(true)


func giros_pagos(caixa_id: String) -> int:
	_ensure_ready()
	var pend: Dictionary = _bloco().get("pendentes", {}) if _bloco().get("pendentes", {}) is Dictionary else {}
	return maxi(0, int(pend.get(caixa_id, 0)))


func historico(limit: int = 20) -> Array:
	_ensure_ready()
	var hist: Array = _bloco().get("historico", []) if _bloco().get("historico", []) is Array else []
	if limit <= 0 or hist.size() <= limit:
		return hist.duplicate(true)
	return hist.slice(hist.size() - limit, hist.size())


func estado() -> Dictionary:
	_ensure_ready()
	return {
		"historico": historico(int(data.get("historico_max", 40))),
		"estoque": estoque(),
		"saldos": _saldos(),
	}


func pode_sortear(caixa_id: String, quantidade: int = 1) -> Dictionary:
	_ensure_ready()
	var def := caixa(caixa_id)
	if def.is_empty():
		return _fail("Caixa inexistente", {"reason": "tipo"})
	if quantidade <= 0:
		return _fail("Quantidade deve ser positiva", {"reason": "tipo"})
	var custos := custo_de(caixa_id, quantidade)
	var eco := _economy()
	if eco == null or not eco.has_method("can_afford"):
		return _fail("EconomyManager ausente", {"reason": "economia"})
	if not bool(eco.can_afford(custos)):
		var faltando: Dictionary = eco.missing_for(custos) if eco.has_method("missing_for") else {}
		return _fail("Saldo insuficiente", {"reason": "saldo", "custos": custos, "faltando": faltando})
	return _ok("Pode sortear", {"custos": custos, "quantidade": quantidade})


func pagar(caixa_id: String, quantidade: int = 1) -> Dictionary:
	# Debita cristais pelo EconomyManager e reserva giros para o Visual.
	_ensure_ready()
	var check := pode_sortear(caixa_id, quantidade)
	if not bool(check.get("ok", false)):
		if str(check.get("reason", "")) == "saldo":
			sem_saldo.emit(check.get("custos", {}), check.get("faltando", {}))
		return check
	var custos := custo_de(caixa_id, quantidade)
	var eco := _economy()
	var spend_res: Dictionary = eco.spend_many(custos, "loteria:%s" % caixa_id)
	if not bool(spend_res.get("ok", false)):
		sem_saldo.emit(custos, spend_res.get("faltando", {}))
		return _fail("Saldo insuficiente", {"reason": "saldo", "custos": custos, "faltando": spend_res.get("faltando", {})})
	_add_pendente(caixa_id, quantidade)
	_persistir()
	var saldos := _saldos()
	pagamento_feito.emit(caixa_id, custos.duplicate(true), saldos.duplicate(true))
	return _ok("Pagamento concluído", {
		"caixa": caixa_id,
		"quantidade": quantidade,
		"custos": custos,
		"giros_pagos": giros_pagos(caixa_id),
		"saldos": saldos,
	})


func girar(caixa_id: String) -> Dictionary:
	# Consome 1 giro já pago, sorteia e entrega o prêmio.
	_ensure_ready()
	if caixa(caixa_id).is_empty():
		return _fail("Caixa inexistente", {"reason": "tipo"})
	if giros_pagos(caixa_id) <= 0:
		return _fail("Nenhum giro pago para esta caixa", {"reason": "pagamento"})
	var snap := _capturar()
	_add_pendente(caixa_id, -1)
	var rolado := _rolar_caixa(caixa_id)
	if rolado.is_empty():
		_restaurar(snap)
		return _fail("Falha ao sortear")
	var grant := entregar_premio(rolado)
	if not bool(grant.get("ok", false)):
		_restaurar(snap)
		return grant
	var premio: Dictionary = grant.get("premio", rolado)
	_registrar_historico(caixa_id, custo_de(caixa_id, 1), [premio])
	_persistir()
	var resultado := _ok("Giro concluído", {
		"caixa": caixa_id,
		"premio": premio,
		"giros_pagos": giros_pagos(caixa_id),
		"estoque": estoque(),
		"saldos": _saldos(),
	})
	sorteio_feito.emit(resultado)
	return resultado


func entregar_premio(premio: Dictionary) -> Dictionary:
	_ensure_ready()
	var grant := _resgatar(premio)
	if not bool(grant.get("ok", false)):
		return grant
	var entregue: Dictionary = grant.get("premio", premio)
	premio_resgatado.emit(entregue)
	if str(entregue.get("tipo", "")) == "jackpot":
		pity_ativado.emit("jackpot", entregue)
	_persistir()
	return grant


func sortear(caixa_id: String = "comum") -> Dictionary:
	return sortear_varios(caixa_id, 1)


func sortear_varios(caixa_id: String, quantidade: int = 10) -> Dictionary:
	_ensure_ready()
	var snap := _capturar()
	var pago := pagar(caixa_id, quantidade)
	if not bool(pago.get("ok", false)):
		return pago
	var premios: Array = []
	for _i in quantidade:
		var giro := girar(caixa_id)
		if not bool(giro.get("ok", false)):
			_restaurar(snap)
			return giro
		premios.append(giro.get("premio", {}))
	var resultado := _ok("Sorteio concluído", {
		"caixa": caixa_id,
		"tipo": caixa_id,
		"quantidade": quantidade,
		"custos": pago.get("custos", {}),
		"premios": premios,
		"premio": premios[0] if premios.size() == 1 else {},
		"estoque": estoque(),
		"saldos": _saldos(),
	})
	return resultado


func simular_plus(caixa_id: String, amostras: int, seed_value: int) -> Dictionary:
	_ensure_ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var contagem: Dictionary = {}
	for row in tabela_plus(caixa_id):
		if row is Dictionary:
			contagem[str(int(row.get("plus", 0)))] = 0
	var n := maxi(0, amostras)
	for _i in n:
		var plus := _rolar_plus(caixa_id, rng)
		var key := str(plus)
		contagem[key] = int(contagem.get(key, 0)) + 1
	return {"caixa": caixa_id, "amostras": n, "seed": seed_value, "contagem": contagem, "chances": chances_plus(caixa_id)}


func simular_raridade(caixa_id: String, amostras: int, seed_value: int) -> Dictionary:
	_ensure_ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var contagem: Dictionary = {}
	var n := maxi(0, amostras)
	for _i in n:
		var r := _rolar_raridade(caixa_id, rng)
		var key := str(r)
		contagem[key] = int(contagem.get(key, 0)) + 1
	return {"caixa": caixa_id, "amostras": n, "seed": seed_value, "contagem": contagem, "chances": chances_raridade(caixa_id)}


func simular_jackpot(amostras: int, seed_value: int) -> Dictionary:
	_ensure_ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var hits := 0
	var n := maxi(0, amostras)
	var pct := float(data.get("LOTERIA_PREMIO_MAXIMO_PCT", 1))
	for _i in n:
		if rng.randf() * 100.0 < pct:
			hits += 1
	return {"amostras": n, "seed": seed_value, "jackpots": hits, "pct": pct}


func validar_config() -> Dictionary:
	_ensure_ready()
	var erros: Array[String] = []
	if data.is_empty():
		erros.append("data/loteria.json ausente ou inválido")
	if caixas().size() != 4:
		erros.append("a loteria v99 precisa de 4 caixas")
	for c in caixas():
		if not (c is Dictionary):
			erros.append("caixa inválida")
			continue
		var cid := str(c.get("id", ""))
		if int(c.get("preco_cristais", 0)) <= 0:
			erros.append("preço inválido em %s" % cid)
		var soma := 0.0
		for row in c.get("plus", []):
			if row is Dictionary:
				soma += float(row.get("pct", 0.0))
		if absf(soma - 100.0) > 0.05:
			erros.append("distribuição de + de %s soma %.2f" % [cid, soma])
	if erros.is_empty():
		return _ok("Configuração válida", {"caixas": caixas().size()})
	return _fail("Configuração inválida", {"erros": erros})


func serialize() -> Dictionary:
	_ensure_ready()
	return {
		"loteria": _bloco().duplicate(true),
		"lot": _lot().duplicate(true),
	}


func deserialize(bloco: Dictionary) -> void:
	_ensure_ready()
	if bloco.get("loteria", null) is Dictionary:
		_gravar_bloco((bloco["loteria"] as Dictionary).duplicate(true))
	elif bloco.get("historico", null) is Array:
		var atual := _bloco()
		atual["historico"] = (bloco["historico"] as Array).duplicate(true)
		_gravar_bloco(atual)
	if bloco.get("lot", null) is Array:
		_gravar_lot((bloco["lot"] as Array).duplicate(true))


func reset_estado() -> void:
	_ensure_ready()
	_gravar_bloco(_bloco_vazio())
	_gravar_lot([])
	_persistir()


func garantir_estado() -> void:
	_ensure_ready()
	_bloco()
	_lot()


# ---------------------------------------------------------------- interno

func _ensure_ready() -> void:
	if not _loaded:
		load_data()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("LoteriaManager: arquivo ausente " + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _ok(msg: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": true, "success": true, "msg": msg}
	for k in extra:
		out[k] = extra[k]
	return out


func _fail(msg: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "success": false, "msg": msg}
	for k in extra:
		out[k] = extra[k]
	return out


func _save() -> Node:
	if _save_override != null:
		return _save_override
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/SaveManager")


func _economy() -> Node:
	if _economy_override != null:
		return _economy_override
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/EconomyManager")


func _inventory() -> Node:
	if _inventory_override != null:
		return _inventory_override
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/InventorySys")


func _bloco_vazio() -> Dictionary:
	return {"versao": 1, "historico": [], "pendentes": {}}


func _bloco() -> Dictionary:
	var save := _save()
	if save == null:
		if _estado_mem.is_empty():
			_estado_mem = _bloco_vazio()
		if not (_estado_mem.get("historico", null) is Array):
			_estado_mem["historico"] = []
		if not (_estado_mem.get("pendentes", null) is Dictionary):
			_estado_mem["pendentes"] = {}
		return _estado_mem
	if not (save.save_data.get(SAVE_KEY, null) is Dictionary):
		save.save_data[SAVE_KEY] = _bloco_vazio()
	var bloco: Dictionary = save.save_data[SAVE_KEY]
	if not (bloco.get("historico", null) is Array):
		bloco["historico"] = []
	if not (bloco.get("pendentes", null) is Dictionary):
		bloco["pendentes"] = {}
	bloco["versao"] = 1
	return bloco


func _gravar_bloco(bloco: Dictionary) -> void:
	if not (bloco.get("historico", null) is Array):
		bloco["historico"] = []
	if not (bloco.get("pendentes", null) is Dictionary):
		bloco["pendentes"] = {}
	bloco["versao"] = 1
	var save := _save()
	if save == null:
		_estado_mem = bloco
		return
	save.save_data[SAVE_KEY] = bloco


func _lot() -> Array:
	var save := _save()
	if save == null:
		return _lot_mem
	if not (save.save_data.get(LOT_KEY, null) is Array):
		save.save_data[LOT_KEY] = []
	return save.save_data[LOT_KEY]


func _add_pendente(caixa_id: String, delta: int) -> void:
	var bloco := _bloco()
	var pend: Dictionary = bloco.get("pendentes", {})
	pend[caixa_id] = maxi(0, int(pend.get(caixa_id, 0)) + delta)
	bloco["pendentes"] = pend


func _gravar_lot(itens: Array) -> void:
	var save := _save()
	if save == null:
		_lot_mem = itens
		return
	save.save_data[LOT_KEY] = itens


func _slots() -> Array:
	var raw: Variant = data.get("slots", [])
	return raw if raw is Array else []


func _classe_jogador() -> String:
	var save := _save()
	var cls := "warrior"
	if save != null:
		cls = str(save.save_data.get("classe", "warrior")).strip_edges().to_lower()
	var classes: Variant = data.get("classes", [])
	if classes is Array and classes.has(cls):
		return cls
	return "warrior"


func _raridade_def(r: int) -> Dictionary:
	for row in data.get("raridades_sorteaveis", []):
		if row is Dictionary and int(row.get("r", -1)) == r:
			return row
	return {"r": r, "id": "comum", "nome": "Comum"}


func _sufixo(r: int) -> String:
	var suf: Variant = data.get("sufixos", [])
	if suf is Array and r >= 0 and r < suf.size():
		return str(suf[r])
	return ""


func _nome_item(slot: Dictionary, chave: String, r: int) -> String:
	var slot_id := str(slot.get("id", ""))
	var base := str(slot.get("nome", slot_id))
	if slot_id == "arma" or slot_id == "secundaria":
		var armas: Dictionary = data.get("armas_classe", {}) if data.get("armas_classe", {}) is Dictionary else {}
		if armas.has(chave):
			base = str(armas[chave])
			if slot_id == "secundaria":
				base = "%s secundária" % base
	var suf := _sufixo(r)
	if suf == "":
		return base
	return "%s %s" % [base, suf]


func _stats_item(slot: Dictionary, plus: int) -> Dictionary:
	var base: Dictionary = slot.get("stats", {}) if slot.get("stats", {}) is Dictionary else {}
	var flat: Dictionary = data.get("stats_flat", {}) if data.get("stats_flat", {}) is Dictionary else {}
	var out: Dictionary = {}
	for k in base:
		var b := float(base[k])
		var f := float(flat.get(k, 0))
		# v99 seção 2.3, evo 0: round((base + round(base*0.08*plus) + flat*plus) * 1)
		out[str(k)] = int(round(b + round(b * 0.08 * float(plus)) + f * float(plus)))
	return out


func _montar_item(slot: Dictionary, chave: String, r: int, plus: int) -> Dictionary:
	var rar := _raridade_def(r)
	var slot_id := str(slot.get("id", ""))
	return {
		"id": "%s-%s-%d" % [slot_id, chave, r],
		"nome": _nome_item(slot, chave, r),
		"slot": slot_id,
		"classe": chave,
		"r": r,
		"raridade": str(rar.get("nome", "Comum")),
		"raridade_id": str(rar.get("id", "comum")),
		"forge": plus,
		"plus": plus,
		"sockets": 0,
		"gems": [],
		"qualidade": 0,
		"stats": _stats_item(slot, plus),
		"stats_base": (slot.get("stats", {}) as Dictionary).duplicate(true) if slot.get("stats", {}) is Dictionary else {},
	}


func _rolar_caixa(caixa_id: String) -> Dictionary:
	var jack_pct := float(data.get("LOTERIA_PREMIO_MAXIMO_PCT", 1))
	if _rng.randf() * 100.0 < jack_pct:
		var jack := jackpot_de(caixa_id)
		return {
			"tipo": "jackpot",
			"caixa": caixa_id,
			"nome": "Prêmio máximo",
			"cristais": int(jack.get("cristais", 0)),
			"ouro": int(jack.get("ouro", 0)),
		}
	var pool := catalogo_itens(caixa_id)
	if pool.is_empty():
		return _premio_fallback(caixa_id)
	var r := _rolar_raridade(caixa_id, _rng)
	var candidatos: Array = []
	for it in pool:
		if it is Dictionary and int(it.get("r", -1)) == r:
			candidatos.append(it)
	if candidatos.is_empty():
		return _premio_fallback(caixa_id)
	var escolhido: Dictionary = candidatos[_rng.randi_range(0, candidatos.size() - 1)]
	var plus := _rolar_plus(caixa_id, _rng)
	var slot := _slot_por_id(str(escolhido.get("slot", "")))
	var item := _montar_item(slot, str(escolhido.get("classe", "x")), r, plus)
	return {
		"tipo": "item",
		"caixa": caixa_id,
		"item": item,
		"id": str(item.get("id", "")),
		"nome": str(item.get("nome", "")),
		"r": r,
		"raridade": str(item.get("raridade", "")),
		"plus": plus,
	}


func _premio_fallback(caixa_id: String) -> Dictionary:
	var def := caixa(caixa_id)
	var idx := int(def.get("indice", 0))
	var pedras: Array = data.get("LOTERIA_SEM_ITEM_PEDRAS", [3, 2, 2, 2])
	var mats: Array = data.get("LOTERIA_SEM_ITEM_MATERIAIS", [1, 2, 4, 8])
	var ids: Array = data.get("LOTERIA_SEM_ITEM_MATERIAIS_IDS", ["broca", "selo", "selo", "perola"])
	var q_pedra := int(pedras[idx]) if idx >= 0 and idx < pedras.size() else 0
	var q_mat := int(mats[idx]) if idx >= 0 and idx < mats.size() else 0
	var mat_id := str(ids[idx]) if idx >= 0 and idx < ids.size() else "broca"
	return {
		"tipo": "fallback",
		"caixa": caixa_id,
		"nome": "Compensação sem item",
		"pedra_id": str(data.get("pedra_fallback_id", "pedra")),
		"pedras": q_pedra,
		"material_id": mat_id,
		"materiais": q_mat,
	}


func _slot_por_id(slot_id: String) -> Dictionary:
	for slot in _slots():
		if slot is Dictionary and str(slot.get("id", "")) == slot_id:
			return slot
	return {"id": slot_id, "nome": slot_id, "stats": {}, "classe": false}


func _rolar_raridade(caixa_id: String, rng: RandomNumberGenerator) -> int:
	var def := caixa(caixa_id)
	var r_min := int(def.get("r_min", 0))
	var r_max := int(def.get("r_max", 0))
	if r_max <= r_min:
		return r_max
	var topo_pct := float(data.get("LOTERIA_CHANCE_TOPO_PCT", 10))
	if rng.randf() * 100.0 < topo_pct:
		return r_max
	return rng.randi_range(r_min, r_max - 1)


func _rolar_plus(caixa_id: String, rng: RandomNumberGenerator) -> int:
	var rows := tabela_plus(caixa_id)
	var total := 0.0
	for row in rows:
		if row is Dictionary:
			total += float(row.get("pct", 0.0))
	if total <= 0.0:
		return 0
	var roll := rng.randf() * total
	var acc := 0.0
	var ultimo := 0
	for row in rows:
		if not (row is Dictionary):
			continue
		acc += float(row.get("pct", 0.0))
		ultimo = int(row.get("plus", 0))
		if roll <= acc:
			return ultimo
	return ultimo


func _resgatar(premio: Dictionary) -> Dictionary:
	var tipo := str(premio.get("tipo", ""))
	var packed := premio.duplicate(true)
	if tipo == "jackpot":
		var eco := _economy()
		if eco == null or not eco.has_method("add_many"):
			return _fail("EconomyManager ausente para o jackpot")
		var ganhos := {"cristais": int(premio.get("cristais", 0)), "ouro": int(premio.get("ouro", 0))}
		var add_res: Dictionary = eco.add_many(ganhos, "loteria_jackpot")
		if not bool(add_res.get("ok", false)):
			return add_res
		packed["resgate"] = ganhos
		return _ok("Jackpot resgatado", {"premio": packed})
	if tipo == "item":
		var item: Dictionary = premio.get("item", {}) if premio.get("item", {}) is Dictionary else {}
		if item.is_empty():
			return _fail("Item sorteado inválido")
		var lot := _lot()
		lot.append(item.duplicate(true))
		_gravar_lot(lot)
		packed["resgate"] = {"tipo": "lot", "id": str(item.get("id", ""))}
		return _ok("Item enviado para save.lot", {"premio": packed})
	if tipo == "fallback":
		if not _add_material(str(premio.get("pedra_id", "pedra")), int(premio.get("pedras", 0))):
			return _fail("Falha ao resgatar pedras")
		if not _add_material(str(premio.get("material_id", "")), int(premio.get("materiais", 0))):
			return _fail("Falha ao resgatar materiais")
		packed["resgate"] = {
			"pedra": int(premio.get("pedras", 0)),
			"material_id": str(premio.get("material_id", "")),
			"materiais": int(premio.get("materiais", 0)),
		}
		return _ok("Fallback resgatado", {"premio": packed})
	return _fail("Tipo de prêmio desconhecido")


func _add_material(mat_id: String, qtd: int) -> bool:
	if qtd <= 0:
		return true
	var save := _save()
	if save == null or mat_id == "":
		return false
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	var mats: Dictionary = save.save_data["mat"]
	mats[mat_id] = int(mats.get(mat_id, 0)) + qtd
	if mat_id == "pedra" or mat_id == "pedra_1":
		if mat_id == "pedra_1":
			mats["pedra"] = int(mats.get("pedra", 0)) + qtd
		mats["pedra_1"] = int(mats.get("pedra", 0))
	save.save_data["mat"] = mats
	return true


func _registrar_historico(caixa_id: String, custos: Dictionary, premios: Array) -> void:
	var bloco := _bloco()
	var hist: Array = bloco.get("historico", [])
	var resumo: Array = []
	for p in premios:
		if p is Dictionary:
			resumo.append({
				"tipo": str(p.get("tipo", "")),
				"id": str(p.get("id", p.get("nome", ""))),
				"nome": str(p.get("nome", "")),
				"raridade": str(p.get("raridade", "")),
				"plus": int(p.get("plus", 0)),
			})
	hist.append({
		"ts": now_unix(),
		"caixa": caixa_id,
		"custos": custos.duplicate(true),
		"premios": resumo,
	})
	var cap := int(data.get("historico_max", 40))
	while hist.size() > cap:
		hist.pop_front()
	bloco["historico"] = hist


func _capturar() -> Dictionary:
	var save := _save()
	var snap := {"save": {}, "loteria": _bloco().duplicate(true), "lot": _lot().duplicate(true)}
	if save != null:
		snap["save"] = save.save_data.duplicate(true)
	return snap


func _restaurar(snap: Dictionary) -> void:
	var save := _save()
	if save != null and snap.get("save", null) is Dictionary:
		save.save_data = (snap["save"] as Dictionary).duplicate(true)
	_gravar_bloco((snap.get("loteria", _bloco_vazio()) as Dictionary).duplicate(true))
	_gravar_lot((snap.get("lot", []) as Array).duplicate(true))
	var eco := _economy()
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _saldos() -> Dictionary:
	var eco := _economy()
	if eco != null and eco.has_method("get_all_balances"):
		return eco.get_all_balances()
	return {}


func _persistir() -> void:
	var save := _save()
	if save != null:
		save.save_data[SAVE_KEY] = _bloco().duplicate(true)
		save.save_data[LOT_KEY] = _lot().duplicate(true)
	var eco := _economy()
	if eco != null and eco.has_method("persist_to_save"):
		eco.persist_to_save(false)
	if _auto_store:
		_store_save()


func _store_save() -> void:
	var save := _save()
	if save != null and save.has_method("store"):
		save.store()
