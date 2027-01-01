extends Node
# EconomyManager (autoload) — fonte única de saldo de moedas do mapa v99.
# Lê data/economia.json. Espelha saldos nos campos legados do SaveManager
# (ouro, cristais, jade, pb, esp, mat.*) para as chamadas antigas continuarem válidas.
# Sistemas que ainda mutam save_data.ouro são reconciliados na próxima operação.

signal saldo_mudou(moeda: String, novo: int, antigo: int)
signal compra_feita(item_id: String, quantidade: int, custos: Dictionary)
signal falta_saldo(custos: Dictionary, faltando: Dictionary)
signal conversao_feita(de: String, para: String, qtd_de: int, qtd_para: int)
signal loja_resetada(periodo: String)

const DATA_PATH := "res://data/economia.json"
const SAVE_KEY := "economia"

var data: Dictionary = {}
var _saldos: Dictionary = {}
var _now_unix: int = -1
var _loaded: bool = false
var _syncing: bool = false
var _auto_store: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reload_config()
	reload_from_save()


func reload_config() -> void:
	data = _read_json(DATA_PATH)
	_loaded = true


func set_now_unix(ts: int) -> void:
	_now_unix = ts


func clear_now_override() -> void:
	_now_unix = -1


func now_unix() -> int:
	if _now_unix >= 0:
		return _now_unix
	return int(Time.get_unix_time_from_system())


func set_auto_store(enabled: bool) -> void:
	_auto_store = enabled


func canonical_id(raw: String) -> String:
	var key := raw.strip_edges()
	if key == "":
		return ""
	var moedas: Dictionary = _moedas()
	if moedas.has(key):
		return key
	var aliases: Variant = data.get("aliases", {})
	if aliases is Dictionary and aliases.has(key):
		return str(aliases[key])
	var lower := key.to_lower()
	if moedas.has(lower):
		return lower
	if aliases is Dictionary:
		for ak in aliases:
			if str(ak).to_lower() == lower:
				return str(aliases[ak])
	return lower


func currency_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _moedas():
		out.append(str(k))
	out.sort()
	return out


func currency_def(moeda: String) -> Dictionary:
	var cid := canonical_id(moeda)
	var row: Variant = _moedas().get(cid, {})
	return row if row is Dictionary else {}


func is_premium(moeda: String) -> bool:
	return bool(currency_def(moeda).get("premium", false))


func get_balance(moeda: String) -> int:
	_ensure_ready()
	_pull_from_save()
	_maybe_reset_periods()
	var cid := canonical_id(moeda)
	if cid == "" or not _moedas().has(cid):
		return 0
	return int(_saldos.get(cid, 0))


func get_all_balances() -> Dictionary:
	_ensure_ready()
	_pull_from_save()
	var out: Dictionary = {}
	for cid in currency_ids():
		out[cid] = int(_saldos.get(cid, 0))
	return out


func get_ouro() -> int:
	return get_balance("ouro")


func get_jade() -> int:
	return get_balance("jade")


func get_cristais() -> int:
	return get_balance("cristais")


func add(moeda: String, amount: int, motivo: String = "add") -> Dictionary:
	return add_many({moeda: amount}, motivo)


func add_ouro(amount: int) -> Dictionary:
	return add("ouro", amount, "add_ouro")


func spend(moeda: String, amount: int, motivo: String = "spend") -> Dictionary:
	return spend_many({moeda: amount}, motivo)


func spend_ouro(amount: int) -> Dictionary:
	return spend("ouro", amount, "spend_ouro")


func can_afford(custos: Dictionary) -> bool:
	_ensure_ready()
	_pull_from_save()
	var parsed := _normalize_costs(custos)
	if not bool(parsed.get("ok", false)):
		return false
	var costs: Dictionary = parsed.get("custos", {})
	for cid in costs:
		if int(_saldos.get(cid, 0)) < int(costs[cid]):
			return false
	return true


func missing_for(custos: Dictionary) -> Dictionary:
	_ensure_ready()
	_pull_from_save()
	var parsed := _normalize_costs(custos)
	var costs: Dictionary = parsed.get("custos", {})
	var faltando: Dictionary = {}
	for cid in costs:
		var need := int(costs[cid])
		var have := int(_saldos.get(cid, 0))
		if have < need:
			faltando[cid] = need - have
	return faltando


func add_many(ganhos: Dictionary, motivo: String = "add") -> Dictionary:
	_ensure_ready()
	_pull_from_save()
	_maybe_reset_periods()
	var parsed := _normalize_costs(ganhos, true)
	if not bool(parsed.get("ok", false)):
		return _fail(str(parsed.get("msg", "Valores inválidos")))
	var amounts: Dictionary = parsed.get("custos", {})
	if amounts.is_empty():
		return _ok("Nada a adicionar", {"saldos": get_all_balances()})
	var before: Dictionary = _saldos.duplicate(true)
	for cid in amounts:
		var cap := _cap_of(cid)
		var nxt := int(_saldos.get(cid, 0)) + int(amounts[cid])
		if nxt > cap:
			_saldos = before
			return _fail("Saldo de %s excederia o limite %d" % [cid, cap])
		_saldos[cid] = nxt
	_commit_balances(before, motivo, "add", amounts)
	return _ok("Saldo atualizado", {"saldos": get_all_balances(), "delta": amounts})


func spend_many(custos: Dictionary, motivo: String = "spend") -> Dictionary:
	_ensure_ready()
	_pull_from_save()
	_maybe_reset_periods()
	var parsed := _normalize_costs(custos)
	if not bool(parsed.get("ok", false)):
		return _fail(str(parsed.get("msg", "Custos inválidos")))
	var costs: Dictionary = parsed.get("custos", {})
	if costs.is_empty():
		return _ok("Nada a gastar", {"saldos": get_all_balances()})
	var faltando := {}
	for cid in costs:
		var need := int(costs[cid])
		var have := int(_saldos.get(cid, 0))
		if have < need:
			faltando[cid] = need - have
	if not faltando.is_empty():
		falta_saldo.emit(costs.duplicate(true), faltando.duplicate(true))
		return _fail("Saldo insuficiente", {"faltando": faltando, "custos": costs})
	var before: Dictionary = _saldos.duplicate(true)
	for cid in costs:
		_saldos[cid] = int(_saldos.get(cid, 0)) - int(costs[cid])
		if int(_saldos[cid]) < 0:
			_saldos = before
			return _fail("Saldo ficaria negativo")
	_commit_balances(before, motivo, "spend", costs)
	return _ok("Custo debitado", {"saldos": get_all_balances(), "custos": costs})


func _destino_material(dst: String) -> bool:
	var mats: Variant = data.get("materiais_troca", {})
	return mats is Dictionary and (mats as Dictionary).has(dst)


func _creditar_material(mat_id: String, qtd: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("Sem save")
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	var mats: Dictionary = save.save_data["mat"]
	mats[mat_id] = maxi(0, int(mats.get(mat_id, 0))) + qtd
	if mat_id == "pedra":
		mats["pedra_1"] = int(mats.get("pedra", 0))
	return _ok("Material creditado", {"material": mat_id, "qtd": qtd})


func conversion_row(de: String, para: String) -> Dictionary:
	var src := canonical_id(de)
	var dst := canonical_id(para)
	var rows: Variant = data.get("conversoes", [])
	if rows is Array:
		for row in rows:
			if row is Dictionary and canonical_id(str(row.get("de", ""))) == src and canonical_id(str(row.get("para", ""))) == dst:
				return row
	return {}


func conversion_used_today(conv_id: String) -> int:
	_ensure_ready()
	_pull_from_save()
	_maybe_reset_periods()
	var eco := _eco_block()
	var conv: Dictionary = eco.get("conversoes", {})
	var uso: Dictionary = conv.get("uso", {}) if conv.get("uso", {}) is Dictionary else {}
	return int(uso.get(conv_id, 0))


func convert(de: String, para: String, quantidade_de: int) -> Dictionary:
	_ensure_ready()
	_pull_from_save()
	_maybe_reset_periods()
	var row := conversion_row(de, para)
	if row.is_empty():
		return _fail("Conversão inexistente")
	var precisa := int(row.get("precisa", 0))
	var produz := int(row.get("produz", 0))
	if precisa <= 0 or produz <= 0:
		return _fail("Taxa de conversão inválida")
	if quantidade_de <= 0:
		return _fail("Quantidade deve ser positiva")
	if quantidade_de % precisa != 0:
		return _fail("Quantidade deve ser múltiplo de %d" % precisa)
	var vezes := int(quantidade_de / precisa)
	var ganho := vezes * produz
	var conv_id := str(row.get("id", "%s_%s" % [canonical_id(de), canonical_id(para)]))
	var limite := int(row.get("limite_diario", 0))
	if limite > 0:
		var usado := conversion_used_today(conv_id)
		if usado + quantidade_de > limite:
			return _fail("Limite diário de conversão atingido", {
				"limite": limite,
				"usado": usado,
				"pedido": quantidade_de,
			})
	var src := canonical_id(de)
	var dst := canonical_id(para)
	var spend_res := spend_many({src: quantidade_de}, "conversao:%s" % conv_id)
	if not bool(spend_res.get("ok", false)):
		return spend_res
	var add_res: Dictionary
	if _moedas().has(dst):
		add_res = add_many({dst: ganho}, "conversao:%s" % conv_id)
	elif _destino_material(dst):
		add_res = _creditar_material(dst, ganho)
	else:
		add_res = _fail("Destino de conversão desconhecido: %s" % dst)
	if not bool(add_res.get("ok", false)):
		add_many({src: quantidade_de}, "estorno_conversao:%s" % conv_id)
		return add_res
	if limite > 0:
		_add_conversion_usage(conv_id, quantidade_de)
	_log_tx("conversao", {"de": src, "para": dst, "qtd_de": quantidade_de, "qtd_para": ganho, "id": conv_id})
	_persist_and_store()
	conversao_feita.emit(src, dst, quantidade_de, ganho)
	return _ok("Conversão concluída", {
		"de": src,
		"para": dst,
		"qtd_de": quantidade_de,
		"qtd_para": ganho,
		"saldos": get_all_balances(),
	})


func shop_catalog() -> Array:
	var loja: Variant = data.get("loja", {})
	if loja is Dictionary:
		var itens: Variant = loja.get("itens", [])
		return itens if itens is Array else []
	return []


func shop_item(item_id: String) -> Dictionary:
	for it in shop_catalog():
		if it is Dictionary and str(it.get("id", "")) == item_id:
			return it
	return {}


func shop_remaining(item_id: String) -> int:
	_ensure_ready()
	_pull_from_save()
	_maybe_reset_periods()
	var item := shop_item(item_id)
	if item.is_empty():
		return 0
	var limite: Dictionary = item.get("limite", {}) if item.get("limite", {}) is Dictionary else {}
	var periodo := str(limite.get("periodo", "nenhum"))
	var qtd := int(limite.get("qtd", 0))
	if periodo == "nenhum" or qtd <= 0:
		return 999999
	var bought := _shop_bought(item_id, periodo)
	return maxi(0, qtd - bought)


func buy_shop_item(item_id: String, quantidade: int = 1) -> Dictionary:
	_ensure_ready()
	_pull_from_save()
	_maybe_reset_periods()
	if quantidade <= 0:
		return _fail("Quantidade deve ser positiva")
	var item := shop_item(item_id)
	if item.is_empty():
		return _fail("Item da loja inexistente")
	var remaining := shop_remaining(item_id)
	if quantidade > remaining:
		return _fail("Limite de compra atingido", {"restante": remaining, "pedido": quantidade})
	var unit: Dictionary = item.get("precos", {}) if item.get("precos", {}) is Dictionary else {}
	var custos: Dictionary = {}
	for moeda in unit:
		custos[str(moeda)] = int(unit[moeda]) * quantidade
	if not can_afford(custos):
		var faltando := missing_for(custos)
		falta_saldo.emit(custos.duplicate(true), faltando.duplicate(true))
		return _fail("Saldo insuficiente", {"faltando": faltando, "custos": custos})
	var spend_res := spend_many(custos, "loja:%s" % item_id)
	if not bool(spend_res.get("ok", false)):
		return spend_res
	var grant := _grant_shop_delivery(item, quantidade)
	if not bool(grant.get("ok", false)):
		add_many(custos, "estorno_loja:%s" % item_id)
		return grant
	_register_shop_purchase(item, quantidade)
	_bump_shop_stat(quantidade)
	_log_tx("compra", {"item": item_id, "qtd": quantidade, "custos": custos})
	_persist_and_store()
	compra_feita.emit(item_id, quantidade, custos.duplicate(true))
	return _ok("Compra concluída", {
		"item": item_id,
		"quantidade": quantidade,
		"custos": custos,
		"restante": shop_remaining(item_id),
		"saldos": get_all_balances(),
	})


func history(limit: int = 20) -> Array:
	_ensure_ready()
	_pull_from_save()
	var eco := _eco_block()
	var hist: Array = eco.get("historico", []) if eco.get("historico", []) is Array else []
	if limit <= 0 or hist.size() <= limit:
		return hist.duplicate(true)
	return hist.slice(hist.size() - limit, hist.size())


func reload_from_save() -> void:
	_ensure_ready()
	_migrate_legacy_into_balances()
	_pull_from_save()
	_maybe_reset_periods()
	_write_balances_to_save()


func persist_to_save(_store_disk: bool = false) -> void:
	_ensure_ready()
	_pull_from_save()
	_write_balances_to_save()
	if _store_disk:
		_store_save()


func reset_economy() -> void:
	_ensure_ready()
	var save := _save()
	# O reset devolve moedas ao valor inicial e não apaga a mochila nem materiais que não são moeda.
	var inv_guard: Variant = null
	var mat_guard: Dictionary = {}
	if save != null:
		if save.save_data.get("inv", null) is Array:
			inv_guard = (save.save_data["inv"] as Array).duplicate(true)
		if save.save_data.get("mat", null) is Dictionary:
			mat_guard = (save.save_data["mat"] as Dictionary).duplicate(true)
	_saldos.clear()
	for cid in currency_ids():
		_saldos[cid] = int(currency_def(cid).get("inicial", 0))
	if save != null:
		save.save_data[SAVE_KEY] = _empty_eco_block()
	_write_balances_to_save()
	if save != null:
		if inv_guard is Array:
			save.save_data["inv"] = inv_guard
		if not mat_guard.is_empty():
			if not (save.save_data.get("mat", null) is Dictionary):
				save.save_data["mat"] = {}
			var mats: Dictionary = save.save_data["mat"]
			for chave in mat_guard:
				if not _material_e_moeda(str(chave)):
					mats[chave] = mat_guard[chave]
	_persist_and_store()


func _material_e_moeda(chave: String) -> bool:
	for cid in currency_ids():
		var pers: Dictionary = currency_def(cid).get("persistencia", {}) if currency_def(cid).get("persistencia", {}) is Dictionary else {}
		if str(pers.get("tipo", "")) == "mat" and str(pers.get("chave", cid)) == chave:
			return true
		if bool(pers.get("espelho_mat", false)) and str(pers.get("chave", cid)) == chave:
			return true
	return false


## Mapa 3.4: FRAG_PEDRA=5 e FRAG_PEROLA=40. destino = "pedra" ou "perola".
func trocar_fragmentos(destino: String, vezes: int = 1) -> Dictionary:
	var dst := destino.strip_edges().to_lower()
	if dst in ["pedra", "pedra_1", "pedra+1"]:
		dst = "pedra"
	elif dst in ["perola", "pérola"]:
		dst = "perola"
	else:
		return _fail("Destino de troca inválido")
	if vezes <= 0:
		return _fail("Quantidade deve ser positiva")
	var precisa := 5 if dst == "pedra" else 40
	return self.convert("frag", dst, precisa * vezes)


func migrate_save_dict(save_dict: Dictionary) -> Dictionary:
	# Usado pelos testes de migração sem disco. Não altera o SaveManager global.
	var snap := save_dict.duplicate(true)
	var fake_saldos := _balances_from_legacy(snap)
	snap[SAVE_KEY] = _empty_eco_block()
	snap[SAVE_KEY]["saldos"] = fake_saldos.duplicate(true)
	_apply_balances_to_dict(snap, fake_saldos)
	return snap


# ---------------------------------------------------------------- interno

func _ensure_ready() -> void:
	if not _loaded:
		reload_config()


func _moedas() -> Dictionary:
	var raw: Variant = data.get("moedas", {})
	return raw if raw is Dictionary else {}


func _cap_of(cid: String) -> int:
	return int(currency_def(cid).get("max", 999999999))


func _min_of(cid: String) -> int:
	return int(currency_def(cid).get("min", 0))


func _save() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/SaveManager")


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("EconomyManager: arquivo ausente " + path)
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


func _normalize_costs(raw: Dictionary, allow_empty_values: bool = false) -> Dictionary:
	var out: Dictionary = {}
	for k in raw:
		var cid := canonical_id(str(k))
		if cid == "" or not _moedas().has(cid):
			return {"ok": false, "msg": "Moeda desconhecida: %s" % str(k)}
		var amount := int(raw[k])
		if amount < 0:
			return {"ok": false, "msg": "Quantidade negativa não permitida"}
		if amount == 0 and not allow_empty_values:
			continue
		if amount == 0:
			continue
		out[cid] = int(out.get(cid, 0)) + amount
	return {"ok": true, "custos": out}


func _empty_eco_block() -> Dictionary:
	return {
		"versao": 1,
		"saldos": {},
		"loja": {
			"dia": "",
			"semana": "",
			"compras_dia": {},
			"compras_semana": {},
		},
		"conversoes": {
			"dia": "",
			"uso": {},
		},
		"historico": [],
	}


func _eco_block() -> Dictionary:
	var save := _save()
	if save == null:
		return _empty_eco_block()
	if not (save.save_data.get(SAVE_KEY, null) is Dictionary):
		save.save_data[SAVE_KEY] = _empty_eco_block()
	var eco: Dictionary = save.save_data[SAVE_KEY]
	if not (eco.get("saldos", null) is Dictionary):
		eco["saldos"] = {}
	if not (eco.get("loja", null) is Dictionary):
		eco["loja"] = _empty_eco_block()["loja"]
	if not (eco.get("conversoes", null) is Dictionary):
		eco["conversoes"] = _empty_eco_block()["conversoes"]
	if not (eco.get("historico", null) is Array):
		eco["historico"] = []
	var loja: Dictionary = eco["loja"]
	if not (loja.get("compras_dia", null) is Dictionary):
		loja["compras_dia"] = {}
	if not (loja.get("compras_semana", null) is Dictionary):
		loja["compras_semana"] = {}
	var conv: Dictionary = eco["conversoes"]
	if not (conv.get("uso", null) is Dictionary):
		conv["uso"] = {}
	return eco


func _legacy_value(sd: Dictionary, cid: String) -> int:
	var def := currency_def(cid)
	var pers: Dictionary = def.get("persistencia", {}) if def.get("persistencia", {}) is Dictionary else {}
	var tipo := str(pers.get("tipo", "economia"))
	var chave := str(pers.get("chave", cid))
	if tipo == "topo":
		var top := maxi(0, int(sd.get(chave, 0)))
		if bool(pers.get("espelho_mat", false)):
			var mats: Dictionary = sd.get("mat", {}) if sd.get("mat", {}) is Dictionary else {}
			var mat_v := maxi(0, int(mats.get(chave, 0)))
			# Sem saldos migrados, o maior valor evita perda se um dos dois lados tiver o saldo.
			if not _has_migrated_saldos(sd):
				return maxi(top, mat_v)
		return top
	if tipo == "mat":
		var mats2: Dictionary = sd.get("mat", {}) if sd.get("mat", {}) is Dictionary else {}
		return maxi(0, int(mats2.get(chave, 0)))
	var eco: Dictionary = sd.get(SAVE_KEY, {}) if sd.get(SAVE_KEY, {}) is Dictionary else {}
	var saldos: Dictionary = eco.get("saldos", {}) if eco.get("saldos", {}) is Dictionary else {}
	return maxi(0, int(saldos.get(cid, def.get("inicial", 0))))


func _has_migrated_saldos(sd: Dictionary) -> bool:
	if not (sd.get(SAVE_KEY, null) is Dictionary):
		return false
	var eco: Dictionary = sd[SAVE_KEY]
	return eco.get("saldos", null) is Dictionary and not (eco["saldos"] as Dictionary).is_empty()


func _balances_from_legacy(sd: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var eco: Dictionary = sd.get(SAVE_KEY, {}) if sd.get(SAVE_KEY, {}) is Dictionary else {}
	var saved: Dictionary = eco.get("saldos", {}) if eco.get("saldos", {}) is Dictionary else {}
	var has_eco := _has_migrated_saldos(sd)
	for cid in currency_ids():
		var live := _legacy_value(sd, cid)
		if has_eco and saved.has(cid):
			# Campos legados continuam sendo escritos pelo restante do jogo.
			# Se o valor legado mudou, ele prevalece para não perder ouro/cristais.
			var persisted := maxi(0, int(saved.get(cid, 0)))
			var def := currency_def(cid)
			var pers: Dictionary = def.get("persistencia", {}) if def.get("persistencia", {}) is Dictionary else {}
			if str(pers.get("tipo", "")) in ["topo", "mat"]:
				out[cid] = live
			else:
				out[cid] = persisted
		else:
			out[cid] = live
		out[cid] = clampi(int(out[cid]), _min_of(cid), _cap_of(cid))
	return out


func _migrate_legacy_into_balances() -> void:
	var save := _save()
	if save == null:
		for cid in currency_ids():
			if not _saldos.has(cid):
				_saldos[cid] = int(currency_def(cid).get("inicial", 0))
		return
	var sd: Dictionary = save.save_data
	if not (sd.get("mat", null) is Dictionary):
		sd["mat"] = {}
	_saldos = _balances_from_legacy(sd)
	var eco := _eco_block()
	eco["saldos"] = _saldos.duplicate(true)
	eco["versao"] = 1


func _pull_from_save() -> void:
	if _syncing:
		return
	var save := _save()
	if save == null:
		return
	_syncing = true
	var sd: Dictionary = save.save_data
	if not (sd.get(SAVE_KEY, null) is Dictionary):
		_migrate_legacy_into_balances()
		_syncing = false
		return
	var pulled := _balances_from_legacy(sd)
	_saldos = pulled
	_syncing = false


func _apply_balances_to_dict(sd: Dictionary, saldos: Dictionary) -> void:
	if not (sd.get("mat", null) is Dictionary):
		sd["mat"] = {}
	var mats: Dictionary = sd["mat"]
	for cid in saldos:
		var val := clampi(int(saldos[cid]), _min_of(cid), _cap_of(cid))
		var def := currency_def(cid)
		var pers: Dictionary = def.get("persistencia", {}) if def.get("persistencia", {}) is Dictionary else {}
		var tipo := str(pers.get("tipo", "economia"))
		var chave := str(pers.get("chave", cid))
		if tipo == "topo":
			sd[chave] = val
			if bool(pers.get("espelho_mat", false)):
				mats[chave] = val
		elif tipo == "mat":
			mats[chave] = val
	if not (sd.get(SAVE_KEY, null) is Dictionary):
		sd[SAVE_KEY] = _empty_eco_block()
	sd[SAVE_KEY]["saldos"] = {}
	for cid in saldos:
		sd[SAVE_KEY]["saldos"][cid] = clampi(int(saldos[cid]), _min_of(cid), _cap_of(cid))
	sd[SAVE_KEY]["versao"] = 1


func _write_balances_to_save() -> void:
	var save := _save()
	if save == null:
		return
	_syncing = true
	_apply_balances_to_dict(save.save_data, _saldos)
	_syncing = false


func _commit_balances(before: Dictionary, motivo: String, tipo: String, delta: Dictionary) -> void:
	for cid in _saldos:
		var antigo := int(before.get(cid, 0))
		var novo := int(_saldos.get(cid, 0))
		if novo != antigo:
			saldo_mudou.emit(str(cid), novo, antigo)
	_log_tx(tipo, {"motivo": motivo, "delta": delta.duplicate(true), "saldos": _saldos.duplicate(true)})
	_persist_and_store()


func _persist_and_store() -> void:
	_write_balances_to_save()
	if _auto_store:
		_store_save()


func _store_save() -> void:
	var save := _save()
	if save != null and save.has_method("store"):
		save.store()


func _log_tx(tipo: String, payload: Dictionary) -> void:
	var eco := _eco_block()
	var hist: Array = eco.get("historico", [])
	var entry := payload.duplicate(true)
	entry["tipo"] = tipo
	entry["ts"] = now_unix()
	hist.append(entry)
	var cap := int(data.get("historico_max", 100))
	while hist.size() > cap:
		hist.pop_front()
	eco["historico"] = hist


func _day_key(ts: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(ts)
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


func _week_key(ts: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(ts)
	var weekday := int(d.weekday) # 0 = domingo
	var days_from_monday := (weekday + 6) % 7
	var monday_ts := ts - days_from_monday * 86400
	return _day_key(monday_ts)


func _maybe_reset_periods() -> void:
	var save := _save()
	if save == null:
		return
	var eco := _eco_block()
	var ts := now_unix()
	var dia := _day_key(ts)
	var semana := _week_key(ts)
	var loja: Dictionary = eco["loja"]
	var conv: Dictionary = eco["conversoes"]
	var changed := false
	if str(loja.get("dia", "")) != dia:
		loja["dia"] = dia
		loja["compras_dia"] = {}
		changed = true
		loja_resetada.emit("dia")
	if str(loja.get("semana", "")) != semana:
		loja["semana"] = semana
		loja["compras_semana"] = {}
		changed = true
		loja_resetada.emit("semana")
	if str(conv.get("dia", "")) != dia:
		conv["dia"] = dia
		conv["uso"] = {}
		changed = true
	if changed:
		eco["loja"] = loja
		eco["conversoes"] = conv
		save.save_data[SAVE_KEY] = eco


func _shop_bought(item_id: String, periodo: String) -> int:
	var eco := _eco_block()
	var loja: Dictionary = eco["loja"]
	if periodo == "semana":
		var sem: Dictionary = loja.get("compras_semana", {})
		return int(sem.get(item_id, 0))
	var dia: Dictionary = loja.get("compras_dia", {})
	return int(dia.get(item_id, 0))


func _register_shop_purchase(item: Dictionary, quantidade: int) -> void:
	var limite: Dictionary = item.get("limite", {}) if item.get("limite", {}) is Dictionary else {}
	var periodo := str(limite.get("periodo", "nenhum"))
	if periodo == "nenhum":
		return
	var eco := _eco_block()
	var loja: Dictionary = eco["loja"]
	var item_id := str(item.get("id", ""))
	if periodo == "semana":
		var sem: Dictionary = loja.get("compras_semana", {})
		sem[item_id] = int(sem.get(item_id, 0)) + quantidade
		loja["compras_semana"] = sem
	else:
		var dia: Dictionary = loja.get("compras_dia", {})
		dia[item_id] = int(dia.get(item_id, 0)) + quantidade
		loja["compras_dia"] = dia
	eco["loja"] = loja


func _add_conversion_usage(conv_id: String, quantidade_de: int) -> void:
	var eco := _eco_block()
	var conv: Dictionary = eco["conversoes"]
	var uso: Dictionary = conv.get("uso", {})
	uso[conv_id] = int(uso.get(conv_id, 0)) + quantidade_de
	conv["uso"] = uso
	eco["conversoes"] = conv


func _grant_shop_delivery(item: Dictionary, quantidade: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("SaveManager ausente")
	var entrega: Dictionary = item.get("entrega", {}) if item.get("entrega", {}) is Dictionary else {}
	var tipo := str(entrega.get("tipo", ""))
	var sd: Dictionary = save.save_data
	if tipo == "moeda":
		var mid := canonical_id(str(entrega.get("id", "")))
		var qtd := int(entrega.get("qtd", 1)) * quantidade
		var add_res := add_many({mid: qtd}, "entrega_loja:%s" % str(item.get("id", "")))
		return add_res
	if tipo == "material":
		if not (sd.get("mat", null) is Dictionary):
			sd["mat"] = {}
		var mats: Dictionary = sd["mat"]
		var mat_id := str(entrega.get("id", ""))
		var mq := int(entrega.get("qtd", 1)) * quantidade
		mats[mat_id] = int(mats.get(mat_id, 0)) + mq
		if mat_id == "pedra":
			mats["pedra_1"] = int(mats.get("pedra", 0))
		sd["mat"] = mats
		return _ok("Material entregue")
	if tipo == "consumivel" or tipo == "equipamento":
		if not (sd.get("inv", null) is Array):
			sd["inv"] = []
		for _i in quantidade:
			var packed: Dictionary
			if tipo == "equipamento":
				packed = (entrega.get("item", {}) as Dictionary).duplicate(true) if entrega.get("item", {}) is Dictionary else {}
			else:
				packed = {
					"nome": str(entrega.get("nome", item.get("nome", "Consumível"))),
					"tipo": "consumivel",
					"efeito": str(entrega.get("efeito", "cura")),
					"valor": int(entrega.get("valor", 0)),
					"forge": 0,
				}
			if packed.is_empty():
				return _fail("Entrega de item inválida")
			sd["inv"].append(packed)
		return _ok("Item entregue")
	return _fail("Tipo de entrega desconhecido")


func _bump_shop_stat(quantidade: int) -> void:
	var save := _save()
	if save != null and save.has_method("add_stat"):
		save.add_stat("compras_total", quantidade)
