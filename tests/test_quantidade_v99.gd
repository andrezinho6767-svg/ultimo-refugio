extends SceneTree
# Suíte do sistema de quantidade / hold-to-buy v99.
# Cobre máximo por saldo, limite, estoque e multi-recurso; atalhos com clamp;
# hold com tempo injetado e aceleração; validação e execução atômica.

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


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var eco := root.get_node_or_null("EconomyManager")
	var forge := root.get_node_or_null("ForgeSys")
	check(save != null, "SaveManager autoload presente")
	check(eco != null, "EconomyManager autoload presente")
	check(forge != null, "ForgeSys autoload presente")
	if save == null or eco == null or forge == null:
		_finish()
		return

	var QM := load("res://scripts/systems/QuantidadeManager.gd")
	check(QM != null, "QuantidadeManager.gd carrega")
	var qm: Node = QM.new()
	root.add_child(qm)
	qm.reload_config()

	var orig: Dictionary = save.save_data.duplicate(true)
	eco.set_auto_store(false)
	eco.clear_now_override()
	var t0 := 1798718400
	eco.set_now_unix(t0)

	check(FileAccess.file_exists("res://data/quantidade.json"), "data/quantidade.json existe")
	check(qm.has_method("calcular_maximo") and qm.has_method("aplicar_atalho"), "API de máximo e atalho disponível")
	check(qm.has_method("iniciar_hold") and qm.has_method("tick") and qm.has_method("confirmar"), "API de hold disponível")
	check(qm.has_signal("quantidade_mudou") and qm.has_signal("maximo_atingido"), "Sinais de quantidade e máximo existem")
	check(qm.has_signal("saldo_insuficiente") and qm.has_signal("executado"), "Sinais de saldo e execução existem")

	_test_maximo_loja(save, eco, qm)
	_test_maximo_conversao(save, eco, qm)
	_test_maximo_fusao(save, forge, qm)
	_test_maximo_generico(save, eco, forge, qm)
	_test_atalhos(save, eco, qm)
	_test_hold(save, eco, qm)
	_test_execucao_atomica(save, eco, forge, qm)
	_test_obter_sem_autoload(qm)

	save.save_data = orig
	save.store()
	eco.clear_now_override()
	eco.set_auto_store(true)
	eco.reload_from_save()
	qm.queue_free()
	_finish()


func _reset(save: Node, eco: Node, forge: Node) -> void:
	eco.reset_economy()
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eco.reload_from_save()
	forge.load_data()
	forge._ensure_save_state()
	for lv in range(1, 13):
		forge._set_stone_count(save.save_data, lv, 0)
	save.save_data.gem = {"dragao": 0, "fenix": 0, "tartaruga": 0, "furia": 0}
	save.save_data.gemas_por_grau = {}
	if forge.has_method("deserialize_gemas_por_grau"):
		forge.deserialize_gemas_por_grau({})


func _set_ouro(save: Node, eco: Node, valor: int) -> void:
	save.save_data["ouro"] = valor
	eco.reload_from_save()


func _test_maximo_loja(save: Node, eco: Node, qm: Node) -> void:
	_reset(save, eco, root.get_node("ForgeSys"))
	# Poção de Vida: 35 ouro, limite diário 20. Inicial 300 ouro → min(8, 20) = 8.
	_set_ouro(save, eco, 300)
	var plano: Dictionary = qm.calcular_maximo({"tipo": "loja", "item_id": "pocao_vida"})
	check(bool(plano.get("ok", false)) and int(plano.get("maximo", -1)) == 8, "Máximo da Poção de Vida com 300 ouro é 8 (300/35)")
	check(int(plano.get("custo_total", {}).get("ouro", 0)) == 280, "Custo total do máximo da poção é 280 ouro")

	_set_ouro(save, eco, 20)
	check(qm.maximo_loja("pocao_vida") == 0, "Sem ouro suficiente o máximo da loja é 0")

	_set_ouro(save, eco, 100000)
	check(qm.maximo_loja("pocao_vida") == 20, "Limite diário 20 restringe o máximo mesmo com ouro de sobra")
	eco.buy_shop_item("pocao_vida", 18)
	check(qm.maximo_loja("pocao_vida") == 2, "Limite diário restante após 18 compras é 2")

	eco.reset_economy()
	eco.add("jade", 200, "setup_jade")
	eco.add("cristais", 3, "setup_cristais_baixo")
	_set_ouro(save, eco, 10000)
	# Lâmina: 280 ouro + 5 cristais, limite semanal 1. Cristais 3+20 iniciais? reset dá 20 cristais.
	eco.reset_economy()
	_set_ouro(save, eco, 10000)
	save.save_data["cristais"] = 4
	eco.reload_from_save()
	# 4 cristais / 5 = 0 → máximo 0 (multi-moeda).
	check(qm.maximo_loja("lamina_crepusculo") == 0, "Lâmina multi-moeda zera se faltar Cristais")
	save.save_data["cristais"] = 20
	eco.reload_from_save()
	check(qm.maximo_loja("lamina_crepusculo") == 1, "Lâmina multi-moeda respeita limite semanal 1")

	var com_estoque: Dictionary = qm.calcular_maximo({
		"tipo": "loja",
		"item_id": "anel_ferro",
		"estoque": 3,
	})
	check(int(com_estoque.get("maximo", -1)) == 3, "Estoque informado na ação limita a compra semanalmente livre")


func _test_maximo_conversao(save: Node, eco: Node, qm: Node) -> void:
	_reset(save, eco, root.get_node("ForgeSys"))
	eco.add("frag_menor", 10, "setup_frag")
	# 5→1 (seção 3.5), sem limite diário. 10/5 = 2 lotes.
	check(qm.maximo_conversao("frag_menor", "frag_medio") == 2, "Conversão 5→1 com 10 fragmentos permite 2 lotes")
	var plano: Dictionary = qm.calcular_maximo({"tipo": "conversao", "de": "frag_menor", "para": "frag_medio"})
	check(int(plano.get("custo_unidade", {}).get("frag_menor", 0)) == 5, "Custo unitário da conversão é a taxa 'precisa'")
	check(int(plano.get("custo_total", {}).get("frag_menor", 0)) == 10, "Custo do máximo de 2 lotes é 10 Fragmentos Menores")

	eco.reset_economy()
	# Jade inicial 50, limite diário 20 → máximo 20 lotes (precisa=1).
	check(qm.maximo_conversao("jade", "ouro") == 20, "Conversão Jade→Ouro respeita limite diário 20")
	eco.convert("jade", "ouro", 5)
	check(qm.maximo_conversao("jade", "ouro") == 15, "Uso diário reduz o máximo restante da conversão")

	eco.reset_economy()
	eco.spend("jade", 50, "zera_jade")
	check(qm.maximo_conversao("jade", "ouro") == 0, "Sem Jade o máximo da conversão é 0")


func _test_maximo_fusao(save: Node, forge: Node, qm: Node) -> void:
	_reset(save, root.get_node("EconomyManager"), forge)
	forge._set_stone_count(save.save_data, 1, 25)
	check(qm.maximo_fusao_pedras(1) == 2, "25 Pedras +1 / razão 10 = máximo 2 fusões")
	forge._set_stone_count(save.save_data, 1, 9)
	check(qm.maximo_fusao_pedras(1) == 0, "9 Pedras +1 não alcançam a razão 10")
	forge._set_stone_count(save.save_data, 2, 10)
	check(qm.maximo_fusao_pedras(2) == 3, "10 Pedras +2 / razão 3 = máximo 3 fusões")
	check(qm.maximo_fusao_pedras(12) == 0, "Pedra +12 não funde")

	forge.add_gems("dragao", 8)
	check(qm.maximo_fusao_gemas("dragao") == 2, "8 gemas / razão escolhida 3 = máximo 2")


func _test_maximo_generico(save: Node, eco: Node, forge: Node, qm: Node) -> void:
	_reset(save, eco, forge)
	_set_ouro(save, eco, 200)
	forge._set_stone_count(save.save_data, 1, 5)
	# Refino +0→+1: 60 ouro + 2 pedras. min(200/60=3, 5/2=2) = 2.
	var plano: Dictionary = qm.calcular_maximo({
		"tipo": "generica",
		"custo_unidade": {"ouro": 60, "pedra": 2},
	})
	check(int(plano.get("maximo", -1)) == 2, "Ação genérica multi-recurso usa o mínimo entre ouro e pedras")
	check(int(plano.get("custo_total", {}).get("ouro", 0)) == 120, "Custo total genérico no máximo 2 é 120 ouro")
	check(int(plano.get("custo_total", {}).get("pedra", 0)) == 4, "Custo total genérico no máximo 2 é 4 pedras")

	var limitado: Dictionary = qm.calcular_maximo({
		"tipo": "generica",
		"custo_unidade": {"ouro": 10},
		"limites": {"max": 4},
	})
	check(int(limitado.get("maximo", -1)) == 4, "Limite explícito da ação genérica corta o máximo por saldo")


func _test_atalhos(save: Node, eco: Node, qm: Node) -> void:
	_reset(save, eco, root.get_node("ForgeSys"))
	_set_ouro(save, eco, 100000)
	# Limite 20 da poção.
	var a1: Dictionary = qm.aplicar_atalho(1, {"tipo": "loja", "item_id": "pocao_vida"})
	var a10: Dictionary = qm.aplicar_atalho("10", {"tipo": "loja", "item_id": "pocao_vida"})
	var a100: Dictionary = qm.aplicar_atalho(100, {"tipo": "loja", "item_id": "pocao_vida"})
	var a1000: Dictionary = qm.aplicar_atalho(1000, {"tipo": "loja", "item_id": "pocao_vida"})
	var metade: Dictionary = qm.aplicar_atalho("metade", {"tipo": "loja", "item_id": "pocao_vida"})
	var mx: Dictionary = qm.aplicar_atalho("maximo", {"tipo": "loja", "item_id": "pocao_vida"})
	check(int(a1.get("quantidade", -1)) == 1, "Atalho 1 devolve 1")
	check(int(a10.get("quantidade", -1)) == 10, "Atalho 10 devolve 10")
	check(int(a100.get("quantidade", -1)) == 20, "Atalho 100 é limitado ao máximo 20")
	check(int(a1000.get("quantidade", -1)) == 20, "Atalho 1000 é limitado ao máximo 20")
	check(int(qm.config().get("atalhos", {}).get("cem", 0)) == 100 and int(qm.config().get("atalhos", {}).get("mil", 0)) == 1000, "Atalhos 100 e 1000 vêm do histórico v46")
	check(int(metade.get("quantidade", -1)) == 10, "Atalho metade de 20 é 10")
	check(int(mx.get("quantidade", -1)) == 20, "Atalho máximo devolve 20")
	check(int(a10.get("custo_total", {}).get("ouro", 0)) == 350, "Atalho 10 informa custo total 350 ouro")

	_set_ouro(save, eco, 40)
	# 40/35 = 1.
	var clamp10: Dictionary = qm.aplicar_atalho(10, {"tipo": "loja", "item_id": "pocao_vida"})
	check(int(clamp10.get("quantidade", -1)) == 1, "Atalho 10 cai para 1 quando o máximo é 1")
	var metade1: Dictionary = qm.aplicar_atalho("metade", {"tipo": "loja", "item_id": "pocao_vida"})
	check(int(metade1.get("quantidade", -1)) == 1, "Metade com máximo 1 permanece 1")

	_set_ouro(save, eco, 10)
	var zero: Dictionary = qm.aplicar_atalho("maximo", {"tipo": "loja", "item_id": "pocao_vida"})
	check(int(zero.get("quantidade", -1)) == 0 and not bool(zero.get("pode", true)), "Sem saldo o atalho devolve 0")


func _test_hold(save: Node, eco: Node, qm: Node) -> void:
	_reset(save, eco, root.get_node("ForgeSys"))
	_set_ouro(save, eco, 100000)
	var visto := {"mudou": 0, "max": false, "q": 0}
	qm.quantidade_mudou.connect(func(q, _c):
		visto["mudou"] = int(visto["mudou"]) + 1
		visto["q"] = q
	)
	qm.maximo_atingido.connect(func(_m): visto["max"] = true)

	var start: Dictionary = qm.iniciar_hold({"tipo": "loja", "item_id": "pocao_vida"})
	check(bool(start.get("ok", false)) and int(start.get("quantidade", 0)) == 1, "Hold começa em 1")
	check(int(start.get("maximo", 0)) == 20, "Hold da poção conhece o máximo 20")

	# Antes do atraso de 0,35 s a quantidade não sobe.
	var t_cedo: Dictionary = qm.tick(0.20)
	check(int(t_cedo.get("quantidade", -1)) == 1, "Hold não incrementa antes do atraso inicial")

	# 0,20 + 0,20 = 0,40 > 0,35; ainda na faixa 1/s. 0,20 s * 1/s = 0,20 acumulado.
	qm.tick(0.20)
	check(int(qm.estado_hold().get("quantidade", -1)) == 1, "Fração de incremento ainda não completa 1 unidade")

	# Mais 0,80 s → 1,0 s após o início do hold, faixa ainda ~1/s no começo efetivo.
	# Tempo total 1,20; atraso 0,35; tempo útil 0,85 → deve ter subido pelo menos 1.
	qm.tick(0.80)
	var depois: int = int(qm.estado_hold().get("quantidade", 0))
	check(depois >= 2, "Hold incrementa após o atraso (quantidade %d)" % depois)

	qm.cancelar_hold()
	_set_ouro(save, eco, 100000)
	# Máximo alto para medir aceleração sem bater no teto da poção.
	var hold_alto: Dictionary = qm.iniciar_hold({
		"tipo": "generica",
		"custo_unidade": {"ouro": 1},
		"limites": {"max": 500},
	})
	check(int(hold_alto.get("maximo", 0)) == 500, "Hold genérico usa o limite 500 para medir aceleração")
	# Faixa inicial ~1/s: 1,0 s útil após o atraso.
	qm.tick(0.35)
	var q_lento0 := int(qm.estado_hold().get("quantidade", 0))
	qm.tick(1.0)
	var ganho_lento := int(qm.estado_hold().get("quantidade", 0)) - q_lento0
	# Avança até a faixa rápida (> 4 s) e mede a mesma janela de 1,0 s.
	var falta := 4.05 - float(qm.estado_hold().get("tempo", 0.0))
	if falta > 0.0:
		qm.tick(falta)
	var q_rapido0 := int(qm.estado_hold().get("quantidade", 0))
	qm.tick(1.0)
	var ganho_rapido := int(qm.estado_hold().get("quantidade", 0)) - q_rapido0
	check(ganho_rapido > ganho_lento, "Curva acelerada aumenta a quantidade mais rápido (%d > %d)" % [ganho_rapido, ganho_lento])
	check(ganho_rapido >= 10, "Após 4 s o passo acelerado sobe em blocos maiores (ganho %d)" % ganho_rapido)

	qm.cancelar_hold()
	_set_ouro(save, eco, 100000)
	qm.iniciar_hold({"tipo": "loja", "item_id": "pocao_vida"})
	# Nunca passa do máximo.
	for _i in 40:
		qm.tick(0.25)
	check(int(qm.estado_hold().get("quantidade", -1)) == 20, "Hold nunca ultrapassa o máximo 20")
	check(bool(visto["max"]), "Sinal maximo_atingido dispara ao chegar no teto")
	check(int(visto["mudou"]) > 0, "Sinal quantidade_mudou dispara durante o hold")

	var pausa: Dictionary = qm.parar_hold()
	check(not bool(pausa.get("segurando", true)) and int(pausa.get("quantidade", 0)) == 20, "Parar o hold preserva a quantidade")
	var ainda: Dictionary = qm.tick(1.0)
	check(int(ainda.get("quantidade", -1)) == 20, "Tick após parar não altera a quantidade")

	# Hold impossível.
	_set_ouro(save, eco, 5)
	var falhou := {"saldo": false}
	qm.saldo_insuficiente.connect(func(_c, _f): falhou["saldo"] = true)
	var zero_hold: Dictionary = qm.iniciar_hold({"tipo": "loja", "item_id": "pocao_vida"})
	check(not bool(zero_hold.get("ok", true)) and int(zero_hold.get("quantidade", -1)) == 0, "Hold com máximo 0 não inicia")
	check(bool(falhou["saldo"]), "Hold impossível emite saldo_insuficiente")
	qm.cancelar_hold()


func _test_execucao_atomica(save: Node, eco: Node, forge: Node, qm: Node) -> void:
	_reset(save, eco, forge)
	_set_ouro(save, eco, 300)
	var ouro_antes: int = eco.get_ouro()
	var compra: Dictionary = qm.executar({"tipo": "loja", "item_id": "pocao_vida"}, 2)
	check(bool(compra.get("ok", false)), "Executa compra de 2 poções")
	check(eco.get_ouro() == ouro_antes - 70, "Compra atômica debitou 70 ouro")
	check(eco.shop_remaining("pocao_vida") == 18, "Compra registrou o limite diário")

	var ouro_meio: int = eco.get_ouro()
	var compra_fail: Dictionary = qm.executar({"tipo": "loja", "item_id": "pocao_vida"}, 50)
	check(not bool(compra_fail.get("ok", true)), "Compra acima do máximo é recusada")
	check(eco.get_ouro() == ouro_meio, "Compra recusada não gasta ouro")
	check(eco.shop_remaining("pocao_vida") == 18, "Compra recusada não altera o limite")

	# Revalidação: o hold escolhe 2, o saldo some, confirmar falha sem gastar.
	_reset(save, eco, forge)
	_set_ouro(save, eco, 80)
	qm.iniciar_hold({"tipo": "loja", "item_id": "pocao_vida"})
	qm.aplicar_atalho(2, {"tipo": "loja", "item_id": "pocao_vida"})
	_set_ouro(save, eco, 10)
	var ouro_re: int = eco.get_ouro()
	var conf_fail: Dictionary = qm.confirmar()
	check(not bool(conf_fail.get("ok", true)), "Confirmar revalida e recusa se o saldo caiu")
	check(eco.get_ouro() == ouro_re, "Revalidação impede gasto parcial")

	# Conversão atômica.
	_reset(save, eco, forge)
	eco.add("frag_menor", 15, "setup")
	var conv: Dictionary = qm.executar({"tipo": "conversao", "de": "frag_menor", "para": "frag_medio"}, 2)
	check(bool(conv.get("ok", false)), "Executa 2 lotes de conversão 5→1")
	check(eco.get_balance("frag_menor") == 5 and eco.get_balance("frag_medio") == 2, "Conversão debitou 10 e creditou 2")
	var conv_fail: Dictionary = qm.executar({"tipo": "conversao", "de": "frag_menor", "para": "frag_medio"}, 2)
	check(not bool(conv_fail.get("ok", true)), "Conversão além do saldo é recusada")
	check(eco.get_balance("frag_menor") == 5 and eco.get_balance("frag_medio") == 2, "Conversão recusada não altera saldos")

	# Limite diário da conversão.
	_reset(save, eco, forge)
	var conv_lim: Dictionary = qm.executar({"tipo": "conversao", "de": "jade", "para": "ouro"}, 21)
	check(not bool(conv_lim.get("ok", true)), "Conversão acima do limite diário é recusada")
	check(eco.get_jade() == 50, "Conversão acima do limite não gasta Jade")

	# Fusão de pedras.
	_reset(save, eco, forge)
	forge._set_stone_count(save.save_data, 1, 25)
	var fus: Dictionary = qm.executar({"tipo": "fusao_pedras", "from_level": 1}, 2)
	check(bool(fus.get("ok", false)), "Executa fusão de 2 Pedras +2")
	check(int(forge.get_stone_count(1)) == 5 and int(forge.get_stone_count(2)) == 2, "Fusão consumiu 20 e produziu 2")
	var fus_fail: Dictionary = qm.executar({"tipo": "fusao_pedras", "from_level": 1}, 1)
	check(not bool(fus_fail.get("ok", true)), "Fusão sem pedras suficientes é recusada")
	check(int(forge.get_stone_count(1)) == 5 and int(forge.get_stone_count(2)) == 2, "Fusão recusada não altera pedras")

	# Hold + confirmar compra.
	_reset(save, eco, forge)
	_set_ouro(save, eco, 300)
	var executou := {"ok": false}
	qm.executado.connect(func(r): executou["ok"] = bool(r.get("ok", false)))
	qm.iniciar_hold({"tipo": "loja", "item_id": "pocao_vida"})
	qm.tick(0.40)
	qm.tick(1.10)
	var q_hold := int(qm.estado_hold().get("quantidade", 0))
	var conf: Dictionary = qm.confirmar()
	check(bool(conf.get("ok", false)) and int(conf.get("quantidade", 0)) == q_hold, "Confirmar executa a quantidade do hold")
	check(bool(executou["ok"]), "Sinal executado dispara após a compra")
	check(eco.get_ouro() == 300 - 35 * q_hold, "Hold confirmado debitou o custo total")

	# Genérica atômica: falta pedra, ouro intacto.
	_reset(save, eco, forge)
	_set_ouro(save, eco, 200)
	forge._set_stone_count(save.save_data, 1, 1)
	var gen_fail: Dictionary = qm.executar({
		"tipo": "generica",
		"custo_unidade": {"ouro": 60, "pedra": 2},
	}, 1)
	check(not bool(gen_fail.get("ok", true)), "Ação genérica falha se faltar um recurso")
	check(eco.get_ouro() == 200 and int(forge.get_stone_count(1)) == 1, "Falha genérica não gasta ouro nem pedra")
	forge._set_stone_count(save.save_data, 1, 4)
	var gen_ok: Dictionary = qm.executar({
		"tipo": "generica",
		"custo_unidade": {"ouro": 60, "pedra": 2},
	}, 2)
	check(bool(gen_ok.get("ok", false)), "Ação genérica executa 2 unidades")
	check(eco.get_ouro() == 80 and int(forge.get_stone_count(1)) == 0, "Ação genérica debitou ouro e pedras juntos")

	# Validação isolada.
	_reset(save, eco, forge)
	_set_ouro(save, eco, 35)
	var val_ok: Dictionary = qm.validar({"tipo": "loja", "item_id": "pocao_vida"}, 1)
	var val_bad: Dictionary = qm.validar({"tipo": "loja", "item_id": "pocao_vida"}, 2)
	check(bool(val_ok.get("ok", false)), "Validar aceita quantidade pagável")
	check(not bool(val_bad.get("ok", true)), "Validar recusa quantidade acima do saldo")


func _test_obter_sem_autoload(qm: Node) -> void:
	var obtido: Node = qm.get_script().obter()
	check(obtido != null and obtido.has_method("calcular_maximo"), "obter() devolve instância utilizável sem autoload dedicado")


func _finish() -> void:
	print("RESULTADO QUANTIDADE V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
