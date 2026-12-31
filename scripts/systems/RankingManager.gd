extends Node
class_name RankingManager
# Ranking de Poder e moeda PB do mapa v99.
# Sem autoload: RankingManager.obter() usa /root/RankingManager se existir;
# senão cria uma instância sob demanda. project.godot não é alterado.
#
# Nomenclatura do mapa (docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md):
# - Poder de Batalha = poderHeroi (seção 8.1), teto 50.000.000. Ranking de Poder (seção 14).
# - PB = moeda (seções 8.1, 8.2, 11): ganha em vitórias/arena/chefes/caixas/marcos, gasta na árvore.
# - save.pb / EconomyManager.pb guardam a moeda. O poder fica em save.poder e ranking_v99.
#
# Persistência: chave extra save.ranking_v99 (SaveManager faz merge e grava o dicionário inteiro)
# + serialize()/deserialize(). Compatível com ModeManager (PR #9): mesmo formato de entrada
# e o mesmo desempate; se o autoload existir, lê e grava modos_ranking.

signal pb_mudou(novo: int, antigo: int)
signal poder_mudou(novo: int, antigo: int)
signal liga_mudou(nova: String, antiga: String)
signal ranking_atualizado(tabela: String, ranking: Array)
signal recompensa_disponivel(periodo: String, recompensa: Dictionary)
signal recompensa_resgatada(periodo: String, recompensa: Dictionary)
signal marco_resgatado(trilha: String, meta: int, pb: int)
signal arvore_atualizada(no_id: String, nivel: int)

const DATA_PATH := "res://data/ranking.json"
const TIERS_PATH := "res://data/ranking_tiers.json"
const SAVE_KEY := "ranking_v99"
const SAVE_PODER := "poder"
const MODE_RANKING_KEY := "modos_ranking"
const MODE_RECORD_KEY := "modos_recordes"

static var _instancia = null

var data: Dictionary = {}
var _now_unix: int = -1
var _auto_store: bool = true
var _save_override: Node = null
var _economy_override: Node = null
var _mode_override: Node = null
var _poder_override: int = -1
var _resetting: bool = false


static func obter():
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null and arvore.root != null:
		var n := arvore.root.get_node_or_null("RankingManager")
		if n != null:
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/RankingManager.gd").new()
		_instancia.name = "RankingManager"
		_instancia.load_data()
		if arvore != null and arvore.root != null:
			if arvore.root.is_inside_tree() and arvore.root.is_node_ready():
				arvore.root.add_child(_instancia)
			else:
				arvore.root.add_child.call_deferred(_instancia)
	return _instancia


func _ready() -> void:
	_instancia = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_data()
	ensure_save_fields()
	sincronizar()


func _init() -> void:
	load_data()


func configurar(save: Node = null, economia: Node = null, modos: Node = null) -> void:
	_save_override = save
	_economy_override = economia
	_mode_override = modos


func load_data() -> Dictionary:
	data = _read_json(DATA_PATH)
	if data.is_empty():
		push_warning("RankingManager: data/ranking.json ausente; usando fallback mínimo")
		data = _fallback_data()
	return data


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


func set_poder_override(valor: int) -> void:
	_poder_override = valor


func clear_poder_override() -> void:
	_poder_override = -1


# ---------------------------------------------------------------- consultas

func get_pb() -> int:
	var eco := _eco()
	if eco != null and eco.has_method("get_balance"):
		return int(eco.get_balance("pb"))
	var s := _save()
	if s == null:
		return 0
	return maxi(0, int(s.save_data.get("pb", 0)))


func get_poder() -> int:
	if _poder_override >= 0:
		return _clamp_poder(_poder_override)
	var calc := calcular_poder()
	return int(calc.get("poder", 1))


func calcular_poder(snapshot: Dictionary = {}) -> Dictionary:
	var cfg: Dictionary = data.get("poder_batalha", {})
	var pesos: Dictionary = cfg.get("pesos", {})
	var s := _save()
	var sd: Dictionary = snapshot
	if sd.is_empty() and s != null:
		sd = s.save_data
	var slots := _equipped_items(sd)
	var v_mais := _media_mais(slots, int(cfg.get("plus_max_compose", 20)))
	var v_qual := _media_qualidade(slots, int(cfg.get("raridade_efetiva_max", 8)))
	var v_gema := _media_grau_gema(slots, cfg)
	var nivel := clampi(int(sd.get("nivel", sd.get("level", 1))), 1, 999)
	var v_nivel := clampf(float(nivel) / float(maxi(1, int(cfg.get("PB_NIVEL_MAX", 100)))), 0.0, 1.0)
	var arvore_niveis := _soma_arvore(sd)
	var v_arvore := clampf(float(arvore_niveis) / float(maxi(1, int(cfg.get("PB_ARVORE_MAX", 90)))), 0.0, 1.0)
	var bonus := _bonus_atributos(sd, slots)
	var v_bonus := clampf(float(bonus) / float(maxi(1, int(cfg.get("PB_BONUS_REFERENCIA", 2000)))), 0.0, 1.0)
	var valores := {
		"mais": v_mais,
		"qualidade": v_qual,
		"grau_gema": v_gema,
		"nivel": v_nivel,
		"arvore": v_arvore,
		"bonus": v_bonus,
	}
	var soma_pesos := 0.0
	var soma := 0.0
	for k in ["mais", "qualidade", "grau_gema", "nivel", "arvore", "bonus"]:
		var p := float(pesos.get(k, 0))
		soma_pesos += p
		soma += p * float(valores[k])
	if soma_pesos <= 0.0:
		soma_pesos = 100.0
	var teto := int(cfg.get("teto", 50000000))
	var poder := int(round(1.0 + float(teto - 1) * soma / soma_pesos))
	poder = clampi(poder, 1, teto)
	return {
		"poder": poder,
		"valores": valores,
		"pesos": pesos.duplicate(true),
		"bonus_atributos": bonus,
		"arvore_niveis": arvore_niveis,
		"teto": teto,
		"origem": "v99 secao 8.1",
	}


func get_liga() -> String:
	return str(get_liga_info().get("id", "bronze"))


func get_liga_info() -> Dictionary:
	var poder := get_poder()
	var escolhida: Dictionary = {}
	var melhor := -1
	for row in _ligas():
		var mn := int(row.get("min_poder", row.get("min_pb", 0)))
		if poder >= mn and mn >= melhor:
			melhor = mn
			escolhida = row
	if escolhida.is_empty():
		return {"id": "bronze", "nome": "Bronze", "min_poder": 0, "bonus": 1.0, "poder": poder}
	var out := escolhida.duplicate(true)
	out["poder"] = poder
	out["pb"] = get_pb()
	return out


func list_ligas() -> Array:
	return _ligas()


func ranking_top_n() -> int:
	return maxi(1, int(data.get("ranking_top_n", 10)))


func periodo_atual(tipo: String) -> String:
	return _periodo_id(tipo, now_unix())


func limite_arena_hoje() -> int:
	var passe := _passe_nivel()
	var limites: Array = data.get("arena", {}).get("ARENA_LIMITE_PASSE", [5, 10, 15, 20])
	if passe < 0 or passe >= limites.size():
		return int(limites[0]) if not limites.is_empty() else 5
	return int(limites[passe])


func lutas_arena_hoje() -> int:
	_maybe_reset_periods()
	return int(_bloco().get("arena_dia", {}).get("lutas", 0))


func rivais_arena(espiritual: bool = false) -> Array:
	var n := int(data.get("arena", {}).get("ARENA_RIVAIS", 4))
	var bots: Array = data.get("oponentes_simulados", [])
	var out: Array = []
	var poder := get_poder()
	var mult := 3.0 if espiritual else 1.0
	for i in n:
		if i >= bots.size():
			break
		var b: Dictionary = (bots[i] as Dictionary).duplicate(true)
		b["poder"] = int(round(float(b.get("poder", 1)) * mult))
		b["espiritual"] = espiritual
		b["mais_forte"] = int(b["poder"]) > poder
		out.append(b)
	return out


# ---------------------------------------------------------------- PB / resultados

func adicionar_pb(qtd: int, motivo: String = "ranking") -> Dictionary:
	if qtd < 0:
		return _fail("Quantidade negativa")
	if qtd == 0:
		return _ok("Nada a adicionar", {"pb": get_pb()})
	var antigo := get_pb()
	var eco := _eco()
	if eco != null and eco.has_method("add"):
		var res: Dictionary = eco.add("pb", qtd, motivo)
		if not bool(res.get("ok", false)):
			return res
	else:
		var s := _save()
		if s == null:
			return _fail("SaveManager ausente")
		s.save_data["pb"] = antigo + qtd
	_apos_pb(antigo, motivo)
	return _ok("PB adicionado", {"pb": get_pb(), "delta": qtd})


func remover_pb(qtd: int, motivo: String = "ranking") -> Dictionary:
	if qtd < 0:
		return _fail("Quantidade negativa")
	if qtd == 0:
		return _ok("Nada a remover", {"pb": get_pb()})
	var antigo := get_pb()
	var eco := _eco()
	if eco != null and eco.has_method("spend"):
		var res: Dictionary = eco.spend("pb", qtd, motivo)
		if not bool(res.get("ok", false)):
			return res
	else:
		if antigo < qtd:
			return _fail("PB insuficiente")
		var s := _save()
		if s == null:
			return _fail("SaveManager ausente")
		s.save_data["pb"] = antigo - qtd
	_apos_pb(antigo, motivo)
	return _ok("PB debitado", {"pb": get_pb(), "delta": -qtd})


func calcular_ganho_pb(resultado: Dictionary) -> Dictionary:
	var cfg: Dictionary = data.get("pontos_batalha", {})
	var modo := resolve_id(str(resultado.get("modo", "")))
	var vitoria := bool(resultado.get("vitoria", false))
	var tipo := str(resultado.get("tipo", modo))
	var pb := 0
	var origem := "v99 secao 8.1"
	if not vitoria:
		return {"pb": 0, "origem": origem, "motivo": "derrota_sem_pb"}
	if modo == "arena" or tipo == "arena":
		pb = int(cfg.get("PB_ARENA", 5))
		origem = "v99 secao 5.6"
	elif modo == "tita" or tipo == "tita":
		var dano := maxi(0, int(resultado.get("dano_causado", resultado.get("dano", 0))))
		var passo := maxi(1, int(cfg.get("SUPER_PB_A_CADA_DANO", 300)))
		pb = int(dano / passo)
		origem = "v99 secao 5.7"
	elif modo == "chefes" or tipo == "chefe" or bool(resultado.get("chefe", false)):
		pb = _pb_chefe(resultado)
		origem = "v99 secao 8.1"
	else:
		pb = int(cfg.get("PB_VITORIA", 2))
	return {"pb": pb, "origem": origem, "modo": modo}


func aplicar_resultado(resultado: Dictionary) -> Dictionary:
	ensure_save_fields()
	_maybe_reset_periods()
	sincronizar()
	var modo := resolve_id(str(resultado.get("modo", "campanha")))
	var vitoria := bool(resultado.get("vitoria", false))
	if modo == "arena":
		var gate := _consumir_luta_arena()
		if not bool(gate.get("ok", false)):
			return gate
	var ganho := calcular_ganho_pb(resultado)
	var pb_ganho := int(ganho.get("pb", 0))
	if resultado.has("pb") and bool(resultado.get("pb_explicito", false)):
		pb_ganho = maxi(0, int(resultado.get("pb", 0)))
	var entrega := {"pb": 0, "ouro": 0, "cristais": 0}
	if pb_ganho > 0:
		var add_res := adicionar_pb(pb_ganho, "resultado:%s" % modo)
		if not bool(add_res.get("ok", false)):
			return add_res
		entrega["pb"] = pb_ganho
	if modo == "arena" and vitoria:
		var premio: Dictionary = data.get("arena", {}).get("premio_classico", {"ouro": 350, "cristais": 8})
		_entregar_recompensa(premio, "arena_premio")
		entrega["ouro"] = int(premio.get("ouro", 0))
		entrega["cristais"] = int(premio.get("cristais", 0))
	if vitoria:
		_bloco()["vitorias"] = int(_bloco().get("vitorias", 0)) + 1
	_atualizar_poder_salvo()
	var entrada := _entrada_de_resultado(modo, resultado)
	var rank_info := {}
	if _modo_tem_ranking(modo):
		rank_info = registrar_entrada(modo, entrada)
	registrar_entrada("poder", _entrada_poder())
	_persist()
	_avisar_recompensas()
	return _ok("Resultado aplicado", {
		"modo": modo,
		"vitoria": vitoria,
		"pb_ganho": pb_ganho,
		"pb": get_pb(),
		"poder": get_poder(),
		"liga": get_liga(),
		"entrega": entrega,
		"ranking": rank_info,
		"origem_pb": str(ganho.get("origem", "")),
	})


func comprar_caixa_batalha() -> Dictionary:
	_maybe_reset_periods()
	var caixa: Dictionary = data.get("pontos_batalha", {}).get("caixa_batalha", {})
	var limite := int(caixa.get("limite_diario", 3))
	var usadas := int(_bloco().get("caixa_dia", {}).get("usadas", 0))
	if usadas >= limite:
		return _fail("Limite diário da Caixa de Batalha atingido", {"limite": limite, "usadas": usadas})
	var custo := int(caixa.get("cristais", 20))
	var ganho := int(caixa.get("pb", 10))
	var eco := _eco()
	if eco != null and eco.has_method("spend"):
		var spend_res: Dictionary = eco.spend("cristais", custo, "caixa_batalha")
		if not bool(spend_res.get("ok", false)):
			return spend_res
	else:
		var s := _save()
		if s == null or int(s.save_data.get("cristais", 0)) < custo:
			return _fail("Cristais insuficientes")
		s.save_data["cristais"] = int(s.save_data.get("cristais", 0)) - custo
	var add_res := adicionar_pb(ganho, "caixa_batalha")
	if not bool(add_res.get("ok", false)):
		if eco != null and eco.has_method("add"):
			eco.add("cristais", custo, "estorno_caixa_batalha")
		return add_res
	var bloco := _bloco()
	var dia: Dictionary = bloco.get("caixa_dia", {})
	dia["usadas"] = usadas + 1
	dia["id"] = periodo_atual("diario")
	bloco["caixa_dia"] = dia
	_persist()
	return _ok("Caixa de Batalha aberta", {"pb": ganho, "cristais": custo, "usadas": usadas + 1, "limite": limite})


func definir_passe(nivel: int) -> Dictionary:
	var n := clampi(nivel, 0, 3)
	_bloco()["passe"] = n
	_persist()
	return _ok("Passe atualizado", {"passe": n, "limite_arena": limite_arena_hoje()})


func resgatar_pb_passe() -> Dictionary:
	_maybe_reset_periods()
	var passe := _passe_def()
	var ganho := int(passe.get("pb_diario", 0))
	var dia := periodo_atual("diario")
	if str(_bloco().get("passe_pb_dia", "")) == dia:
		return _fail("PB diário do passe já resgatado", {"dia": dia})
	if ganho <= 0:
		_bloco()["passe_pb_dia"] = dia
		_persist()
		return _ok("Passe gratuito não concede PB diário", {"pb": 0, "passe": int(passe.get("nivel", 0))})
	var add_res := adicionar_pb(ganho, "passe_diario")
	if not bool(add_res.get("ok", false)):
		return add_res
	_bloco()["passe_pb_dia"] = dia
	_persist()
	return _ok("PB diário do passe resgatado", {"pb": ganho, "passe": int(passe.get("nivel", 0)), "origem": "v99 secao 9"})


# ---------------------------------------------------------------- árvore e marcos

func nivel_no(no_id: String) -> int:
	var arv: Dictionary = _bloco().get("arvore", {})
	return maxi(0, int(arv.get(no_id, 0)))


func soma_niveis_arvore() -> int:
	var total := 0
	var arv: Dictionary = _bloco().get("arvore", {})
	for k in arv:
		total += maxi(0, int(arv[k]))
	return total


func custo_arvore(no_id: String) -> int:
	var no := _no_arvore(no_id)
	if no.is_empty():
		return -1
	var atual := nivel_no(no_id)
	if atual >= int(no.get("nivel_max", 0)):
		return -1
	var base := int(data.get("arvore", {}).get("PB_CUSTO_BASE", 5))
	return base * (atual + 1)


func subir_no(no_id: String) -> Dictionary:
	ensure_save_fields()
	var no := _no_arvore(no_id)
	if no.is_empty():
		return _fail("Nó da árvore inexistente")
	var pai := str(no.get("pai", ""))
	if pai != "" and nivel_no(pai) < int(data.get("arvore", {}).get("pai_minimo", 1)):
		return _fail("Nó pai precisa de nível ≥1", {"pai": pai})
	var atual := nivel_no(no_id)
	if atual >= int(no.get("nivel_max", 0)):
		return _fail("Nó já está no nível máximo")
	var custo := custo_arvore(no_id)
	var spend_res := remover_pb(custo, "arvore:%s" % no_id)
	if not bool(spend_res.get("ok", false)):
		return spend_res
	var arv: Dictionary = _bloco().get("arvore", {})
	arv[no_id] = atual + 1
	_bloco()["arvore"] = arv
	_atualizar_poder_salvo()
	arvore_atualizada.emit(no_id, atual + 1)
	_persist()
	return _ok("Nó da árvore subiu", {
		"no": no_id,
		"nivel": atual + 1,
		"custo": custo,
		"pb": get_pb(),
		"poder": get_poder(),
		"origem": "v99 secao 8.2",
	})


func progresso_marco(trilha: String) -> int:
	var s := _save()
	match trilha:
		"vitorias":
			return int(_bloco().get("vitorias", 0))
		"niveis_arvore":
			return soma_niveis_arvore()
		"qualidade_itens":
			return _qualidade_itens()
		"nivel_heroi":
			if s == null:
				return 1
			return int(s.save_data.get("nivel", 1))
		_:
			return 0


func premio_marco(indice: int) -> int:
	return 10 * (indice + 1)


func marcos_disponiveis() -> Array:
	var out: Array = []
	var trilhas: Dictionary = data.get("marcos", {}).get("trilhas", {})
	var claimed: Dictionary = _bloco().get("marcos", {})
	for trilha in trilhas:
		var metas: Array = trilhas[trilha].get("metas", [])
		var prog := progresso_marco(str(trilha))
		var feitos: Array = claimed.get(str(trilha), [])
		for i in metas.size():
			var meta := int(metas[i])
			if prog >= meta and not feitos.has(meta):
				out.append({
					"trilha": str(trilha),
					"meta": meta,
					"indice": i,
					"pb": premio_marco(i),
					"origem": "v99 secao 7.4",
				})
	return out


func resgatar_marco(trilha: String, meta: int) -> Dictionary:
	var trilhas: Dictionary = data.get("marcos", {}).get("trilhas", {})
	if not trilhas.has(trilha):
		return _fail("Trilha de marco inexistente")
	var metas: Array = trilhas[trilha].get("metas", [])
	var indice := -1
	for i in metas.size():
		if int(metas[i]) == meta:
			indice = i
			break
	if indice < 0:
		return _fail("Meta de marco inexistente")
	if progresso_marco(trilha) < meta:
		return _fail("Marco ainda não alcançado", {"progresso": progresso_marco(trilha), "meta": meta})
	var claimed: Dictionary = _bloco().get("marcos", {})
	var feitos: Array = claimed.get(trilha, [])
	if feitos.has(meta):
		return _fail("Marco já resgatado")
	var pb := premio_marco(indice)
	var add_res := adicionar_pb(pb, "marco:%s:%d" % [trilha, meta])
	if not bool(add_res.get("ok", false)):
		return add_res
	feitos.append(meta)
	claimed[trilha] = feitos
	_bloco()["marcos"] = claimed
	marco_resgatado.emit(trilha, meta, pb)
	_persist()
	return _ok("Marco resgatado", {"trilha": trilha, "meta": meta, "pb": pb, "origem": "v99 secao 7.4"})


# ---------------------------------------------------------------- ranking

func resolve_id(modo_id: String) -> String:
	var aliases: Dictionary = data.get("aliases_modo", {})
	var key := modo_id.strip_edges().to_lower()
	if aliases.has(key):
		return str(aliases[key])
	return key


func registrar_entrada(tabela: String, entrada: Dictionary) -> Dictionary:
	ensure_save_fields()
	_maybe_reset_periods()
	var id := resolve_id(tabela)
	var entry := _normalizar_entrada(id, entrada)
	var bloco := _bloco()
	var tabelas: Dictionary = bloco.get("tabelas", {})
	var ranking: Array = tabelas.get(id, [])
	if not (ranking is Array):
		ranking = []
	ranking = ranking.duplicate(true)
	ranking = _substituir_jogador(ranking, entry)
	ranking.append(entry)
	ranking = _sorted_ranking(id, ranking, ranking_top_n() if id != "poder" else maxi(ranking_top_n(), 20))
	tabelas[id] = ranking
	bloco["tabelas"] = tabelas
	_espelhar_mode_manager(id, entry)
	ranking_atualizado.emit(id, get_ranking(id))
	_persist()
	return {"ok": true, "tabela": id, "ranking": get_ranking(id), "posicao": get_posicao_jogador(id)}


func get_ranking(tabela: String, top_n: int = -1) -> Array:
	ensure_save_fields()
	_maybe_reset_periods()
	_importar_fontes()
	var id := resolve_id(tabela)
	var n := ranking_top_n() if top_n < 0 else maxi(1, top_n)
	var ranking: Array = []
	var mm := _modes()
	if id != "poder" and mm != null and mm.has_method("get_ranking"):
		ranking = mm.get_ranking(id, 999)
	if ranking.is_empty():
		ranking = _bloco().get("tabelas", {}).get(id, [])
	if not (ranking is Array):
		ranking = []
	ranking = ranking.duplicate(true)
	if id == "poder":
		ranking = _garantir_jogador_poder(ranking)
	if bool(data.get("offline", {}).get("simular_oponentes", true)):
		ranking = _misturar_simulados(id, ranking)
	return _sorted_ranking(id, ranking, n)


func get_posicao_jogador(tabela: String) -> int:
	var ranking := get_ranking(tabela, 999)
	var pid := _jogador_id()
	for i in ranking.size():
		if str(ranking[i].get("id", "")) == pid or bool(ranking[i].get("jogador", false)):
			return i + 1
	return 0


func importar_mode_manager() -> Dictionary:
	var mm := _modes()
	if mm == null:
		return _fail("ModeManager ausente")
	var importados := 0
	for modo in data.get("modos_com_ranking", []):
		if mm.has_method("get_ranking"):
			var rows: Array = mm.get_ranking(str(modo), 999)
			if rows is Array and not rows.is_empty():
				_bloco()["tabelas"][str(modo)] = rows.duplicate(true)
				importados += 1
	_persist()
	return _ok("ModeManager importado", {"tabelas": importados})


# ---------------------------------------------------------------- recompensas / períodos

func recompensas_disponiveis() -> Array:
	ensure_save_fields()
	_maybe_reset_periods()
	var out: Array = []
	for tipo in ["diario", "semanal", "temporada"]:
		var rec := _recompensa_posicao(tipo)
		if not rec.is_empty() and not _ja_resgatou(tipo, "posicao"):
			out.append(rec)
	var liga_periodo := str(data.get("periodo_recompensa_liga", "semanal"))
	var rec_liga := _recompensa_liga(liga_periodo)
	if not rec_liga.is_empty() and not _ja_resgatou(liga_periodo, "liga"):
		out.append(rec_liga)
	return out


func resgatar_recompensa(periodo: String, tipo: String = "posicao") -> Dictionary:
	ensure_save_fields()
	_maybe_reset_periods()
	var per := periodo.strip_edges().to_lower()
	if per == "dia":
		per = "diario"
	if per == "semana":
		per = "semanal"
	if _ja_resgatou(per, tipo):
		return _fail("Recompensa já resgatada neste período", {"periodo": per, "tipo": tipo})
	var rec: Dictionary = {}
	if tipo == "liga":
		rec = _recompensa_liga(per)
	else:
		rec = _recompensa_posicao(per)
	if rec.is_empty():
		return _fail("Nenhuma recompensa disponível", {"periodo": per, "tipo": tipo})
	var grant := _entregar_recompensa(rec.get("premio", {}), "ranking:%s:%s" % [per, tipo])
	if not bool(grant.get("ok", false)):
		return grant
	_marcar_resgate(per, tipo)
	recompensa_resgatada.emit(per, rec)
	_persist()
	return _ok("Recompensa resgatada", {"periodo": per, "tipo": tipo, "recompensa": rec, "saldos_pb": get_pb()})


func sincronizar() -> void:
	ensure_save_fields()
	_maybe_reset_periods()
	var antigo_pb := int(_bloco().get("pb_visto", get_pb()))
	var atual_pb := get_pb()
	if atual_pb != antigo_pb:
		_bloco()["pb_visto"] = atual_pb
		pb_mudou.emit(atual_pb, antigo_pb)
	_atualizar_poder_salvo()
	_atualizar_liga_vista()


# ---------------------------------------------------------------- persistência

func serialize() -> Dictionary:
	ensure_save_fields()
	return _normalizar_bloco(_bloco())


# SaveManager usa persistir=false para restaurar durante a leitura,
# sem gravar o disco nem alterar o conteúdo salvo.
func deserialize(blob: Variant, persistir: bool = true) -> Dictionary:
	if persistir and blob is Dictionary and (blob as Dictionary).is_empty():
		return _fail("Snapshot vazio")
	var s := _save()
	if s == null:
		return _fail("SaveManager ausente")
	var valido: bool = blob is Dictionary
	s.save_data[SAVE_KEY] = _normalizar_bloco(blob if valido else {})
	ensure_save_fields()
	if persistir:
		sincronizar()
		_persist()
	if not valido:
		return _fail("Snapshot de ranking inválido; usando padrões")
	return _ok("Snapshot restaurado", {"ranking": serialize()})


func _normalizar_bloco(blob: Variant) -> Dictionary:
	const _P := preload("res://scripts/systems/PersistenciaUtils.gd")
	var vazio := _bloco_vazio()
	var out: Dictionary = _P.json_seguro(blob) if blob is Dictionary else {}
	for k in vazio:
		var padrao: Variant = vazio[k]
		if not out.has(k):
			out[k] = vazio[k]
			continue
		var v: Variant = out[k]
		match typeof(padrao):
			TYPE_DICTIONARY:
				if not (v is Dictionary):
					out[k] = padrao
			TYPE_ARRAY:
				if not (v is Array):
					out[k] = padrao
			TYPE_INT:
				out[k] = _P.inteiro(v, int(padrao))
			TYPE_STRING:
				if not (v is String):
					out[k] = padrao
	out["versao"] = 1

	var tabelas: Dictionary = {}
	for id in out["tabelas"]:
		var rows: Variant = out["tabelas"][id]
		var clean: Array = []
		if rows is Array:
			for row in rows:
				if not (row is Dictionary):
					continue
				var entry: Dictionary = row.duplicate(true)
				for key in ["poder", "pontuacao", "torre", "nivel", "onda", "fase", "mortes", "estrelas", "tempo", "ciclo", "vitorias", "pb", "dano_causado", "BP"]:
					if entry.has(key) and not _P.numero(entry[key]):
						entry.erase(key)
				for key in ["id", "nome", "classe", "timestamp"]:
					if entry.has(key) and not (entry[key] is String or entry[key] is StringName or _P.numero(entry[key])):
						entry.erase(key)
				if entry.has("jogador") and not (entry["jogador"] is bool):
					entry["jogador"] = false
				if (entry["id"] if entry.has("id") else null) is int:
					entry["id"] = str(entry["id"])
				clean.append(entry)
		tabelas[str(id)] = clean
	out["tabelas"] = tabelas

	var arv: Dictionary = {}
	for k in out["arvore"]:
		if _P.numero(out["arvore"][k]):
			arv[str(k)] = _P.inteiro(out["arvore"][k])
	out["arvore"] = arv

	var marcos: Dictionary = {}
	for k in out["marcos"]:
		if out["marcos"][k] is Array:
			var feitos: Array = []
			for meta in out["marcos"][k]:
				if _P.numero(meta):
					feitos.append(int(meta))
			marcos[str(k)] = feitos
	out["marcos"] = marcos

	var resgates: Dictionary = {}
	for k in out["resgates"]:
		if out["resgates"][k] is bool:
			resgates[str(k)] = out["resgates"][k]
	out["resgates"] = resgates

	for k in ["diario", "semanal", "temporada"]:
		if not (out["periodos"].get(k, null) is String):
			out["periodos"][k] = ""
	for par in [["caixa_dia", "usadas"], ["arena_dia", "lutas"]]:
		var d: Dictionary = out[par[0]]
		if not (d.get("id", null) is String):
			d["id"] = ""
		d[par[1]] = _P.inteiro(d.get(par[1], 0))

	var hist: Array = []
	for h in out["historico_periodos"]:
		if h is Dictionary:
			hist.append(h)
	out["historico_periodos"] = hist
	return out


func reload_from_save() -> void:
	load_data()
	ensure_save_fields()
	sincronizar()


func ensure_save_fields() -> void:
	var s := _save()
	if s == null:
		return
	var sd: Dictionary = s.save_data
	if not (sd.get(SAVE_KEY, null) is Dictionary):
		sd[SAVE_KEY] = _bloco_vazio()
	var bloco: Dictionary = sd[SAVE_KEY]
	var vazio := _bloco_vazio()
	for k in vazio:
		if not bloco.has(k):
			bloco[k] = vazio[k]
	if not (bloco.get("tabelas", null) is Dictionary):
		bloco["tabelas"] = {}
	if not (bloco.get("arvore", null) is Dictionary):
		bloco["arvore"] = {}
	if not (bloco.get("marcos", null) is Dictionary):
		bloco["marcos"] = {}
	if not (bloco.get("resgates", null) is Dictionary):
		bloco["resgates"] = {}
	if not (bloco.get("periodos", null) is Dictionary):
		bloco["periodos"] = vazio["periodos"]
	if not sd.has(SAVE_PODER):
		sd[SAVE_PODER] = 1
	sd[SAVE_KEY] = bloco


# ---------------------------------------------------------------- interno

func _save() -> Node:
	if _save_override != null:
		return _save_override
	if not is_inside_tree():
		var arvore := Engine.get_main_loop() as SceneTree
		if arvore != null and arvore.root != null:
			return arvore.root.get_node_or_null("SaveManager")
		return null
	return get_node_or_null("/root/SaveManager")


func _eco() -> Node:
	if _economy_override != null:
		return _economy_override
	if not is_inside_tree():
		var arvore := Engine.get_main_loop() as SceneTree
		if arvore != null and arvore.root != null:
			return arvore.root.get_node_or_null("EconomyManager")
		return null
	return get_node_or_null("/root/EconomyManager")


func _modes() -> Node:
	if _mode_override != null:
		return _mode_override
	if not is_inside_tree():
		var arvore := Engine.get_main_loop() as SceneTree
		if arvore != null and arvore.root != null:
			return arvore.root.get_node_or_null("ModeManager")
		return null
	return get_node_or_null("/root/ModeManager")


func _bloco() -> Dictionary:
	ensure_save_fields()
	var s := _save()
	if s == null:
		return _bloco_vazio()
	return s.save_data[SAVE_KEY]


func _bloco_vazio() -> Dictionary:
	return {
		"versao": 1,
		"tabelas": {},
		"arvore": {},
		"marcos": {},
		"resgates": {},
		"periodos": {"diario": "", "semanal": "", "temporada": ""},
		"vitorias": 0,
		"passe": 0,
		"passe_pb_dia": "",
		"caixa_dia": {"id": "", "usadas": 0},
		"arena_dia": {"id": "", "lutas": 0},
		"pb_visto": 0,
		"poder_visto": 0,
		"liga_vista": "bronze",
		"historico_periodos": [],
	}


func _persist() -> void:
	var s := _save()
	if s != null and _auto_store and s.has_method("store"):
		s.store()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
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


func _fallback_data() -> Dictionary:
	return {
		"ranking_top_n": 10,
		"poder_batalha": {"teto": 50000000, "pesos": {"mais": 65, "qualidade": 10, "grau_gema": 7, "nivel": 6, "arvore": 4, "bonus": 8}},
		"pontos_batalha": {"PB_VITORIA": 2, "PB_ARENA": 5, "PB_CHEFE_MIN": 100, "PB_CHEFE_MAX": 2000, "SUPER_PB_A_CADA_DANO": 300},
		"ligas": [{"id": "bronze", "nome": "Bronze", "min_poder": 0, "bonus": 1.0}],
		"modos_com_ranking": ["arena", "torre", "sobrevivencia"],
	}


func _ligas() -> Array:
	var rows: Array = data.get("ligas", [])
	if rows is Array and not rows.is_empty():
		return rows.duplicate(true)
	var tiers := _read_json(TIERS_PATH)
	var out: Array = []
	for k in tiers:
		if tiers[k] is Dictionary:
			out.append({
				"id": str(k),
				"nome": str(k).capitalize(),
				"min_poder": int(tiers[k].get("min_pb", 0)),
				"bonus": float(tiers[k].get("bonus", 1.0)),
				"origem": "repo",
			})
	return out


func _clamp_poder(v: int) -> int:
	var teto := int(data.get("poder_batalha", {}).get("teto", 50000000))
	return clampi(v, 1, teto)


func _equipped_items(sd: Dictionary) -> Array:
	var eq: Variant = sd.get("eq", {})
	var out: Array = []
	if eq is Dictionary:
		for slot in eq:
			if eq[slot] is Dictionary:
				out.append(eq[slot])
	return out


func _media_mais(slots: Array, plus_max: int) -> float:
	if slots.is_empty():
		return 0.0
	var acc := 0.0
	for it in slots:
		var plus := clampf(float(it.get("plus", it.get("forge", 0))), 0.0, float(plus_max))
		acc += pow(plus / float(maxi(1, plus_max)), 1.5)
	return acc / float(slots.size())


func _raridade_efetiva(item: Dictionary) -> float:
	var r := float(item.get("r", item.get("raridade", 0)))
	if item.get("raridade") is String:
		r = float(_raridade_nome(str(item.get("raridade"))))
	var evo := float(item.get("evo", 0))
	return r + evo


func _raridade_nome(nome: String) -> int:
	var mapa := {
		"comum": 0, "refinado": 1, "unico": 2, "único": 2, "elite": 3,
		"super": 4, "raro": 2, "incomum": 1, "divino": 5, "celestial": 6,
		"ancestral": 7, "primordial": 8,
	}
	return int(mapa.get(nome.strip_edges().to_lower(), 0))


func _media_qualidade(slots: Array, rmax: int) -> float:
	if slots.is_empty():
		return 0.0
	var acc := 0.0
	for it in slots:
		acc += clampf(_raridade_efetiva(it) / float(maxi(1, rmax)), 0.0, 1.0)
	return acc / float(slots.size())


func _media_grau_gema(slots: Array, cfg: Dictionary) -> float:
	if slots.is_empty():
		return 0.0
	var acc := 0.0
	for it in slots:
		var partes: Array[float] = []
		partes.append(_media_grau_item(it, int(cfg.get("gema_grau_max", 2))))
		partes.append(clampf(float(it.get("pd", 0)) / float(maxi(1, int(cfg.get("pd_max", 5)))), 0.0, 1.0))
		partes.append(clampf(float(it.get("sockets", 0)) / float(maxi(1, int(cfg.get("sockets_max", 2)))), 0.0, 1.0))
		partes.append(clampf(float(it.get("bencao", it.get("bless", 0))) / float(maxi(1, int(cfg.get("bencao_max", 4)))), 0.0, 1.0))
		partes.append(_media_refino(it, int(cfg.get("refino_max", 20))))
		partes.append(clampf(float(it.get("qualidade_nivel", it.get("qualidade", 0))) / float(maxi(1, int(cfg.get("polimento_max", 5)))), 0.0, 1.0))
		partes.append(clampf(float(it.get("star", it.get("estrelas", 0))) / float(maxi(1, int(cfg.get("estrelas_max", 10)))), 0.0, 1.0))
		partes.append(clampf(float(it.get("evo", 0)) / float(maxi(1, int(cfg.get("evo_max", 3)))), 0.0, 1.0))
		var soma := 0.0
		for p in partes:
			soma += p
		acc += soma / float(partes.size())
	return acc / float(slots.size())


func _media_grau_item(item: Dictionary, grau_max: int) -> float:
	var gems: Variant = item.get("gems", [])
	if not (gems is Array) or gems.is_empty():
		return 0.0
	var acc := 0.0
	for g in gems:
		var grau := 0
		var key := str(g)
		if key.ends_with("_maior"):
			grau = 1
		elif key.contains("_"):
			var tail := key.get_slice("_", key.get_slice_count("_") - 1)
			if tail.is_valid_int():
				grau = int(tail)
		acc += clampf(float(grau) / float(maxi(1, grau_max)), 0.0, 1.0)
	return acc / float(gems.size())


func _media_refino(item: Dictionary, ref_max: int) -> float:
	var ref: Variant = item.get("ref", item.get("espiritual", {}))
	if not (ref is Dictionary) or ref.is_empty():
		var acc := 0.0
		var n := 0
		for k in ["esp_atk", "esp_def", "esp_vida", "esp_vel"]:
			if item.has(k):
				acc += float(item[k])
				n += 1
		if n == 0:
			return 0.0
		return clampf((acc / float(n)) / float(maxi(1, ref_max)), 0.0, 1.0)
	var soma := 0.0
	var q := 0
	for k in ref:
		soma += float(ref[k])
		q += 1
	if q == 0:
		return 0.0
	return clampf((soma / float(q)) / float(maxi(1, ref_max)), 0.0, 1.0)


func _soma_arvore(sd: Dictionary) -> int:
	var bloco: Dictionary = sd.get(SAVE_KEY, {}) if sd.get(SAVE_KEY, {}) is Dictionary else {}
	var arv: Dictionary = bloco.get("arvore", {}) if bloco.get("arvore", {}) is Dictionary else {}
	if arv.is_empty() and sd == (_save().save_data if _save() else {}):
		arv = _bloco().get("arvore", {})
	var total := 0
	for k in arv:
		total += maxi(0, int(arv[k]))
	return total


func _bonus_atributos(sd: Dictionary, slots: Array) -> float:
	if sd.has("bonus_atributos"):
		return maxf(0.0, float(sd.get("bonus_atributos", 0)))
	var soma := 0.0
	for it in slots:
		var stats: Dictionary = it.get("stats", {}) if it.get("stats", {}) is Dictionary else {}
		for k in stats:
			soma += float(stats[k])
		for k in ["atk", "def", "vida", "hp", "crit", "vel"]:
			if it.has(k) and not stats.has(k):
				soma += float(it[k])
	return soma


func _apos_pb(antigo: int, _motivo: String) -> void:
	var novo := get_pb()
	_bloco()["pb_visto"] = novo
	if novo != antigo:
		pb_mudou.emit(novo, antigo)
	_atualizar_poder_salvo()
	_persist()


func _atualizar_poder_salvo() -> void:
	var s := _save()
	if s == null:
		return
	var antigo := int(s.save_data.get(SAVE_PODER, 0))
	var novo := get_poder()
	s.save_data[SAVE_PODER] = novo
	_bloco()["poder_visto"] = novo
	if novo != antigo:
		poder_mudou.emit(novo, antigo)
	_atualizar_liga_vista()


func _atualizar_liga_vista() -> void:
	var atual := get_liga()
	var antiga := str(_bloco().get("liga_vista", "bronze"))
	if atual != antiga:
		_bloco()["liga_vista"] = atual
		liga_mudou.emit(atual, antiga)


func _pb_chefe(resultado: Dictionary) -> int:
	var cfg: Dictionary = data.get("pontos_batalha", {})
	var mn := int(cfg.get("PB_CHEFE_MIN", 100))
	var mx := int(cfg.get("PB_CHEFE_MAX", 2000))
	var teto := float(data.get("poder_batalha", {}).get("teto", 50000000))
	var poder := float(resultado.get("poder", get_poder()))
	var t := clampf(poder / maxf(1.0, teto), 0.0, 1.0)
	return int(round(lerpf(float(mn), float(mx), t)))


func _passe_nivel() -> int:
	return clampi(int(_bloco().get("passe", 0)), 0, 3)


func _passe_def() -> Dictionary:
	var niveis: Array = data.get("passe", {}).get("niveis", [])
	var n := _passe_nivel()
	for row in niveis:
		if row is Dictionary and int(row.get("nivel", -1)) == n:
			return row
	return {"nivel": 0, "pb_diario": 0, "limite_arena_dia": 5}


func _consumir_luta_arena() -> Dictionary:
	_maybe_reset_periods()
	var limite := limite_arena_hoje()
	var bloco := _bloco()
	var dia: Dictionary = bloco.get("arena_dia", {})
	var lutas := int(dia.get("lutas", 0))
	if lutas >= limite:
		return _fail("Limite diário da Arena atingido", {"limite": limite, "lutas": lutas, "origem": "v99 secao 5.6"})
	dia["lutas"] = lutas + 1
	dia["id"] = periodo_atual("diario")
	bloco["arena_dia"] = dia
	return _ok("Luta de arena registrada", {"lutas": lutas + 1, "limite": limite})


func _qualidade_itens() -> int:
	var s := _save()
	if s == null:
		return 0
	var melhor := 0
	for it in _equipped_items(s.save_data):
		melhor = maxi(melhor, int(it.get("qualidade_nivel", it.get("qualidade", 0))))
	var inv: Variant = s.save_data.get("inv", [])
	if inv is Array:
		for it in inv:
			if it is Dictionary:
				melhor = maxi(melhor, int(it.get("qualidade_nivel", it.get("qualidade", 0))))
	return melhor


func _no_arvore(no_id: String) -> Dictionary:
	for no in data.get("arvore", {}).get("nos", []):
		if no is Dictionary and str(no.get("id", "")) == no_id:
			return no
	return {}


func _modo_tem_ranking(modo: String) -> bool:
	var lista: Array = data.get("modos_com_ranking", [])
	return lista.has(modo)


func _jogador_id() -> String:
	return "jogador"


func _entrada_de_resultado(modo: String, resultado: Dictionary) -> Dictionary:
	var s := _save()
	var entry := resultado.duplicate(true)
	entry["id"] = _jogador_id()
	entry["jogador"] = true
	entry["nome"] = str(s.save_data.get("nome", "Herói")) if s else "Herói"
	entry["classe"] = str(resultado.get("classe", s.save_data.get("classe", "warrior") if s else "warrior"))
	entry["nivel"] = int(resultado.get("nivel", s.save_data.get("nivel", 1) if s else 1))
	entry["poder"] = get_poder()
	entry["pb"] = get_pb()
	entry["torre"] = int(resultado.get("torre", s.save_data.get("torre", 0) if s else 0))
	if not entry.has("timestamp") or str(entry.get("timestamp", "")).is_empty():
		entry["timestamp"] = Time.get_datetime_string_from_unix_time(now_unix())
	if not entry.has("pontuacao"):
		entry["pontuacao"] = _score_for(modo, entry)
	return entry


func _entrada_poder() -> Dictionary:
	var s := _save()
	return {
		"id": _jogador_id(),
		"jogador": true,
		"nome": str(s.save_data.get("nome", "Herói")) if s else "Herói",
		"classe": str(s.save_data.get("classe", "warrior")) if s else "warrior",
		"nivel": int(s.save_data.get("nivel", 1)) if s else 1,
		"poder": get_poder(),
		"pontuacao": get_poder(),
		"pb": get_pb(),
		"torre": int(s.save_data.get("torre", 0)) if s else 0,
		"set": _resumo_set(),
		"timestamp": Time.get_datetime_string_from_unix_time(now_unix()),
	}


func _resumo_set() -> String:
	var s := _save()
	if s == null:
		return ""
	var nomes: PackedStringArray = []
	for it in _equipped_items(s.save_data):
		nomes.append(str(it.get("nome", it.get("id", "?"))))
	return ", ".join(nomes)


func _normalizar_entrada(tabela: String, entrada: Dictionary) -> Dictionary:
	var entry := entrada.duplicate(true)
	if not entry.has("id"):
		entry["id"] = str(entry.get("nome", "anon"))
	if not entry.has("timestamp") or str(entry.get("timestamp", "")).is_empty():
		entry["timestamp"] = Time.get_datetime_string_from_unix_time(now_unix())
	if tabela == "poder":
		if not entry.has("poder"):
			entry["poder"] = int(entry.get("pontuacao", entry.get("BP", 0)))
		entry["pontuacao"] = int(entry.get("poder", 0))
	elif not entry.has("pontuacao"):
		entry["pontuacao"] = _score_for(tabela, entry)
	return entry


func _score_for(modo_id: String, entry: Dictionary) -> int:
	var id := resolve_id(modo_id)
	var onda := int(entry.get("onda", 0))
	var fase := int(entry.get("fase", 1))
	var mortes := int(entry.get("mortes", 0))
	var estrelas := int(entry.get("estrelas", 0))
	var ciclo := int(entry.get("ciclo", 1))
	match id:
		"torre":
			return fase * 100 + mortes * 2 + estrelas * 25
		"torre_infernal":
			return fase * 180 + mortes * 3 + estrelas * 40
		"arena":
			return int(entry.get("vitorias", 0)) * 120 + mortes * 3 + int(entry.get("pb", 0))
		"chefes":
			return fase * 80 + maxi(0, 1000 - int(entry.get("tempo", 0))) + estrelas * 40
		"ascensao":
			return fase * 140 + mortes * 2 + estrelas * 30
		"tita":
			return int(entry.get("dano_causado", 0)) + estrelas * 200 + maxi(0, 600 - int(entry.get("tempo", 0)))
		"sobrevivencia_extrema":
			return onda * 80 + mortes * 3 + ciclo * 30
		"poder":
			return int(entry.get("poder", 0))
		_:
			return onda * 50 + mortes * 2 + ciclo * 20


func _sorted_ranking(tabela: String, rows: Array, top_n: int) -> Array:
	var clean: Array = []
	for r in rows:
		if r is Dictionary:
			clean.append(r)
	if tabela == "poder":
		clean.sort_custom(func(a, b): return _poder_before(a, b))
	else:
		clean.sort_custom(func(a, b): return _rank_before(a, b))
	if clean.size() > top_n:
		clean = clean.slice(0, top_n)
	return clean


func _rank_before(a: Dictionary, b: Dictionary) -> bool:
	var keys := [
		["pontuacao", true],
		["onda", true],
		["fase", true],
		["mortes", true],
		["estrelas", true],
	]
	for pair in keys:
		var k: String = pair[0]
		var va := float(a.get(k, 0))
		var vb := float(b.get(k, 0))
		if va != vb:
			return va > vb
	var ta := float(a.get("tempo", 0.0))
	var tb := float(b.get("tempo", 0.0))
	if ta > 0.0 and tb > 0.0 and ta != tb:
		return ta < tb
	var sa := str(a.get("timestamp", ""))
	var sb := str(b.get("timestamp", ""))
	if sa != sb and not sa.is_empty() and not sb.is_empty():
		return sa < sb
	return false


func _poder_before(a: Dictionary, b: Dictionary) -> bool:
	var pa := int(a.get("poder", a.get("pontuacao", 0)))
	var pb := int(b.get("poder", b.get("pontuacao", 0)))
	if pa != pb:
		return pa > pb
	var ta := int(a.get("torre", 0))
	var tb := int(b.get("torre", 0))
	if ta != tb:
		return ta > tb
	var na := int(a.get("nivel", 0))
	var nb := int(b.get("nivel", 0))
	if na != nb:
		return na > nb
	var sa := str(a.get("timestamp", ""))
	var sb := str(b.get("timestamp", ""))
	if sa != sb and not sa.is_empty() and not sb.is_empty():
		return sa < sb
	return false


func _substituir_jogador(ranking: Array, entry: Dictionary) -> Array:
	var pid := str(entry.get("id", _jogador_id()))
	var out: Array = []
	for r in ranking:
		if r is Dictionary and str(r.get("id", "")) == pid:
			continue
		out.append(r)
	return out


func _garantir_jogador_poder(ranking: Array) -> Array:
	var entry := _entrada_poder()
	var out := _substituir_jogador(ranking, entry)
	out.append(entry)
	return out


func _misturar_simulados(tabela: String, ranking: Array) -> Array:
	var ids := {}
	for r in ranking:
		if r is Dictionary:
			ids[str(r.get("id", ""))] = true
	var out := ranking.duplicate(true)
	for bot in data.get("oponentes_simulados", []):
		if not (bot is Dictionary):
			continue
		var bid := str(bot.get("id", ""))
		if ids.has(bid):
			continue
		var row := {
			"id": bid,
			"jogador": false,
			"simulado": true,
			"nome": str(bot.get("nome", bid)),
			"classe": str(bot.get("classe", "warrior")),
			"nivel": int(bot.get("nivel", 1)),
			"poder": int(bot.get("poder", 1)),
			"pb": int(bot.get("pb", 0)),
			"torre": int(bot.get("torre", 0)),
			"pontuacao": int(bot.get("poder", 1)) if tabela == "poder" else int(bot.get("pontuacao", 0)),
			"onda": int(bot.get("pontuacao", 0) / 50),
			"fase": 1,
			"mortes": 0,
			"estrelas": 0,
			"tempo": 0.0,
			"timestamp": "2026-01-01T00:00:00",
		}
		out.append(row)
	return out


func _importar_fontes() -> void:
	var s := _save()
	if s == null:
		return
	var endless = s.save_data.get("endless_ranking", [])
	if endless is Array and not endless.is_empty():
		var tabela: Array = _bloco().get("tabelas", {}).get("sobrevivencia", [])
		if tabela.is_empty():
			for row in endless:
				if not (row is Dictionary):
					continue
				var entry := {
					"id": "legado_%d" % int(row.get("onda", 0)),
					"pontuacao": _score_for("sobrevivencia", {"onda": int(row.get("onda", 0)), "mortes": int(row.get("mortes", 0)), "ciclo": 1}),
					"onda": int(row.get("onda", 0)),
					"fase": 1,
					"mortes": int(row.get("mortes", 0)),
					"estrelas": 0,
					"tempo": 0.0,
					"classe": str(row.get("classe", "warrior")),
					"nivel": int(row.get("nivel", 1)),
					"timestamp": str(row.get("timestamp", "2026-01-01T00:00:00")),
				}
				tabela.append(entry)
			_bloco()["tabelas"]["sobrevivencia"] = tabela
	var mm := _modes()
	if mm != null and mm.has_method("get_ranking"):
		for modo in data.get("modos_com_ranking", []):
			var rows: Array = mm.get_ranking(str(modo), 999)
			if rows is Array and not rows.is_empty():
				_bloco()["tabelas"][str(modo)] = rows.duplicate(true)


func _espelhar_mode_manager(modo: String, entry: Dictionary) -> void:
	if modo == "poder" or not _modo_tem_ranking(modo):
		return
	var mm := _modes()
	if mm != null and mm.has_method("record_score"):
		mm.record_score(modo, entry)
		return
	var s := _save()
	if s == null:
		return
	if not (s.save_data.get(MODE_RANKING_KEY, null) is Dictionary):
		return
	var all: Dictionary = s.save_data[MODE_RANKING_KEY]
	var ranking: Array = all.get(modo, [])
	if not (ranking is Array):
		ranking = []
	ranking = ranking.duplicate(true)
	ranking.append(entry.duplicate(true))
	all[modo] = _sorted_ranking(modo, ranking, ranking_top_n())
	s.save_data[MODE_RANKING_KEY] = all


func _periodo_id(tipo: String, ts: int) -> String:
	match tipo:
		"diario", "dia":
			return _day_key(ts)
		"semanal", "semana":
			return _week_key(ts)
		"temporada":
			return _season_key(ts)
		_:
			return _day_key(ts)


func _day_key(ts: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(ts)
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


func _week_key(ts: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(ts)
	var weekday := int(d.weekday)
	var days_from_monday := (weekday + 6) % 7
	return _day_key(ts - days_from_monday * 86400)


func _season_key(ts: int) -> String:
	var cfg: Dictionary = data.get("periodos", {}).get("temporada", {})
	var epoch := int(cfg.get("epoch_unix", 1767225600))
	var dias := maxi(1, int(cfg.get("duracao_dias", 28)))
	var idx := int(floor(float(ts - epoch) / float(dias * 86400)))
	return "T%d" % idx


func _maybe_reset_periods() -> void:
	if _resetting:
		return
	_resetting = true
	var bloco := _bloco()
	var ts := now_unix()
	var periodos: Dictionary = bloco.get("periodos", {})
	var changed := false
	for tipo in ["diario", "semanal", "temporada"]:
		var atual := _periodo_id(tipo, ts)
		var antigo := str(periodos.get(tipo, ""))
		if antigo != "" and antigo != atual:
			_fechar_periodo(tipo, antigo)
			changed = true
		periodos[tipo] = atual
	bloco["periodos"] = periodos
	if str(bloco.get("caixa_dia", {}).get("id", "")) != str(periodos.get("diario", "")):
		bloco["caixa_dia"] = {"id": str(periodos.get("diario", "")), "usadas": 0}
	if str(bloco.get("arena_dia", {}).get("id", "")) != str(periodos.get("diario", "")):
		bloco["arena_dia"] = {"id": str(periodos.get("diario", "")), "lutas": 0}
	_resetting = false
	if changed:
		_persist()


func _fechar_periodo(tipo: String, periodo_id: String) -> void:
	var bloco := _bloco()
	var hist: Array = bloco.get("historico_periodos", [])
	hist.append({
		"tipo": tipo,
		"id": periodo_id,
		"liga": str(bloco.get("liga_vista", "bronze")),
		"poder": int(bloco.get("poder_visto", 0)),
		"pb": int(bloco.get("pb_visto", 0)),
	})
	while hist.size() > 24:
		hist.pop_front()
	bloco["historico_periodos"] = hist
	# Novo período usa id novo; o resgate antigo fica na chave antiga e não bloqueia o período seguinte.


func _chave_resgate(periodo: String, tipo: String) -> String:
	return "%s:%s:%s" % [periodo, periodo_atual(periodo), tipo]


func _ja_resgatou(periodo: String, tipo: String) -> bool:
	var resgates: Dictionary = _bloco().get("resgates", {})
	return bool(resgates.get(_chave_resgate(periodo, tipo), false))


func _marcar_resgate(periodo: String, tipo: String) -> void:
	var resgates: Dictionary = _bloco().get("resgates", {})
	resgates[_chave_resgate(periodo, tipo)] = true
	_bloco()["resgates"] = resgates


func _faixa_posicao(pos: int) -> String:
	if pos <= 0:
		return ""
	if pos == 1:
		return "1"
	if pos == 2:
		return "2"
	if pos == 3:
		return "3"
	if pos <= 10:
		return "4-10"
	return ""


func _recompensa_posicao(periodo: String) -> Dictionary:
	var tabela: Dictionary = data.get("recompensas_posicao", {}).get(periodo, {})
	if tabela.is_empty():
		return {}
	var pos := get_posicao_jogador("poder")
	var faixa := _faixa_posicao(pos)
	if faixa == "" or not tabela.has(faixa):
		return {}
	var premio: Dictionary = (tabela[faixa] as Dictionary).duplicate(true)
	premio.erase("origem")
	return {
		"periodo": periodo,
		"tipo": "posicao",
		"posicao": pos,
		"faixa": faixa,
		"premio": premio,
		"periodo_id": periodo_atual(periodo),
	}


func _recompensa_liga(periodo: String) -> Dictionary:
	var liga := get_liga()
	var tabela: Dictionary = data.get("recompensas_liga", {})
	if not tabela.has(liga):
		return {}
	var premio: Dictionary = (tabela[liga] as Dictionary).duplicate(true)
	premio.erase("origem")
	return {
		"periodo": periodo,
		"tipo": "liga",
		"liga": liga,
		"premio": premio,
		"periodo_id": periodo_atual(periodo),
	}


func _entregar_recompensa(premio: Dictionary, motivo: String) -> Dictionary:
	if premio.is_empty():
		return _ok("Nada a entregar")
	var moedas := {}
	var mats := {}
	var eco := _eco()
	for k in premio:
		var key := str(k)
		if key in ["origem", "nota"]:
			continue
		var qtd := int(premio[k])
		if qtd == 0:
			continue
		var cid := key
		if eco != null and eco.has_method("canonical_id"):
			cid = str(eco.canonical_id(key))
		var eh_moeda := false
		if eco != null and eco.has_method("currency_def"):
			eh_moeda = not eco.currency_def(cid).is_empty()
		elif key in ["ouro", "cristais", "jade", "pb", "frag", "essencia", "pontos_espirituais", "frag_menor", "frag_medio", "frag_maior"]:
			eh_moeda = true
			cid = key
		if eh_moeda:
			moedas[cid] = int(moedas.get(cid, 0)) + qtd
		else:
			mats[key] = int(mats.get(key, 0)) + qtd
	if not moedas.is_empty():
		if eco != null and eco.has_method("add_many"):
			var add_res: Dictionary = eco.add_many(moedas, motivo)
			if not bool(add_res.get("ok", false)):
				return add_res
		else:
			var s := _save()
			if s == null:
				return _fail("SaveManager ausente")
			for cid in moedas:
				if cid in ["frag", "essencia", "frag_menor", "frag_medio", "frag_maior"]:
					if not (s.save_data.get("mat", null) is Dictionary):
						s.save_data["mat"] = {}
					s.save_data["mat"][cid] = int(s.save_data["mat"].get(cid, 0)) + int(moedas[cid])
				else:
					s.save_data[cid] = int(s.save_data.get(cid, 0)) + int(moedas[cid])
	if not mats.is_empty():
		var s2 := _save()
		if s2 == null:
			return _fail("SaveManager ausente")
		if not (s2.save_data.get("mat", null) is Dictionary):
			s2.save_data["mat"] = {}
		for mk in mats:
			s2.save_data["mat"][mk] = int(s2.save_data["mat"].get(mk, 0)) + int(mats[mk])
			if str(mk) == "pedra":
				s2.save_data["mat"]["pedra_1"] = int(s2.save_data["mat"].get("pedra", 0))
	if moedas.has("pb"):
		_apos_pb(get_pb() - int(moedas["pb"]), motivo)
	return _ok("Recompensa entregue", {"moedas": moedas, "materiais": mats})


func _avisar_recompensas() -> void:
	for rec in recompensas_disponiveis():
		recompensa_disponivel.emit(str(rec.get("periodo", "")), rec)
