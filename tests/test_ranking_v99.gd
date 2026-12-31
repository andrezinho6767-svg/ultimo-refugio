extends SceneTree
# Suíte do Ranking de Poder e da moeda PB (mapa v99).
# Cobre fórmula de poder, ganho/perda de PB, ligas, desempate, top N,
# períodos com tempo injetável, recompensas únicas via EconomyManager e roundtrip.

const _RankingScript := preload("res://scripts/systems/RankingManager.gd")

var passes := 0
var fails := 0
var rank: Node = null


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var eco := root.get_node_or_null("EconomyManager")
	check(save != null, "SaveManager autoload presente")
	check(eco != null, "EconomyManager autoload presente")
	check(FileAccess.file_exists("res://data/ranking.json"), "data/ranking.json existe")
	check(FileAccess.file_exists("res://docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md"), "mapa v99 presente em docs/")
	check(FileAccess.file_exists("res://scripts/systems/RankingManager.gd"), "RankingManager.gd existe")
	if save == null or eco == null:
		_finish()
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	eco.set_auto_store(false)
	eco.clear_now_override()
	eco.reset_economy()

	rank = _RankingScript.new()
	rank.name = "RankingManagerTeste"
	root.add_child(rank)
	rank.configurar(save, eco, null)
	rank.set_auto_store(false)
	rank.load_data()
	rank.ensure_save_fields()

	# Relógio fixo: 2026-12-31 12:00:00 UTC
	var t0 := 1798718400
	rank.set_now_unix(t0)
	eco.set_now_unix(t0)

	_test_nomenclatura_e_catalogo()
	_test_poder(save)
	_test_pb_ganho_perda(save, eco)
	_test_ligas()
	_test_ranking_desempate()
	_test_periodos_e_recompensas(eco)
	_test_arvore_marcos_caixa_passe(eco)
	_test_arena(eco)
	_test_mode_manager_compat(save)
	_test_roundtrip(save, eco)

	save.save_data = orig
	save.store()
	eco.clear_now_override()
	eco.set_auto_store(true)
	eco.reload_from_save()
	rank.queue_free()
	_finish()


func _test_nomenclatura_e_catalogo() -> void:
	var data: Dictionary = rank.data
	check(str(data.get("nomenclatura", {}).get("poder", {}).get("papel", "")) == "forca_do_heroi", "Poder de Batalha é a força do herói")
	check(str(data.get("nomenclatura", {}).get("moeda_pb", {}).get("papel", "")) == "moeda", "PB da economia é moeda gasta na árvore")
	check(int(data.get("pontos_batalha", {}).get("PB_VITORIA", 0)) == 2, "PB_VITORIA = 2 (v99 8.1)")
	check(int(data.get("pontos_batalha", {}).get("PB_ARENA", 0)) == 5, "PB_ARENA = 5 (v99 5.6/8.1)")
	check(int(data.get("pontos_batalha", {}).get("PB_CHEFE_MIN", 0)) == 100, "PB_CHEFE_MIN = 100")
	check(int(data.get("pontos_batalha", {}).get("PB_CHEFE_MAX", 0)) == 2000, "PB_CHEFE_MAX = 2000")
	check(int(data.get("pontos_batalha", {}).get("SUPER_PB_A_CADA_DANO", 0)) == 300, "Titã: 1 PB a cada 300 de dano")
	check(int(data.get("poder_batalha", {}).get("teto", 0)) == 50000000, "Teto de Poder = 50.000.000")
	check(int(data.get("poder_batalha", {}).get("PB_PESO_MAIS", 0)) == 65, "PB_PESO_MAIS = 65")
	check(int(data.get("arena", {}).get("ARENA_RIVAIS", 0)) == 4, "ARENA_RIVAIS = 4")
	check(int(data.get("arvore", {}).get("PB_CUSTO_BASE", 0)) == 5, "PB_CUSTO_BASE = 5")
	var limites: Array = data.get("arena", {}).get("ARENA_LIMITE_PASSE", [])
	check(limites.size() == 4 and int(limites[0]) == 5 and int(limites[3]) == 20, "Limites de arena por passe 5/10/15/20")
	var obtido = _RankingScript.obter()
	check(obtido != null, "RankingManager.obter() devolve instância sem autoload")


func _test_poder(save: Node) -> void:
	save.save_data["eq"] = {}
	save.save_data["nivel"] = 1
	save.save_data["ranking_v99"]["arvore"] = {}
	rank.clear_poder_override()
	var baixo: Dictionary = rank.calcular_poder()
	check(int(baixo.get("poder", 0)) >= 1, "Poder mínimo é pelo menos 1")
	save.save_data["eq"] = {
		"arma": {
			"nome": "Lança",
			"forge": 20,
			"plus": 20,
			"r": 8,
			"evo": 3,
			"pd": 5,
			"sockets": 2,
			"bencao": 4,
			"qualidade_nivel": 5,
			"star": 10,
			"gems": ["dragao_2", "furia_2"],
			"ref": {"atk": 20, "def": 20, "vida": 20, "vel": 20},
			"stats": {"atk": 400, "def": 200, "vida": 800, "crit": 50},
		}
	}
	save.save_data["nivel"] = 100
	save.save_data["bonus_atributos"] = 2000
	var arv := {}
	for no in rank.data.get("arvore", {}).get("nos", []):
		arv[str(no.get("id", ""))] = int(no.get("nivel_max", 0))
	save.save_data["ranking_v99"]["arvore"] = arv
	var alto: Dictionary = rank.calcular_poder()
	check(int(alto.get("poder", 0)) > int(baixo.get("poder", 0)), "Poder sobe com plus, raridade, árvore e nível")
	check(int(alto.get("poder", 0)) <= 50000000, "Poder respeita o teto v99")
	check(is_equal_approx(float(alto.get("valores", {}).get("mais", 0.0)), 1.0), "Eixo plus chega a 1.0 com +20")
	rank.set_poder_override(1000)
	check(rank.get_poder() == 1000, "Override de poder vale para testes de liga")
	rank.clear_poder_override()


func _test_pb_ganho_perda(save: Node, eco: Node) -> void:
	eco.reset_economy()
	rank.ensure_save_fields()
	var g_vit: Dictionary = rank.calcular_ganho_pb({"modo": "campanha", "vitoria": true})
	check(int(g_vit.get("pb", 0)) == 2, "Vitória normal rende PB_VITORIA = 2")
	var g_der: Dictionary = rank.calcular_ganho_pb({"modo": "campanha", "vitoria": false})
	check(int(g_der.get("pb", -1)) == 0, "Derrota não rende PB no mapa v99")
	var g_arena: Dictionary = rank.calcular_ganho_pb({"modo": "arena", "vitoria": true})
	check(int(g_arena.get("pb", 0)) == 5, "Vitória de arena rende PB_ARENA = 5")
	rank.set_poder_override(1)
	var g_chefe_min: Dictionary = rank.calcular_ganho_pb({"modo": "chefes", "vitoria": true, "poder": 1})
	check(int(g_chefe_min.get("pb", 0)) == 100, "Chefe com poder mínimo rende PB_CHEFE_MIN")
	var g_chefe_max: Dictionary = rank.calcular_ganho_pb({"modo": "chefes", "vitoria": true, "poder": 50000000})
	check(int(g_chefe_max.get("pb", 0)) == 2000, "Chefe com poder máximo rende PB_CHEFE_MAX")
	var g_tita: Dictionary = rank.calcular_ganho_pb({"modo": "tita", "vitoria": true, "dano_causado": 900})
	check(int(g_tita.get("pb", 0)) == 3, "Titã converte 900 de dano em 3 PB")
	rank.clear_poder_override()

	var antes: int = eco.get_balance("pb")
	var add_res: Dictionary = rank.adicionar_pb(12, "teste")
	check(bool(add_res.get("ok", false)) and eco.get_balance("pb") == antes + 12, "adicionar_pb credita a moeda no EconomyManager")
	check(int(save.save_data.get("pb", 0)) == eco.get_balance("pb"), "PB espelha save.pb")
	var spend: Dictionary = rank.remover_pb(5, "teste_perda")
	check(bool(spend.get("ok", false)) and eco.get_balance("pb") == antes + 7, "remover_pb debita a moeda")
	var over: Dictionary = rank.remover_pb(999999, "teste_over")
	check(not bool(over.get("ok", false)), "remover_pb recusa saldo insuficiente")

	var r: Dictionary = rank.aplicar_resultado({"modo": "campanha", "vitoria": true, "onda": 3, "mortes": 4})
	check(bool(r.get("ok", false)) and int(r.get("pb_ganho", 0)) == 2, "aplicar_resultado de vitória soma 2 PB")


func _test_ligas() -> void:
	rank.set_poder_override(0)
	rank.sincronizar()
	check(rank.get_liga() == "bronze", "Poder 0 fica em Bronze")
	rank.set_poder_override(1000)
	rank.sincronizar()
	check(rank.get_liga() == "prata", "Poder 1000 promove a Prata (ranking_tiers)")
	rank.set_poder_override(25000)
	rank.sincronizar()
	check(rank.get_liga() == "diamante", "Poder 25000 promove a Diamante")
	rank.set_poder_override(500)
	rank.sincronizar()
	check(rank.get_liga() == "bronze", "Queda de poder rebaixa a liga")
	check(rank.list_ligas().size() == 5, "Ligas de ranking usam as 5 faixas do repo; o mapa não traz 10 ligas de arena")
	rank.clear_poder_override()


func _test_ranking_desempate() -> void:
	var save := root.get_node_or_null("SaveManager")
	save.save_data["ranking_v99"]["tabelas"] = {}
	rank.data["offline"]["simular_oponentes"] = false
	rank.registrar_entrada("arena", {"id": "a", "pontuacao": 200, "onda": 3, "fase": 1, "mortes": 6, "estrelas": 1, "tempo": 30.0, "timestamp": "2026-01-02T00:00:00"})
	rank.registrar_entrada("arena", {"id": "b", "pontuacao": 200, "onda": 3, "fase": 1, "mortes": 9, "estrelas": 1, "tempo": 30.0, "timestamp": "2026-01-02T00:00:01"})
	rank.registrar_entrada("arena", {"id": "c", "pontuacao": 100, "onda": 9, "fase": 2, "mortes": 20, "estrelas": 3, "tempo": 10.0, "timestamp": "2026-01-01T00:00:00"})
	var tabela: Array = rank.get_ranking("arena", 10)
	var ids: Array = []
	for row in tabela:
		if not bool(row.get("simulado", false)):
			ids.append(str(row.get("id", "")))
	check(ids.size() >= 3, "Ranking da arena guarda as entradas locais")
	check(str(ids[0]) == "b" and str(ids[1]) == "a", "Desempate ModeManager: mesma pontuação, mais mortes fica à frente")
	check(str(ids[2]) == "c", "Menor pontuação fica depois")

	rank.registrar_entrada("arena", {"id": "d", "pontuacao": 200, "onda": 3, "fase": 1, "mortes": 9, "estrelas": 1, "tempo": 20.0, "timestamp": "2026-01-03T00:00:00"})
	tabela = rank.get_ranking("arena", 10)
	var primeiro_local := ""
	for row in tabela:
		if not bool(row.get("simulado", false)):
			primeiro_local = str(row.get("id", ""))
			break
	check(primeiro_local == "d", "Desempate seguinte: menor tempo vence")

	for i in 12:
		rank.registrar_entrada("torre", {"id": "t%d" % i, "pontuacao": 50 + i, "fase": i + 1, "mortes": i, "estrelas": 1, "tempo": 40.0, "timestamp": "2026-02-%02dT00:00:00" % (i + 1)})
	var top: Array = rank.get_ranking("torre")
	check(top.size() == 10, "get_ranking respeita top N = 10")
	var top3: Array = rank.get_ranking("torre", 3)
	check(top3.size() == 3, "get_ranking aceita top N customizado")

	rank.set_poder_override(999999)
	rank.registrar_entrada("poder", rank._entrada_poder())
	for i in 6:
		rank.registrar_entrada("poder", {"id": "p%d" % i, "poder": 1000 + i * 10, "torre": i, "nivel": 5, "timestamp": "2026-04-%02dT00:00:00" % (i + 1)})
	var pos: int = rank.get_posicao_jogador("poder")
	check(pos >= 1, "Jogador tem posição no Ranking de Poder")
	var poder_tab: Array = rank.get_ranking("poder", 5)
	check(poder_tab.size() == 5, "Ranking de Poder aceita top N")
	check(poder_tab.size() >= 2 and int(poder_tab[0].get("poder", 0)) >= int(poder_tab[1].get("poder", 0)), "Ranking de Poder ordena do maior para o menor")
	rank.data["offline"]["simular_oponentes"] = true
	rank.clear_poder_override()


func _test_periodos_e_recompensas(eco: Node) -> void:
	var t0 := 1798718400
	rank.set_now_unix(t0)
	rank._maybe_reset_periods()
	var dia0: String = rank.periodo_atual("diario")
	var sem0: String = rank.periodo_atual("semanal")
	var temp0: String = rank.periodo_atual("temporada")
	check(dia0 != "" and sem0 != "" and temp0 != "", "Períodos diário/semanal/temporada têm id")

	rank.set_poder_override(9999999)
	rank.registrar_entrada("poder", rank._entrada_poder())
	var disp: Array = rank.recompensas_disponiveis()
	check(disp.size() >= 1, "Há recompensa disponível para o período atual")
	var ouro_antes: int = eco.get_ouro()
	var res: Dictionary = rank.resgatar_recompensa("diario", "posicao")
	check(bool(res.get("ok", false)), "Resgate diário de posição entrega via EconomyManager")
	check(eco.get_ouro() > ouro_antes, "Resgate diário credita ouro")
	var again: Dictionary = rank.resgatar_recompensa("diario", "posicao")
	check(not bool(again.get("ok", false)), "Resgate diário é único no período")

	var liga_res: Dictionary = rank.resgatar_recompensa("semanal", "liga")
	check(bool(liga_res.get("ok", false)), "Resgate semanal de liga funciona")
	var liga_again: Dictionary = rank.resgatar_recompensa("semanal", "liga")
	check(not bool(liga_again.get("ok", false)), "Resgate de liga é único na semana")

	rank.set_now_unix(t0 + 86400)
	check(rank.periodo_atual("diario") != dia0, "Virada de dia com tempo injetável troca o período diário")
	var res2: Dictionary = rank.resgatar_recompensa("diario", "posicao")
	check(bool(res2.get("ok", false)), "Novo dia libera novo resgate diário")

	rank.set_now_unix(t0 + 8 * 86400)
	check(rank.periodo_atual("semanal") != sem0, "Virada semanal com tempo injetável")
	rank.set_now_unix(t0 + 29 * 86400)
	check(rank.periodo_atual("temporada") != temp0, "Virada de temporada de 28 dias")
	rank.set_now_unix(t0)
	rank.clear_poder_override()


func _test_arvore_marcos_caixa_passe(eco: Node) -> void:
	eco.reset_economy()
	rank.ensure_save_fields()
	var save := root.get_node_or_null("SaveManager")
	save.save_data["ranking_v99"]["caixa_dia"] = {"id": rank.periodo_atual("diario"), "usadas": 0}
	save.save_data["ranking_v99"]["passe_pb_dia"] = ""
	save.save_data["ranking_v99"]["arvore"] = {}
	save.save_data["ranking_v99"]["marcos"] = {}
	save.save_data["ranking_v99"]["vitorias"] = 0
	rank.adicionar_pb(20, "prep_arvore")
	check(rank.custo_arvore("raiz") == 5, "Custo do primeiro nível da raiz é PB_CUSTO_BASE * 1 = 5")
	var sobe: Dictionary = rank.subir_no("raiz")
	check(bool(sobe.get("ok", false)) and rank.nivel_no("raiz") == 1, "Subir a raiz gasta 5 PB")
	check(rank.custo_arvore("raiz") == 10, "Segundo nível da raiz custa 10 PB")
	var filho_cedo: Dictionary = rank.subir_no("olho")
	check(not bool(filho_cedo.get("ok", false)), "Nó filho exige pai em nível ≥1")
	rank.subir_no("forca")
	var filho: Dictionary = rank.subir_no("olho")
	check(bool(filho.get("ok", false)), "Com Força no nível 1, Precisão pode subir")

	save.save_data["ranking_v99"]["vitorias"] = 1
	var marcos: Array = rank.marcos_disponiveis()
	var tem_v1 := false
	for m in marcos:
		if str(m.get("trilha", "")) == "vitorias" and int(m.get("meta", 0)) == 1:
			tem_v1 = true
			check(int(m.get("pb", 0)) == 10, "Primeiro marco de vitórias rende 10×(0+1) = 10 PB")
	check(tem_v1, "Marco de 1 vitória fica disponível")
	var pb_antes: int = eco.get_balance("pb")
	var mr: Dictionary = rank.resgatar_marco("vitorias", 1)
	check(bool(mr.get("ok", false)) and eco.get_balance("pb") == pb_antes + 10, "Resgate de marco credita PB")
	var mr2: Dictionary = rank.resgatar_marco("vitorias", 1)
	check(not bool(mr2.get("ok", false)), "Marco só pode ser resgatado uma vez")

	eco.add("cristais", 100, "prep_caixa")
	var c1: Dictionary = rank.comprar_caixa_batalha()
	check(bool(c1.get("ok", false)) and int(c1.get("pb", 0)) == 10, "Caixa de Batalha dá 10 PB por 20 cristais")
	rank.comprar_caixa_batalha()
	rank.comprar_caixa_batalha()
	var c4: Dictionary = rank.comprar_caixa_batalha()
	check(not bool(c4.get("ok", false)), "Caixa de Batalha respeita limite 3/dia")

	rank.definir_passe(1)
	var passe: Dictionary = rank.resgatar_pb_passe()
	check(bool(passe.get("ok", false)) and int(passe.get("pb", 0)) == 5, "Passe Básico concede 5 PB diários")
	var passe2: Dictionary = rank.resgatar_pb_passe()
	check(not bool(passe2.get("ok", false)), "PB diário do passe é único no dia")
	check(rank.limite_arena_hoje() == 10, "Passe Básico libera 10 lutas de arena")


func _test_arena(eco: Node) -> void:
	rank.definir_passe(0)
	var save := root.get_node_or_null("SaveManager")
	save.save_data["ranking_v99"]["arena_dia"] = {"id": rank.periodo_atual("diario"), "lutas": 0}
	var rivais: Array = rank.rivais_arena(false)
	check(rivais.size() == 4, "Arena monta ARENA_RIVAIS = 4 oponentes simulados")
	var espirituais: Array = rank.rivais_arena(true)
	check(int(espirituais[0].get("poder", 0)) == int(rivais[0].get("poder", 0)) * 3, "Arena Espiritual triplica o poder dos rivais")
	var ouro: int = eco.get_ouro()
	var cristais: int = eco.get_cristais()
	var pb: int = eco.get_balance("pb")
	var luta: Dictionary = rank.aplicar_resultado({"modo": "arena", "vitoria": true, "vitorias": 1, "mortes": 2})
	check(bool(luta.get("ok", false)), "Vitória de arena é aceita dentro do limite diário")
	check(eco.get_balance("pb") == pb + 5, "Arena credita PB_ARENA = 5")
	check(eco.get_ouro() == ouro + 350 and eco.get_cristais() == cristais + 8, "Prêmio clássico da arena: 350 ouro + 8 cristais")
	for _i in 4:
		rank.aplicar_resultado({"modo": "arena", "vitoria": false})
	var extra: Dictionary = rank.aplicar_resultado({"modo": "arena", "vitoria": true})
	check(not bool(extra.get("ok", false)), "Passe gratuito bloqueia a 6ª luta de arena no dia")


func _test_mode_manager_compat(save: Node) -> void:
	save.save_data["modos_ranking"] = {"arena": []}
	rank.registrar_entrada("arena", {
		"id": "jogador",
		"jogador": true,
		"pontuacao": 333,
		"onda": 2,
		"fase": 1,
		"mortes": 4,
		"estrelas": 0,
		"tempo": 18.0,
		"timestamp": "2026-03-01T00:00:00",
	})
	var espelho: Array = save.save_data.get("modos_ranking", {}).get("arena", [])
	check(espelho.size() >= 1, "Sem ModeManager, a entrada ainda espelha modos_ranking no formato do PR #9")
	check(int(espelho[0].get("pontuacao", 0)) == 333, "Espelho preserva pontuacao")

	var fake := FakeMode.new()
	fake.rows = [{
		"pontuacao": 900,
		"onda": 8,
		"fase": 2,
		"mortes": 11,
		"estrelas": 2,
		"tempo": 12.0,
		"timestamp": "2026-03-02T00:00:00",
		"id": "mode_row",
	}]
	rank.configurar(save, root.get_node_or_null("EconomyManager"), fake)
	var lido: Array = rank.get_ranking("arena", 20)
	var achou := false
	for row in lido:
		if str(row.get("id", "")) == "mode_row" or int(row.get("pontuacao", 0)) == 900:
			achou = true
	check(achou, "Adaptador lê ranking do ModeManager quando ele existe")
	rank.registrar_entrada("arena", {"id": "via_rank", "pontuacao": 50, "mortes": 1, "timestamp": "2026-03-03T00:00:00"})
	check(fake.recorded.size() >= 1, "Adaptador grava no ModeManager.record_score quando o método existe")
	rank.configurar(save, root.get_node_or_null("EconomyManager"), null)


func _test_roundtrip(save: Node, eco: Node) -> void:
	rank.adicionar_pb(7, "roundtrip")
	rank.subir_no("raiz")
	var snap_pb: int = eco.get_balance("pb")
	var snap_raiz: int = rank.nivel_no("raiz")
	var blob: Dictionary = rank.serialize()
	save.store()
	save.save_data["ranking_v99"] = {}
	save.save_data["pb"] = 0
	eco.reload_from_save()
	save.load_save()
	eco.reload_from_save()
	rank.reload_from_save()
	check(rank.nivel_no("raiz") == snap_raiz, "Roundtrip preserva a árvore em ranking_v99")
	check(eco.get_balance("pb") == snap_pb, "Roundtrip preserva a moeda PB")
	var restored: Dictionary = rank.deserialize(blob)
	check(bool(restored.get("ok", false)) and rank.nivel_no("raiz") == snap_raiz, "deserialize restaura o snapshot")
	check(save.save_data.has("ranking_v99"), "Save contém a chave extra ranking_v99")
	check(save.save_data.has("poder"), "Save contém save.poder separado da moeda PB")


func _finish() -> void:
	print("RESULTADO RANKING V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)


class FakeMode:
	extends Node
	var rows: Array = []
	var recorded: Array = []

	func get_ranking(_modo: String, _top_n: int = -1) -> Array:
		return rows.duplicate(true)

	func record_score(_modo: String, entrada: Dictionary) -> Dictionary:
		recorded.append(entrada.duplicate(true))
		rows.append(entrada.duplicate(true))
		return {"ok": true, "ranking": rows}
