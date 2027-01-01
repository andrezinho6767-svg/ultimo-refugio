extends Node
class_name QuantidadeManager
# QuantidadeManager — quantidade e hold-to-buy lógicos do mapa v99.
# O Visual chama esta API. Este script não lê input nem monta UI.
# Custos, limites da loja, taxas de conversão e razões de fusão vêm de
# EconomyManager, ForgeSys e InventorySys. Não duplica essas tabelas.
#
# Sem autoload: QuantidadeManager.obter() devolve o nó /root/QuantidadeManager
# se existir; senão cria uma instância sob demanda. Registro futuro (não feito
# neste PR, project.godot é arquivo coordenado):
#   QuantidadeManager="*res://scripts/systems/QuantidadeManager.gd"

signal quantidade_mudou(quantidade: int, custo_total: Dictionary)
signal maximo_atingido(maximo: int)
signal saldo_insuficiente(custos: Dictionary, faltando: Dictionary)
signal executado(resultado: Dictionary)

const DATA_PATH := "res://data/quantidade.json"
const TETO_FALLBACK := 999999
const GEM_IDS: Array[String] = ["dragao", "fenix", "tartaruga", "furia"]

static var _instancia = null

var data: Dictionary = {}
var _loaded: bool = false

var _hold_ativo: bool = false
var _hold_acao: Dictionary = {}
var _hold_qtd: int = 0
var _hold_max: int = 0
var _hold_tempo: float = 0.0
var _hold_acumulado: float = 0.0
var _hold_max_emitido: bool = false


static func obter():
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var tree := loop as SceneTree
		if tree.root != null:
			var existente := tree.root.get_node_or_null("QuantidadeManager")
			if existente != null and existente.has_method("calcular_maximo"):
				return existente
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var script := load("res://scripts/systems/QuantidadeManager.gd")
	_instancia = script.new()
	_instancia.name = "QuantidadeManager"
	if loop is SceneTree:
		var tree2 := loop as SceneTree
		if tree2.root != null and _instancia.get_parent() == null:
			tree2.root.add_child(_instancia)
	return _instancia


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	reload_config()


func reload_config() -> void:
	data = _read_json(DATA_PATH)
	if data.is_empty():
		data = _fallback_config()
		push_warning("QuantidadeManager: %s ausente ou inválido; usando valores escolhidos embutidos" % DATA_PATH)
	_loaded = true


func config() -> Dictionary:
	_ensure_ready()
	return data.duplicate(true)


# ---------------------------------------------------------------- consultas

func calcular_maximo(acao: Dictionary) -> Dictionary:
	_ensure_ready()
	var plano := _plano(acao)
	if not bool(plano.get("ok", false)):
		return plano
	var maximo := int(plano.get("maximo", 0))
	var custo_u: Dictionary = plano.get("custo_unidade", {})
	return _ok("Máximo calculado", {
		"tipo": str(plano.get("tipo", "")),
		"maximo": maximo,
		"quantidade": maximo,
		"custo_unidade": custo_u.duplicate(true),
		"custo_total": _escalar_custo(custo_u, maximo),
		"limites": (plano.get("limites", {}) as Dictionary).duplicate(true),
		"gargalo": str(plano.get("gargalo", "")),
		"pode": maximo >= 1,
		"acao": (plano.get("acao", {}) as Dictionary).duplicate(true),
	})


func maximo_loja(item_id: String) -> int:
	return int(calcular_maximo({"tipo": "loja", "item_id": item_id}).get("maximo", 0))


func maximo_conversao(de: String, para: String) -> int:
	return int(calcular_maximo({"tipo": "conversao", "de": de, "para": para}).get("maximo", 0))


func maximo_fusao_pedras(from_level: int) -> int:
	return int(calcular_maximo({"tipo": "fusao_pedras", "from_level": from_level}).get("maximo", 0))


func maximo_fusao_gemas(gem_id: String) -> int:
	return int(calcular_maximo({"tipo": "fusao_gemas", "gema_id": gem_id}).get("maximo", 0))


func custo_total(acao: Dictionary, quantidade: int) -> Dictionary:
	_ensure_ready()
	var plano := _plano(acao)
	if not bool(plano.get("ok", false)):
		return {}
	var q := maxi(0, quantidade)
	return _escalar_custo(plano.get("custo_unidade", {}), q)


func aplicar_atalho(atalho: Variant, acao: Dictionary = {}) -> Dictionary:
	_ensure_ready()
	var maximo := 0
	var plano: Dictionary = {}
	if not acao.is_empty():
		plano = _plano(acao)
		if not bool(plano.get("ok", false)):
			return plano
		maximo = int(plano.get("maximo", 0))
	elif _hold_ativo:
		maximo = _hold_max
		plano = _plano(_hold_acao)
	else:
		return _fail("Informe a ação ou inicie o hold antes do atalho")
	var escolhida := _quantidade_atalho(atalho, maximo)
	var custo_u: Dictionary = plano.get("custo_unidade", {}) if plano is Dictionary else {}
	var custos := _escalar_custo(custo_u, escolhida)
	if _hold_ativo and escolhida != _hold_qtd:
		_hold_qtd = escolhida
		quantidade_mudou.emit(_hold_qtd, custos.duplicate(true))
		if _hold_max > 0 and _hold_qtd >= _hold_max and not _hold_max_emitido:
			_hold_max_emitido = true
			maximo_atingido.emit(_hold_max)
	return _ok("Atalho aplicado", {
		"atalho": str(atalho),
		"quantidade": escolhida,
		"maximo": maximo,
		"custo_total": custos,
		"pode": escolhida >= 1,
	})


func validar(acao: Dictionary, quantidade: int) -> Dictionary:
	_ensure_ready()
	if quantidade <= 0:
		return _fail("Quantidade deve ser positiva", {"quantidade": quantidade, "pode": false})
	var plano := _plano(acao)
	if not bool(plano.get("ok", false)):
		return plano
	var maximo := int(plano.get("maximo", 0))
	var custo_u: Dictionary = plano.get("custo_unidade", {})
	var custos := _escalar_custo(custo_u, quantidade)
	if quantidade > maximo:
		var faltando := _faltando(custo_u, quantidade)
		if faltando.is_empty() and maximo <= 0:
			faltando = _faltando(custo_u, 1)
		saldo_insuficiente.emit(custos.duplicate(true), faltando.duplicate(true))
		return _fail("Saldo, limite ou estoque insuficiente", {
			"quantidade": quantidade,
			"maximo": maximo,
			"custo_total": custos,
			"faltando": faltando,
			"gargalo": str(plano.get("gargalo", "")),
			"pode": false,
		})
	return _ok("Quantidade válida", {
		"quantidade": quantidade,
		"maximo": maximo,
		"custo_total": custos,
		"pode": true,
		"acao": (plano.get("acao", {}) as Dictionary).duplicate(true),
	})


func executar(acao: Dictionary, quantidade: int) -> Dictionary:
	_ensure_ready()
	# Revalida no momento da execução: o saldo pode ter mudado desde o hold.
	var check := validar(acao, quantidade)
	if not bool(check.get("ok", false)):
		return check
	var plano := _plano(acao)
	if not bool(plano.get("ok", false)):
		return plano
	if quantidade > int(plano.get("maximo", 0)):
		return validar(acao, quantidade)
	var tipo := str(plano.get("tipo", ""))
	var resultado: Dictionary
	match tipo:
		"loja":
			resultado = _executar_loja(plano, quantidade)
		"conversao":
			resultado = _executar_conversao(plano, quantidade)
		"fusao_pedras":
			resultado = _executar_fusao_pedras(plano, quantidade)
		"fusao_gemas":
			resultado = _executar_fusao_gemas(plano, quantidade)
		"generica":
			resultado = _executar_generica(plano, quantidade)
		_:
			resultado = _fail("Tipo de ação desconhecido: %s" % tipo)
	if bool(resultado.get("ok", false)) or bool(resultado.get("success", false)):
		resultado["ok"] = true
		resultado["success"] = true
		resultado["quantidade"] = quantidade
		resultado["custo_total"] = check.get("custo_total", {})
		executado.emit(resultado.duplicate(true))
	elif str(resultado.get("msg", "")).to_lower().contains("insuficiente") or resultado.has("faltando"):
		var custos: Dictionary = check.get("custo_total", {})
		var faltando: Dictionary = resultado.get("faltando", {}) if resultado.get("faltando", {}) is Dictionary else {}
		saldo_insuficiente.emit(custos.duplicate(true), faltando.duplicate(true))
	return resultado


# ---------------------------------------------------------------- hold-to-buy

func iniciar_hold(acao: Dictionary, quantidade_inicial: int = -1) -> Dictionary:
	_ensure_ready()
	cancelar_hold()
	var plano := _plano(acao)
	if not bool(plano.get("ok", false)):
		return plano
	_hold_acao = acao.duplicate(true)
	_hold_max = int(plano.get("maximo", 0))
	_hold_tempo = 0.0
	_hold_acumulado = 0.0
	_hold_max_emitido = false
	var inicial := quantidade_inicial
	if inicial < 0:
		inicial = int(_hold_cfg().get("quantidade_inicial", 1))
	if _hold_max <= 0:
		_hold_ativo = false
		_hold_qtd = 0
		var custos0 := _escalar_custo(plano.get("custo_unidade", {}), 1)
		var faltando0 := _faltando(plano.get("custo_unidade", {}), 1)
		saldo_insuficiente.emit(custos0.duplicate(true), faltando0.duplicate(true))
		quantidade_mudou.emit(0, {})
		return _fail("Nada a executar: máximo 0", {
			"quantidade": 0,
			"maximo": 0,
			"custo_total": {},
			"segurando": false,
			"pode": false,
		})
	_hold_ativo = true
	_hold_qtd = _clamp_qtd(inicial, _hold_max)
	var custos := _escalar_custo(plano.get("custo_unidade", {}), _hold_qtd)
	quantidade_mudou.emit(_hold_qtd, custos.duplicate(true))
	if _hold_qtd >= _hold_max:
		_hold_max_emitido = true
		maximo_atingido.emit(_hold_max)
	return _ok("Hold iniciado", estado_hold())


func tick(delta: float) -> Dictionary:
	_ensure_ready()
	if not _hold_ativo:
		return estado_hold()
	if delta <= 0.0:
		return estado_hold()
	# Recalcula o máximo a cada tick para nunca passar do saldo atual.
	var plano := _plano(_hold_acao)
	if bool(plano.get("ok", false)):
		_hold_max = int(plano.get("maximo", 0))
	if _hold_max <= 0:
		_hold_qtd = 0
		_hold_ativo = false
		var faltando := _faltando(plano.get("custo_unidade", {}), 1)
		saldo_insuficiente.emit(_escalar_custo(plano.get("custo_unidade", {}), 1), faltando)
		quantidade_mudou.emit(0, {})
		return estado_hold()
	if _hold_qtd > _hold_max:
		_hold_qtd = _hold_max
		quantidade_mudou.emit(_hold_qtd, custo_total(_hold_acao, _hold_qtd))
	var inicio := _hold_tempo
	_hold_tempo += delta
	var mudou := _integrar_hold(inicio, _hold_tempo)
	if mudou:
		quantidade_mudou.emit(_hold_qtd, custo_total(_hold_acao, _hold_qtd))
	if _hold_qtd >= _hold_max and not _hold_max_emitido:
		_hold_max_emitido = true
		maximo_atingido.emit(_hold_max)
	return estado_hold()


func _integrar_hold(de: float, ate: float) -> bool:
	var atraso := float(_hold_cfg().get("atraso_inicial_s", 0.35))
	var t := de
	var mudou := false
	while t < ate - 0.0000001 and _hold_qtd < _hold_max:
		var corte := _proximo_corte(t, ate, atraso)
		var faixa := _faixa_curva(t if t >= atraso else atraso)
		var taxa := float(faixa.get("incrementos_por_s", 1.0))
		var passo := maxi(1, int(faixa.get("passo", 1)))
		var util_ini := maxf(t, atraso)
		var dt_util := maxf(0.0, corte - util_ini)
		if dt_util > 0.0:
			_hold_acumulado += dt_util * taxa
			while _hold_acumulado >= 1.0 and _hold_qtd < _hold_max:
				_hold_acumulado -= 1.0
				var nxt := mini(_hold_max, _hold_qtd + passo)
				if nxt <= _hold_qtd:
					break
				_hold_qtd = nxt
				mudou = true
		t = corte
	return mudou


func _proximo_corte(t: float, ate: float, atraso: float) -> float:
	var corte := ate
	if t < atraso:
		corte = minf(corte, atraso)
	var curva: Variant = _hold_cfg().get("curva", [])
	if curva is Array:
		for faixa in curva:
			if faixa is Dictionary:
				var marco := float(faixa.get("apos_s", 0.0))
				if marco > t + 0.0000001:
					corte = minf(corte, marco)
	if corte <= t:
		return ate
	return corte


func parar_hold() -> Dictionary:
	_hold_ativo = false
	_hold_acumulado = 0.0
	return _ok("Hold pausado", estado_hold())


func confirmar() -> Dictionary:
	_ensure_ready()
	if _hold_acao.is_empty():
		return _fail("Nenhum hold para confirmar")
	var q := _hold_qtd
	var acao := _hold_acao.duplicate(true)
	_hold_ativo = false
	if q <= 0:
		var plano := _plano(acao)
		var faltando := _faltando(plano.get("custo_unidade", {}), 1)
		saldo_insuficiente.emit(_escalar_custo(plano.get("custo_unidade", {}), 1), faltando)
		return _fail("Nada a confirmar", {"quantidade": 0, "maximo": int(plano.get("maximo", 0)), "pode": false})
	var resultado := executar(acao, q)
	if bool(resultado.get("ok", false)):
		_hold_acao = {}
		_hold_qtd = 0
		_hold_max = 0
	return resultado


func cancelar_hold() -> void:
	_hold_ativo = false
	_hold_acao = {}
	_hold_qtd = 0
	_hold_max = 0
	_hold_tempo = 0.0
	_hold_acumulado = 0.0
	_hold_max_emitido = false


func estado_hold() -> Dictionary:
	var custos := {}
	if not _hold_acao.is_empty() and _hold_qtd > 0:
		custos = custo_total(_hold_acao, _hold_qtd)
	return {
		"ok": true,
		"success": true,
		"segurando": _hold_ativo,
		"quantidade": _hold_qtd,
		"maximo": _hold_max,
		"tempo": _hold_tempo,
		"custo_total": custos,
		"pode": _hold_qtd >= 1,
		"acao": _hold_acao.duplicate(true),
	}


# ---------------------------------------------------------------- plano / máximo

func _plano(acao: Dictionary) -> Dictionary:
	var tipo := _tipo_de(acao)
	match tipo:
		"loja":
			return _plano_loja(acao)
		"conversao":
			return _plano_conversao(acao)
		"fusao_pedras":
			return _plano_fusao_pedras(acao)
		"fusao_gemas":
			return _plano_fusao_gemas(acao)
		"generica":
			return _plano_generico(acao)
		_:
			return _fail("Tipo de ação desconhecido", {"tipo": tipo})


func _tipo_de(acao: Dictionary) -> String:
	var raw := str(acao.get("tipo", acao.get("kind", ""))).strip_edges().to_lower()
	match raw:
		"loja", "compra", "shop", "buy":
			return "loja"
		"conversao", "conversão", "convert", "conversion":
			return "conversao"
		"fusao_pedras", "fusao", "fusão", "fuse", "fuse_stones":
			return "fusao_pedras"
		"fusao_gemas", "fuse_gems":
			return "fusao_gemas"
		"generica", "genérica", "generic", "":
			if acao.has("item_id") or acao.has("item"):
				return "loja"
			if acao.has("de") and acao.has("para"):
				return "conversao"
			if acao.has("from_level") or acao.has("nivel"):
				return "fusao_pedras"
			if acao.has("gema_id") or acao.has("gem_id"):
				return "fusao_gemas"
			return "generica"
		_:
			return raw


func _plano_loja(acao: Dictionary) -> Dictionary:
	var item_id := str(acao.get("item_id", acao.get("item", ""))).strip_edges()
	if item_id == "":
		return _fail("item_id da loja ausente")
	var eco := _economy()
	if eco == null or not eco.has_method("shop_item"):
		return _fail("EconomyManager ausente: loja indisponível")
	var item: Dictionary = eco.shop_item(item_id)
	if item.is_empty():
		return _fail("Item da loja inexistente", {"item_id": item_id})
	var precos: Dictionary = item.get("precos", {}) if item.get("precos", {}) is Dictionary else {}
	var custo_u := _normalizar_custos(precos)
	var restante :=  _teto()
	if eco.has_method("shop_remaining"):
		restante = int(eco.shop_remaining(item_id))
	var estoque := restante
	if item.has("estoque"):
		estoque = maxi(0, int(item.get("estoque", 0)))
	if acao.has("estoque"):
		estoque = mini(estoque, maxi(0, int(acao.get("estoque", 0))))
	var limites_acao := _limites_da_acao(acao)
	var teto_limite := mini(restante, estoque)
	for k in limites_acao:
		teto_limite = mini(teto_limite, int(limites_acao[k]))
	var por_saldo := _max_por_recursos(custo_u)
	var maximo := _min_positivo([por_saldo, teto_limite, _teto()])
	var gargalo := "saldo"
	if maximo == teto_limite and teto_limite <= por_saldo:
		gargalo = "limite" if teto_limite == restante else "estoque"
	if maximo == por_saldo:
		gargalo = "saldo"
	return _ok("Plano da loja", {
		"tipo": "loja",
		"maximo": maximo,
		"custo_unidade": custo_u,
		"limites": {
			"saldo": por_saldo,
			"loja": restante,
			"estoque": estoque,
			"acao": teto_limite,
		},
		"gargalo": gargalo if maximo > 0 else _gargalo_zero(por_saldo, teto_limite),
		"acao": {"tipo": "loja", "item_id": item_id},
		"item": item,
	})


func _plano_conversao(acao: Dictionary) -> Dictionary:
	var de := str(acao.get("de", "")).strip_edges()
	var para := str(acao.get("para", "")).strip_edges()
	if de == "" or para == "":
		return _fail("Conversão exige 'de' e 'para'")
	var eco := _economy()
	if eco == null or not eco.has_method("conversion_row"):
		return _fail("EconomyManager ausente: conversão indisponível")
	var row: Dictionary = eco.conversion_row(de, para)
	if row.is_empty():
		return _fail("Conversão inexistente", {"de": de, "para": para})
	var precisa := int(row.get("precisa", 0))
	var produz := int(row.get("produz", 0))
	if precisa <= 0 or produz <= 0:
		return _fail("Taxa de conversão inválida")
	var src := de
	if eco.has_method("canonical_id"):
		src = str(eco.canonical_id(de))
	var custo_u := {src: precisa}
	var por_saldo := _max_por_recursos(custo_u)
	var limite := int(row.get("limite_diario", 0))
	var por_limite := _teto()
	if limite > 0:
		var usado := 0
		var conv_id := str(row.get("id", ""))
		if eco.has_method("conversion_used_today") and conv_id != "":
			usado = int(eco.conversion_used_today(conv_id))
		por_limite = maxi(0, int((limite - usado) / precisa))
	var limites_acao := _limites_da_acao(acao)
	var teto_limite := por_limite
	for k in limites_acao:
		teto_limite = mini(teto_limite, int(limites_acao[k]))
	var maximo := _min_positivo([por_saldo, teto_limite, _teto()])
	return _ok("Plano da conversão", {
		"tipo": "conversao",
		"maximo": maximo,
		"custo_unidade": custo_u,
		"limites": {"saldo": por_saldo, "diario": por_limite, "acao": teto_limite},
		"gargalo": "saldo" if por_saldo <= teto_limite else "limite",
		"acao": {"tipo": "conversao", "de": de, "para": para},
		"row": row,
		"precisa": precisa,
		"produz": produz,
	})


func _plano_fusao_pedras(acao: Dictionary) -> Dictionary:
	var nivel := int(acao.get("from_level", acao.get("nivel", 0)))
	var forge := _forge()
	if forge == null:
		return _fail("ForgeSys ausente: fusão de pedras indisponível")
	var razao := 0
	if forge.has_method("fusion_cost"):
		razao = int(forge.fusion_cost(nivel))
	elif forge.has_method("fusion_ratio"):
		razao = int(forge.fusion_ratio(nivel))
	if razao <= 0:
		return _fail("Pedra +%d não pode ser fundida" % nivel, {"from_level": nivel})
	var chave := "pedra" if nivel <= 1 else "pedra_%d" % nivel
	if forge.has_method("stone_key"):
		chave = str(forge.stone_key(nivel))
	var custo_u := {chave: razao}
	var por_saldo := _max_por_recursos(custo_u)
	var limites_acao := _limites_da_acao(acao)
	var teto_limite := _teto()
	for k in limites_acao:
		teto_limite = mini(teto_limite, int(limites_acao[k]))
	var maximo := _min_positivo([por_saldo, teto_limite])
	return _ok("Plano da fusão de pedras", {
		"tipo": "fusao_pedras",
		"maximo": maximo,
		"custo_unidade": custo_u,
		"limites": {"saldo": por_saldo, "acao": teto_limite, "razao": razao},
		"gargalo": "saldo",
		"acao": {"tipo": "fusao_pedras", "from_level": nivel},
		"from_level": nivel,
		"razao": razao,
	})


func _plano_fusao_gemas(acao: Dictionary) -> Dictionary:
	var gid := str(acao.get("gema_id", acao.get("gem_id", ""))).strip_edges().to_lower()
	if gid == "":
		return _fail("gema_id ausente")
	var cfg: Dictionary = data.get("fusao_gemas", {}) if data.get("fusao_gemas", {}) is Dictionary else {}
	var razao := int(acao.get("razao", cfg.get("razao", 3)))
	if razao <= 0:
		return _fail("Razão de fusão de gemas inválida")
	var custo_u := {gid: razao}
	var por_saldo := _max_por_recursos(custo_u)
	var limites_acao := _limites_da_acao(acao)
	var teto_limite := _teto()
	for k in limites_acao:
		teto_limite = mini(teto_limite, int(limites_acao[k]))
	var maximo := _min_positivo([por_saldo, teto_limite])
	return _ok("Plano da fusão de gemas", {
		"tipo": "fusao_gemas",
		"maximo": maximo,
		"custo_unidade": custo_u,
		"limites": {"saldo": por_saldo, "acao": teto_limite, "razao": razao},
		"gargalo": "saldo",
		"acao": {"tipo": "fusao_gemas", "gema_id": gid},
		"gema_id": gid,
		"razao": razao,
	})


func _plano_generico(acao: Dictionary) -> Dictionary:
	var raw: Variant = acao.get("custo_unidade", acao.get("custos", acao.get("custo", {})))
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		return _fail("Ação genérica exige custo_unidade")
	var custo_u := _normalizar_custos(raw)
	if custo_u.is_empty():
		return _fail("custo_unidade vazio")
	var por_saldo := _max_por_recursos(custo_u)
	var limites_acao := _limites_da_acao(acao)
	var teto_limite := _teto()
	if acao.has("estoque"):
		teto_limite = mini(teto_limite, maxi(0, int(acao.get("estoque", 0))))
	for k in limites_acao:
		teto_limite = mini(teto_limite, int(limites_acao[k]))
	var maximo := _min_positivo([por_saldo, teto_limite])
	return _ok("Plano genérico", {
		"tipo": "generica",
		"maximo": maximo,
		"custo_unidade": custo_u,
		"limites": {"saldo": por_saldo, "acao": teto_limite},
		"gargalo": "saldo" if por_saldo <= teto_limite else "limite",
		"acao": acao.duplicate(true),
	})


func _limites_da_acao(acao: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var raw: Variant = acao.get("limites", {})
	if raw is Dictionary:
		for k in raw:
			out[str(k)] = maxi(0, int(raw[k]))
	if acao.has("limite"):
		out["limite"] = maxi(0, int(acao.get("limite", 0)))
	if acao.has("restante"):
		out["restante"] = maxi(0, int(acao.get("restante", 0)))
	return out


func _max_por_recursos(custo_u: Dictionary) -> int:
	if custo_u.is_empty():
		return _teto()
	var maximo := _teto()
	var algum := false
	for chave in custo_u:
		var unit := int(custo_u[chave])
		if unit <= 0:
			continue
		algum = true
		var have := _saldo_recurso(str(chave))
		maximo = mini(maximo, int(have / unit))
	if not algum:
		return _teto()
	return maxi(0, maximo)


func _min_positivo(valores: Array) -> int:
	var m := _teto()
	for v in valores:
		m = mini(m, maxi(0, int(v)))
	return m


func _gargalo_zero(por_saldo: int, teto_limite: int) -> String:
	if por_saldo <= 0:
		return "saldo"
	if teto_limite <= 0:
		return "limite"
	return "saldo"


# ---------------------------------------------------------------- execução

func _executar_loja(plano: Dictionary, quantidade: int) -> Dictionary:
	var eco := _economy()
	if eco == null or not eco.has_method("buy_shop_item"):
		return _fail("EconomyManager.buy_shop_item indisponível")
	var item_id := str((plano.get("acao", {}) as Dictionary).get("item_id", ""))
	var res: Dictionary = eco.buy_shop_item(item_id, quantidade)
	return _normalizar_resultado(res, "Compra concluída")


func _executar_conversao(plano: Dictionary, quantidade: int) -> Dictionary:
	var eco := _economy()
	if eco == null or not eco.has_method("convert"):
		return _fail("EconomyManager.convert indisponível")
	var acao: Dictionary = plano.get("acao", {})
	var precisa := int(plano.get("precisa", 0))
	if precisa <= 0:
		return _fail("Taxa de conversão inválida")
	var res: Dictionary = eco.convert(str(acao.get("de", "")), str(acao.get("para", "")), quantidade * precisa)
	return _normalizar_resultado(res, "Conversão concluída")


func _executar_fusao_pedras(plano: Dictionary, quantidade: int) -> Dictionary:
	var forge := _forge()
	if forge == null or not forge.has_method("fuse_stones"):
		return _fail("ForgeSys.fuse_stones indisponível")
	var nivel := int(plano.get("from_level", 0))
	var res: Dictionary = forge.fuse_stones(nivel, quantidade)
	return _normalizar_resultado(res, "Fusão concluída")


func _executar_fusao_gemas(plano: Dictionary, quantidade: int) -> Dictionary:
	var forge := _forge()
	if forge != null and forge.has_method("fuse_gems"):
		var gid := str(plano.get("gema_id", ""))
		var grau := int(plano.get("grau", 0))
		# ForgeSys da base: fuse_gems(id_gema, grau, quantidade). A API antiga de 2 argumentos
		# tratava o segundo parâmetro como quantidade.
		var res: Dictionary = forge.fuse_gems(gid, grau, quantidade)
		return _normalizar_resultado(res, "Fusão de gemas concluída")
	return _fail("ForgeSys não expõe fuse_gems; fusão de gemas não executada", {
		"gema_id": str(plano.get("gema_id", "")),
		"quantidade": quantidade,
		"razao": int(plano.get("razao", 0)),
	})


func _executar_generica(plano: Dictionary, quantidade: int) -> Dictionary:
	var custo_u: Dictionary = plano.get("custo_unidade", {})
	var custos := _escalar_custo(custo_u, quantidade)
	var split := _separar_custos(custos)
	var moedas: Dictionary = split["moedas"]
	var mats: Dictionary = split["materiais"]
	# Confere tudo antes de gastar qualquer recurso.
	var faltando := _faltando(custo_u, quantidade)
	if not faltando.is_empty():
		saldo_insuficiente.emit(custos.duplicate(true), faltando.duplicate(true))
		return _fail("Saldo insuficiente", {"faltando": faltando, "custos": custos})
	var eco := _economy()
	if not moedas.is_empty():
		if eco == null or not eco.has_method("spend_many") or not eco.has_method("can_afford"):
			return _fail("EconomyManager ausente para debitar moedas")
		if not bool(eco.can_afford(moedas)):
			var miss: Dictionary = eco.missing_for(moedas) if eco.has_method("missing_for") else {}
			saldo_insuficiente.emit(moedas.duplicate(true), miss.duplicate(true))
			return _fail("Saldo insuficiente", {"faltando": miss, "custos": moedas})
	# Debita materiais primeiro só depois da checagem; se a moeda falhar, estorna.
	if not _debitar_materiais(mats):
		return _fail("Não foi possível debitar materiais")
	if not moedas.is_empty():
		var spend_res: Dictionary = eco.spend_many(moedas, "quantidade_generica")
		if not bool(spend_res.get("ok", false)):
			_creditar_materiais(mats)
			return _normalizar_resultado(spend_res, "Falha ao debitar moedas")
	return _ok("Custos debitados", {"custos": custos, "moedas": moedas, "materiais": mats})


func _normalizar_resultado(res: Dictionary, ok_msg: String) -> Dictionary:
	var sucesso := bool(res.get("ok", false)) or bool(res.get("success", false))
	var out := res.duplicate(true)
	out["ok"] = sucesso
	out["success"] = sucesso
	if sucesso and str(out.get("msg", "")) == "":
		out["msg"] = ok_msg
	return out


# ---------------------------------------------------------------- recursos

func _saldo_recurso(chave: String) -> int:
	var cid := _id_moeda(chave)
	if cid != "":
		var eco := _economy()
		if eco != null and eco.has_method("get_balance"):
			return maxi(0, int(eco.get_balance(cid)))
		return _saldo_legado(cid)
	var forge := _forge()
	if forge != null:
		if chave.begins_with("pedra") and forge.has_method("get_material_count"):
			return maxi(0, int(forge.get_material_count(chave)))
		if GEM_IDS.has(chave) and forge.has_method("get_gem_count"):
			return maxi(0, int(forge.get_gem_count(chave)))
		if forge.has_method("get_material_count"):
			return maxi(0, int(forge.get_material_count(chave)))
	var inv := _inventory()
	if inv != null:
		if GEM_IDS.has(chave) and inv.has_method("get_gems"):
			var gems: Variant = inv.get_gems()
			if gems is Dictionary:
				return maxi(0, int(gems.get(chave, 0)))
		if inv.has_method("get_materials"):
			var mats: Variant = inv.get_materials()
			if mats is Dictionary:
				if chave == "pedra_1":
					return maxi(0, int(mats.get("pedra", mats.get("pedra_1", 0))))
				return maxi(0, int(mats.get(chave, 0)))
	return _saldo_legado(chave)


func _saldo_legado(chave: String) -> int:
	var save := _save()
	if save == null:
		return 0
	var sd: Dictionary = save.save_data
	if chave == "ouro" or chave == "gold":
		return maxi(0, int(sd.get("ouro", 0)))
	if chave == "pontos_espirituais" or chave == "esp":
		return maxi(0, int(sd.get("esp", 0)))
	if chave in ["jade", "cristais", "pb"]:
		var top := int(sd.get(chave, 0))
		var mats_top: Dictionary = sd.get("mat", {}) if sd.get("mat", {}) is Dictionary else {}
		return maxi(0, maxi(top, int(mats_top.get(chave, 0))))
	if GEM_IDS.has(chave):
		var gems: Dictionary = sd.get("gem", {}) if sd.get("gem", {}) is Dictionary else {}
		return maxi(0, int(gems.get(chave, 0)))
	var mats: Dictionary = sd.get("mat", {}) if sd.get("mat", {}) is Dictionary else {}
	if chave == "pedra_1":
		return maxi(0, int(mats.get("pedra", mats.get("pedra_1", 0))))
	return maxi(0, int(mats.get(chave, 0)))


func _id_moeda(chave: String) -> String:
	var eco := _economy()
	if eco != null and eco.has_method("canonical_id") and eco.has_method("currency_def"):
		var cid := str(eco.canonical_id(chave))
		if cid != "" and not eco.currency_def(cid).is_empty():
			return cid
		return ""
	const FALLBACK := {
		"ouro": "ouro", "gold": "ouro", "jade": "jade",
		"cristais": "cristais", "cristal": "cristais",
		"frag": "frag", "essencia": "essencia", "pb": "pb",
		"esp": "pontos_espirituais", "pontos_espirituais": "pontos_espirituais",
		"frag_menor": "frag_menor", "frag_medio": "frag_medio", "frag_maior": "frag_maior",
	}
	return str(FALLBACK.get(chave, FALLBACK.get(chave.to_lower(), "")))


func _normalizar_custos(raw: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in raw:
		var chave := str(k)
		var cid := _id_moeda(chave)
		if cid != "":
			chave = cid
		elif chave == "pedra_1":
			chave = "pedra"
		var amount := int(raw[k])
		if amount <= 0:
			continue
		out[chave] = int(out.get(chave, 0)) + amount
	return out


func _escalar_custo(custo_u: Dictionary, quantidade: int) -> Dictionary:
	var out: Dictionary = {}
	if quantidade <= 0:
		return out
	for k in custo_u:
		out[str(k)] = int(custo_u[k]) * quantidade
	return out


func _faltando(custo_u: Dictionary, quantidade: int) -> Dictionary:
	var faltando: Dictionary = {}
	var custos := _escalar_custo(custo_u, quantidade)
	for k in custos:
		var need := int(custos[k])
		var have := _saldo_recurso(str(k))
		if have < need:
			faltando[str(k)] = need - have
	return faltando


func _separar_custos(custos: Dictionary) -> Dictionary:
	var moedas: Dictionary = {}
	var mats: Dictionary = {}
	for k in custos:
		var chave := str(k)
		var cid := _id_moeda(chave)
		if cid != "":
			moedas[cid] = int(moedas.get(cid, 0)) + int(custos[k])
		else:
			mats[chave] = int(mats.get(chave, 0)) + int(custos[k])
	return {"moedas": moedas, "materiais": mats}


func _debitar_materiais(mats: Dictionary) -> bool:
	if mats.is_empty():
		return true
	for k in mats:
		if _saldo_recurso(str(k)) < int(mats[k]):
			return false
	var forge := _forge()
	var save := _save()
	for k in mats:
		var chave := str(k)
		var qtd := int(mats[k])
		if qtd <= 0:
			continue
		if forge != null and chave.begins_with("pedra") and forge.has_method("add_stones") and forge.has_method("stone_key"):
			var nivel := 1
			if chave != "pedra" and chave != "pedra_1":
				nivel = int(chave.substr(6))
			forge.add_stones(nivel, -qtd)
			continue
		if forge != null and GEM_IDS.has(chave) and forge.has_method("add_gems"):
			forge.add_gems(chave, -qtd)
			continue
		if save == null:
			return false
		if not (save.save_data.get("mat", null) is Dictionary):
			save.save_data["mat"] = {}
		var bag: Dictionary = save.save_data["mat"]
		bag[chave] = maxi(0, int(bag.get(chave, 0)) - qtd)
		save.save_data["mat"] = bag
	if save != null and save.has_method("store"):
		save.store()
	var inv := _inventory()
	if inv != null and inv.has_signal("inventory_changed"):
		inv.inventory_changed.emit()
	return true


func _creditar_materiais(mats: Dictionary) -> void:
	if mats.is_empty():
		return
	var forge := _forge()
	var save := _save()
	for k in mats:
		var chave := str(k)
		var qtd := int(mats[k])
		if qtd <= 0:
			continue
		if forge != null and chave.begins_with("pedra") and forge.has_method("add_stones"):
			var nivel := 1
			if chave != "pedra" and chave != "pedra_1":
				nivel = int(chave.substr(6))
			forge.add_stones(nivel, qtd)
			continue
		if forge != null and GEM_IDS.has(chave) and forge.has_method("add_gems"):
			forge.add_gems(chave, qtd)
			continue
		if save == null:
			continue
		if not (save.save_data.get("mat", null) is Dictionary):
			save.save_data["mat"] = {}
		save.save_data["mat"][chave] = int(save.save_data["mat"].get(chave, 0)) + qtd
	if save != null and save.has_method("store"):
		save.store()


# ---------------------------------------------------------------- atalhos / hold cfg

func _quantidade_atalho(atalho: Variant, maximo: int) -> int:
	if maximo <= 0:
		return int(_limites_cfg().get("minimo_quando_impossivel", 0))
	var nome := _nome_atalho(atalho)
	var bruto := 1
	match nome:
		"um":
			bruto = int(_atalhos_cfg().get("um", 1))
		"dez":
			bruto = int(_atalhos_cfg().get("dez", 10))
		"cem":
			bruto = int(_atalhos_cfg().get("cem", 100))
		"mil":
			bruto = int(_atalhos_cfg().get("mil", 1000))
		"metade":
			bruto = int(maximo / 2)
		"maximo":
			bruto = maximo
		_:
			if str(atalho).is_valid_int():
				bruto = int(atalho)
			else:
				bruto = 1
	return _clamp_qtd(bruto, maximo)


func _nome_atalho(atalho: Variant) -> String:
	if atalho is int or atalho is float:
		var n := int(atalho)
		if n == 1:
			return "um"
		if n == 10:
			return "dez"
		if n == 100:
			return "cem"
		if n == 1000:
			return "mil"
		return str(n)
	var raw := str(atalho).strip_edges().to_lower()
	var aliases: Dictionary = _atalhos_cfg().get("aliases", {}) if _atalhos_cfg().get("aliases", {}) is Dictionary else {}
	if aliases.has(raw):
		return str(aliases[raw])
	if raw in ["um", "dez", "cem", "mil", "metade", "maximo"]:
		return raw
	return raw


func _clamp_qtd(valor: int, maximo: int) -> int:
	if maximo <= 0:
		return int(_limites_cfg().get("minimo_quando_impossivel", 0))
	var minimo := int(_limites_cfg().get("minimo_quando_possivel", 1))
	return clampi(valor, minimo, maximo)


func _faixa_curva(tempo: float) -> Dictionary:
	var curva: Variant = _hold_cfg().get("curva", [])
	var escolhida := {"apos_s": 0.0, "incrementos_por_s": 1.0, "passo": 1}
	if curva is Array:
		for faixa in curva:
			if faixa is Dictionary and tempo + 0.0001 >= float(faixa.get("apos_s", 0.0)):
				escolhida = faixa
	return escolhida


func _hold_cfg() -> Dictionary:
	var raw: Variant = data.get("hold", {})
	return raw if raw is Dictionary else {}


func _atalhos_cfg() -> Dictionary:
	var raw: Variant = data.get("atalhos", {})
	return raw if raw is Dictionary else {}


func _limites_cfg() -> Dictionary:
	var raw: Variant = data.get("limites", {})
	return raw if raw is Dictionary else {}


func _teto() -> int:
	return maxi(1, int(_limites_cfg().get("teto_absoluto", TETO_FALLBACK)))


# ---------------------------------------------------------------- adaptadores

func _economy() -> Node:
	return _autoload("EconomyManager")


func _forge() -> Node:
	var n := _autoload("ForgeSys")
	if n != null:
		return n
	return _autoload("ForgeManager")


func _inventory() -> Node:
	return _autoload("InventorySys")


func _save() -> Node:
	return _autoload("SaveManager")


func _autoload(nome: String) -> Node:
	if is_inside_tree() and has_node("/root/" + nome):
		return get_node("/root/" + nome)
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var tree := loop as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null(nome)
	return null


func _ensure_ready() -> void:
	if not _loaded:
		reload_config()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _fallback_config() -> Dictionary:
	return {
		"atalhos": {"um": 1, "dez": 10, "cem": 100, "mil": 1000, "aliases": {"1": "um", "10": "dez", "100": "cem", "1000": "mil", "max": "maximo"}},
		"limites": {"minimo_quando_possivel": 1, "minimo_quando_impossivel": 0, "teto_absoluto": TETO_FALLBACK},
		"hold": {
			"quantidade_inicial": 1,
			"atraso_inicial_s": 0.35,
			"curva": [
				{"apos_s": 0.0, "incrementos_por_s": 1.0, "passo": 1},
				{"apos_s": 1.0, "incrementos_por_s": 4.0, "passo": 1},
				{"apos_s": 2.5, "incrementos_por_s": 10.0, "passo": 5},
				{"apos_s": 4.0, "incrementos_por_s": 20.0, "passo": 10},
			],
		},
		"fusao_gemas": {"razao": 3, "produz": 1},
	}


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
