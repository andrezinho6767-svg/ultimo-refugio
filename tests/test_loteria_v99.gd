extends SceneTree
# Suíte da Loteria v99 — caixas, cristais, distribuição de +, topo 10%, jackpot 1%,
# fallback, save.lot, histórico e roundtrip.

var passes := 0
var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _quase(observado: float, esperado: float, tol: float) -> bool:
	return absf(observado - esperado) <= tol


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var eco := root.get_node_or_null("EconomyManager")
	check(save != null, "SaveManager autoload presente")
	check(eco != null, "EconomyManager autoload presente")
	if save == null or eco == null:
		print("RESULTADO LOTERIA V99: %d PASS, %d FAIL" % [passes, fails])
		quit(1)
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	eco.set_auto_store(false)
	eco.clear_now_override()

	var LotScript := load("res://scripts/systems/LoteriaManager.gd")
	var lot: Node = LotScript.obter()
	check(lot != null, "LoteriaManager.obter() devolve instância")
	lot.set_auto_store(false)
	lot.set_now_unix(1798718400)
	lot.reset_estado()
	eco.reset_economy()

	check(FileAccess.file_exists("res://data/loteria.json"), "data/loteria.json existe")
	var valid: Dictionary = lot.validar_config()
	check(bool(valid.get("ok", false)), "configuração da loteria é válida")
	check(lot.caixas().size() == 4, "existem 4 caixas v99")

	var comum: Dictionary = lot.caixa("comum")
	var rara: Dictionary = lot.caixa("rara")
	var epica: Dictionary = lot.caixa("epica")
	var lendaria: Dictionary = lot.caixa("lendaria")
	check(int(comum.get("preco_cristais", 0)) == 50, "caixa Comum custa 50 cristais")
	check(int(rara.get("preco_cristais", 0)) == 120, "caixa Rara custa 120 cristais")
	check(int(epica.get("preco_cristais", 0)) == 250, "caixa Épica custa 250 cristais")
	check(int(lendaria.get("preco_cristais", 0)) == 500, "caixa Lendária custa 500 cristais")
	check(lot.custo_de("comum") == {"cristais": 50}, "custo_de(comum) usa cristais")
	check(lot.jackpot_de("comum") == {"cristais": 1000, "ouro": 25000}, "jackpot Comum = 50×20 cristais + 50×500 ouro")
	check(lot.jackpot_de("lendaria") == {"cristais": 10000, "ouro": 250000}, "jackpot Lendária = 500×20 cristais + 500×500 ouro")

	var plus_comum: Dictionary = lot.chances_plus("comum")
	check(float(plus_comum.get("1", 0)) == 51.0 and float(plus_comum.get("2", 0)) == 30.6 and float(plus_comum.get("3", 0)) == 18.4, "tabela de + da Comum é 51 / 30.6 / 18.4")
	var plus_lend: Dictionary = lot.chances_plus("lendaria")
	check(float(plus_lend.get("8", 0)) == 65.3 and float(plus_lend.get("12", 0)) == 1.0, "tabela de + da Lendária começa em 65.3 e termina em 1")

	# Distribuição de + com seed fixa e muitas amostras
	var sim_plus: Dictionary = lot.simular_plus("comum", 20000, 99)
	var n_plus := int(sim_plus.get("amostras", 0))
	var cplus: Dictionary = sim_plus.get("contagem", {})
	check(_quase(100.0 * float(cplus.get("1", 0)) / float(n_plus), 51.0, 2.0), "amostra de +1 da Comum fica perto de 51%")
	check(_quase(100.0 * float(cplus.get("2", 0)) / float(n_plus), 30.6, 2.0), "amostra de +2 da Comum fica perto de 30.6%")
	check(_quase(100.0 * float(cplus.get("3", 0)) / float(n_plus), 18.4, 2.0), "amostra de +3 da Comum fica perto de 18.4%")

	var sim_plus_l: Dictionary = lot.simular_plus("lendaria", 20000, 123)
	var cl: Dictionary = sim_plus_l.get("contagem", {})
	check(_quase(100.0 * float(cl.get("8", 0)) / 20000.0, 65.3, 2.0), "amostra de +8 da Lendária fica perto de 65.3%")
	check(_quase(100.0 * float(cl.get("12", 0)) / 20000.0, 1.0, 0.6), "amostra de +12 da Lendária fica perto de 1%")

	# Topo da faixa = 10%
	var sim_r: Dictionary = lot.simular_raridade("comum", 20000, 7)
	var cr: Dictionary = sim_r.get("contagem", {})
	var rmax := int(comum.get("r_max", 1))
	check(_quase(100.0 * float(cr.get(str(rmax), 0)) / 20000.0, 10.0, 1.5), "raridade do topo da Comum sai perto de 10%")

	var sim_j: Dictionary = lot.simular_jackpot(20000, 42)
	check(_quase(100.0 * float(sim_j.get("jackpots", 0)) / 20000.0, 1.0, 0.5), "jackpot sai perto de 1% em 20000 amostras")

	# IDs e raridades da seção 2.2
	save.save_data["classe"] = "warrior"
	var cat: Array = lot.catalogo_itens("comum", "warrior")
	check(cat.size() > 0, "catálogo da Comum não está vazio")
	var achou_id := false
	var raridades_ok := true
	for it in cat:
		if it is Dictionary:
			if str(it.get("id", "")) == "arma-warrior-0":
				achou_id = true
			var rr := int(it.get("r", -1))
			if rr < 0 or rr > 5:
				raridades_ok = false
			if str(it.get("id", "")).split("-").size() != 3:
				raridades_ok = false
	check(achou_id, "catálogo gera id arma-warrior-0")
	check(raridades_ok, "itens sorteáveis usam r 0–5 e id slot-(classe|x)-r")
	var cat_l: Array = lot.catalogo_itens("lendaria", "warrior")
	var divino := false
	for it2 in cat_l:
		if it2 is Dictionary and str(it2.get("id", "")) == "arma-warrior-5":
			divino = true
			check(str(it2.get("nome", "")).contains("Dragão Celestial"), "arma-warrior-5 usa o sufixo do Dragão Celestial")
	check(divino, "caixa Lendária inclui arma-warrior-5")

	# API do Visual: pagar e entregar separados
	eco.reset_economy()
	eco.add("cristais", 50, "teste_pagar")
	var pago: Dictionary = lot.pagar("comum", 1)
	check(bool(pago.get("ok", false)), "pagar debita a caixa pelo EconomyManager")
	check(eco.get_cristais() == 20, "pagar Comum deixa o saldo inicial de 20 cristais")
	check(lot.giros_pagos("comum") == 1, "pagar reserva 1 giro")
	var giro_pago: Dictionary = lot.girar("comum")
	check(bool(giro_pago.get("ok", false)), "girar consome o giro pago")
	check(lot.giros_pagos("comum") == 0, "girar zera a pendência da caixa")
	var premio_manual := {
		"tipo": "item",
		"caixa": "comum",
		"item": {"id": "anel-x-0", "nome": "Anel do Aprendiz", "slot": "anel", "classe": "x", "r": 0, "raridade": "Comum", "forge": 1, "plus": 1, "stats": {"atk": 4}},
		"id": "anel-x-0",
		"nome": "Anel do Aprendiz",
		"plus": 1,
	}
	var antes_ent: int = lot.estoque().size()
	var entregue: Dictionary = lot.entregar_premio(premio_manual)
	check(bool(entregue.get("ok", false)) and lot.estoque().size() == antes_ent + 1, "entregar_premio grava o item em save.lot")
	lot.adaptador_garantir()
	check(save.save_data.get("lot", null) is Array, "adaptador garante save.lot sem editar SaveManager")

	# Sem saldo: não debita e emite falha
	lot.reset_estado()
	eco.reset_economy()
	var cristais_ini: int = eco.get_cristais()
	check(cristais_ini == 20, "economia inicia com 20 cristais (seção 11)")
	var sem: Dictionary = lot.sortear("comum")
	check(not bool(sem.get("ok", false)), "sorteio Comum falha com 20 cristais")
	check(eco.get_cristais() == 20, "falha por saldo não debita cristais")
	check(lot.estoque().is_empty(), "falha por saldo não grava save.lot")

	# Sorteio pago: debita cristais e entrega item ou jackpot
	eco.add("cristais", 200, "teste_loteria")
	lot.set_seed(2026)
	lot.reset_estado()
	var antes_c: int = eco.get_cristais()
	var antes_lot: int = lot.estoque().size()
	var giro: Dictionary = lot.sortear("comum")
	check(bool(giro.get("ok", false)), "sorteio Comum com saldo conclui")
	var premio: Dictionary = giro.get("premio", {})
	if str(premio.get("tipo", "")) == "item":
		check(eco.get_cristais() == antes_c - 50, "sorteio Comum debita 50 cristais")
		check(lot.estoque().size() == antes_lot + 1, "item sorteado entra em save.lot")
		check(str(premio.get("id", "")).split("-").size() == 3, "prêmio item usa id slot-(classe|x)-r")
		var plus := int(premio.get("plus", 0))
		check(plus >= 1 and plus <= 3, "+ da caixa Comum fica entre +1 e +3")
	elif str(premio.get("tipo", "")) == "jackpot":
		check(eco.get_cristais() == antes_c - 50 + 1000, "jackpot da Comum debita 50 e credita 1000 cristais")
		check(int(premio.get("cristais", 0)) == 1000 and int(premio.get("ouro", 0)) == 25000, "jackpot da Comum credita 1000 cristais e 25000 ouro")
	else:
		check(false, "prêmio da Comum é item ou jackpot")

	# x10 / vários: 10 × preço da caixa, sem desconto inventado
	eco.add("cristais", 2000, "teste_x10")
	lot.set_seed(11)
	var antes_x: int = eco.get_cristais()
	var varios: Dictionary = lot.sortear_varios("comum", 10)
	check(bool(varios.get("ok", false)), "sortear_varios comum x10 conclui")
	check(int(varios.get("quantidade", 0)) == 10, "x10 devolve 10 prêmios")
	var premios_x: Array = varios.get("premios", [])
	check(premios_x.size() == 10, "lista de prêmios do x10 tem 10 entradas")
	var jack_c := 0
	for px in premios_x:
		if px is Dictionary and str(px.get("tipo", "")) == "jackpot":
			jack_c += 1
	check(eco.get_cristais() == antes_x - 500 + jack_c * 1000, "x10 debita 500 cristais e devolve jackpots pelo EconomyManager")

	# Fallback quando não há item na faixa
	lot.set_forcar_sem_item(true)
	eco.add("cristais", 80, "teste_fallback")
	var mats: Dictionary = save.save_data.get("mat", {})
	var pedra_antes := int(mats.get("pedra", 0))
	var broca_antes := int(mats.get("broca", 0))
	lot.set_seed(3)
	# Evita jackpot: tenta até sair fallback ou esgota algumas seeds
	var fb: Dictionary = {}
	for s in range(3, 80):
		lot.set_seed(s)
		var tentativa: Dictionary = lot.sortear("comum")
		if bool(tentativa.get("ok", false)) and str(tentativa.get("premio", {}).get("tipo", "")) == "fallback":
			fb = tentativa
			break
		if not bool(tentativa.get("ok", false)):
			eco.add("cristais", 50, "repor_fallback")
	check(not fb.is_empty(), "caixa sem item cai no fallback v99")
	if not fb.is_empty():
		var premio_fb: Dictionary = fb.get("premio", {})
		check(int(premio_fb.get("pedras", 0)) == 3 and str(premio_fb.get("material_id", "")) == "broca" and int(premio_fb.get("materiais", 0)) == 1, "fallback da Comum dá 3 pedras e 1 broca")
		mats = save.save_data.get("mat", {})
		check(int(mats.get("pedra", 0)) >= pedra_antes + 3, "fallback soma Pedra +1 em save.mat")
		check(int(mats.get("broca", 0)) >= broca_antes + 1, "fallback soma Broca em save.mat")
	lot.set_forcar_sem_item(false)

	# Fallback da Lendária: 2 pedras e 8 perolas
	var fb_l: Dictionary = lot._premio_fallback("lendaria")
	check(int(fb_l.get("pedras", 0)) == 2 and str(fb_l.get("material_id", "")) == "perola" and int(fb_l.get("materiais", 0)) == 8, "fallback da Lendária dá 2 pedras e 8 pérolas")

	# Histórico e roundtrip
	check(lot.historico(100).size() > 0, "histórico registra sorteios")
	var snap: Dictionary = lot.serialize()
	var hist_n: int = lot.historico(100).size()
	var lot_n: int = lot.estoque().size()
	save.store()
	save.save_data["lot"] = []
	save.save_data["loteria"] = {"historico": []}
	lot.deserialize({"loteria": {"historico": []}, "lot": []})
	save.load_save()
	eco.reload_from_save()
	lot.garantir_estado()
	check(lot.historico(100).size() == hist_n, "roundtrip preserva histórico da loteria")
	check(lot.estoque().size() == lot_n, "roundtrip preserva save.lot")
	check(save.save_data.get("lot", []) is Array, "save gravado contém save.lot")

	# deserialize direto
	lot.deserialize(snap)
	check(lot.estoque().size() == lot_n and lot.historico(100).size() == hist_n, "deserialize restaura estoque e histórico")

	save.save_data = orig
	save.store()
	eco.set_auto_store(true)
	eco.reload_from_save()
	lot.set_auto_store(true)
	lot.clear_now_override()

	print("RESULTADO LOTERIA V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
