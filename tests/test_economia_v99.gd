extends SceneTree
# Suíte da economia v99 — saldos, custos atômicos, conversões, loja, reset temporal,
# migração de save antigo e roundtrip de persistência.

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
	check(save != null, "SaveManager autoload presente")
	check(eco != null, "EconomyManager autoload presente")
	if save == null or eco == null:
		print("RESULTADO ECONOMIA V99: %d PASS, %d FAIL" % [passes, fails])
		quit(1)
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	eco.set_auto_store(false)
	eco.clear_now_override()

	# Relógio fixo: 2026-12-31 12:00:00 UTC
	var t0 := 1798718400
	eco.set_now_unix(t0)
	eco.reset_economy()

	check(FileAccess.file_exists("res://data/economia.json"), "data/economia.json existe")
	check(eco.currency_ids().has("ouro") and eco.currency_ids().has("jade") and eco.currency_ids().has("cristais"), "Catálogo contém Ouro, Jade e Cristais")
	check(eco.currency_ids().has("pontos_espirituais") and eco.currency_ids().has("essencia"), "Catálogo contém Pontos Espirituais e Essência Celestial")
	check(eco.currency_ids().has("frag_menor") and eco.currency_ids().has("frag_medio") and eco.currency_ids().has("frag_maior"), "Catálogo contém Fragmentos Menor/Médio/Maior")
	check(eco.currency_ids().has("pb") and eco.currency_ids().has("frag"), "Catálogo contém PB e Fragmento Espiritual")
	check(eco.currency_ids().has("energia"), "Catálogo contém Energia (seção 11)")
	check(int(eco.currency_def("ouro").get("inicial", 0)) == 300 and int(eco.currency_def("cristais").get("inicial", 0)) == 20, "Início 300 ouro e 20 cristais (seção 11)")
	var mapa: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/economia.json"))
	check(mapa is Dictionary and mapa.get("precos_mapa", {}) is Dictionary, "economia.json publica precos_mapa")
	if mapa is Dictionary:
		var pm: Dictionary = mapa.get("precos_mapa", {})
		var pd: Array = []
		for v in pm.get("PD_PRECO", []):
			pd.append(int(v))
		check(pd == [500, 2000, 6000, 18000, 50000], "PD_PRECO da seção 3.1")
		check(int(pm.get("materiais", {}).get("perola", 0)) == 900 and int(pm.get("materiais", {}).get("selo", 0)) == 500 and int(pm.get("materiais", {}).get("broca", 0)) == 400, "Preços de Pérola, Selo e Broca (seção 3.4)")
		check(int(pm.get("raridades", {}).get("0", {}).get("preco", 0)) == 80 and int(pm.get("raridades", {}).get("5", {}).get("preco", 0)) == 75, "Preços de raridade Comum 80 e Divino 75 (seção 2.2)")
		check(int(pm.get("trajes", {}).get("celeste", {}).get("preco", 0)) == 600, "Traje Celeste custa 600 cristais (seção 1.5)")
		check(int(pm.get("loteria", {}).get("lendaria", 0)) == 500, "Loteria Lendária custa 500 cristais (seção 6)")
		var venda: Array = []
		for v in pm.get("venda_gema", []):
			venda.append(int(v))
		check(venda == [80, 260, 800], "Venda de gema 80/260/800 (seção 3.3)")
	check(int(eco.shop_item("pedra").get("precos", {}).get("ouro", 0)) == 500, "Loja vende Pedra +1 por 500 ouro")
	check(int(eco.shop_item("perola").get("precos", {}).get("ouro", 0)) == 900, "Loja vende Pérola por 900 ouro")
	check(int(eco.shop_item("selo").get("precos", {}).get("ouro", 0)) == 500, "Loja vende Selo por 500 ouro")
	check(int(eco.shop_item("broca").get("precos", {}).get("ouro", 0)) == 400, "Loja vende Broca por 400 ouro")
	check(eco.is_premium("jade") and not eco.is_premium("ouro"), "Jade é premium e Ouro não é")
	check(eco.canonical_id("gold") == "ouro" and eco.canonical_id("esp") == "pontos_espirituais", "Aliases gold/esp resolvem para os ids canônicos")

	# Add / spend / não-negativo
	eco.reset_economy()
	var add_res: Dictionary = eco.add("ouro", 50, "teste_add")
	check(bool(add_res.get("ok", false)) and eco.get_balance("ouro") == 350, "add soma 50 ao ouro inicial 300")
	check(int(save.save_data.get("ouro", 0)) == 350, "add espelha ouro no save legado")
	var spend_res: Dictionary = eco.spend("ouro", 20, "teste_spend")
	check(bool(spend_res.get("ok", false)) and eco.get_ouro() == 330, "spend debita 20 de ouro")
	var over: Dictionary = eco.spend("ouro", 999999, "teste_over")
	check(not bool(over.get("ok", false)) and eco.get_ouro() == 330, "spend acima do saldo falha e não deixa negativo")
	var neg: Dictionary = eco.add("ouro", -5, "teste_neg")
	check(not bool(neg.get("ok", false)) and eco.get_ouro() == 330, "add negativo é rejeitado")
	var zero_spend: Dictionary = eco.spend_many({"ouro": 0, "jade": 0})
	check(bool(zero_spend.get("ok", false)) and eco.get_ouro() == 330, "custo zero não altera saldo")

	# Compatibilidade da API antiga
	check(save.has_method("get_ouro") and save.get_ouro() == 330, "SaveManager.get_ouro delega ao EconomyManager")
	check(save.add_ouro(10) and save.get_ouro() == 340, "SaveManager.add_ouro delega e soma")
	check(save.spend_ouro(40) and save.get_ouro() == 300, "SaveManager.spend_ouro delega e debita")
	check(not save.spend_ouro(100000), "SaveManager.spend_ouro recusa saldo insuficiente")

	var CurrencyScript := load("res://scripts/systems/CurrencyManager.gd")
	var currency: Node = CurrencyScript.new()
	root.add_child(currency)
	check(currency.get_ouro() == 300, "CurrencyManager.get_ouro lê o saldo do EconomyManager")
	currency.add_ouro(25)
	check(currency.get_ouro() == 325 and eco.get_ouro() == 325, "CurrencyManager.add_ouro delega ao EconomyManager")
	currency.queue_free()

	# Mutação legada direta continua visível
	save.save_data.ouro = int(save.save_data.ouro) + 15
	check(eco.get_ouro() == 340, "mutação direta de save_data.ouro é reconciliada")

	# Custo multi-moeda atômico
	eco.reset_economy()
	eco.add_many({"ouro": 0})
	save.save_data["ouro"] = 100
	save.save_data["jade"] = 4
	eco.reload_from_save()
	var multi_fail: Dictionary = eco.spend_many({"ouro": 50, "jade": 10}, "teste_multi_fail")
	check(not bool(multi_fail.get("ok", false)), "custo multi-moeda falha se faltar uma moeda")
	check(eco.get_balance("ouro") == 100 and eco.get_balance("jade") == 4, "falha multi-moeda não debita nenhuma moeda")
	check(multi_fail.get("faltando", {}).get("jade", 0) == 6, "faltando informa o déficit de Jade")
	var multi_ok: Dictionary = eco.spend_many({"ouro": 50, "jade": 4}, "teste_multi_ok")
	check(bool(multi_ok.get("ok", false)) and eco.get_balance("ouro") == 50 and eco.get_balance("jade") == 0, "custo multi-moeda debita todas as moedas juntas")
	check(eco.can_afford({"ouro": 50}) and not eco.can_afford({"ouro": 51}), "can_afford respeita o saldo atual")

	# Conversões
	eco.reset_economy()
	eco.add("frag_menor", 12, "setup_frag")
	var conv_bad: Dictionary = eco.convert("frag_menor", "frag_medio", 4)
	check(not bool(conv_bad.get("ok", false)) and eco.get_balance("frag_menor") == 12, "conversão exige múltiplo da taxa")
	var conv_ok: Dictionary = eco.convert("frag_menor", "frag_medio", 10)
	check(bool(conv_ok.get("ok", false)) and eco.get_balance("frag_menor") == 2 and eco.get_balance("frag_medio") == 2, "5 Fragmentos Menores viram 1 Médio (seção 3.5)")
	var conv_up: Dictionary = eco.convert("frag_medio", "frag_maior", 5)
	check(not bool(conv_up.get("ok", false)), "conversão Médio→Maior falha sem 5 Médios")
	eco.add("frag_medio", 3, "setup_medio")
	conv_up = eco.convert("frag_medio", "frag_maior", 5)
	check(bool(conv_up.get("ok", false)) and eco.get_balance("frag_maior") == 1, "5 Fragmentos Médios viram 1 Maior")
	eco.reset_economy()
	eco.add("frag", 40, "setup_frag_troca")
	var troca_pedra: Dictionary = eco.convert("frag", "pedra", 5)
	check(bool(troca_pedra.get("ok", false)) and eco.get_balance("pedra") == 1, "5 Fragmentos Espirituais viram 1 Pedra +1 (seção 3.4)")
	var troca_perola: Dictionary = eco.convert("frag", "perola", 40)
	check(bool(troca_perola.get("ok", false)) and eco.get_balance("perola") == 1, "40 Fragmentos Espirituais viram 1 Pérola (seção 3.4)")
	var troca_falha: Dictionary = eco.convert("frag", "perola", 40)
	check(not bool(troca_falha.get("ok", false)), "Troca de Pérola falha sem 40 fragmentos")

	eco.reset_economy()
	var jade_before: int = eco.get_jade()
	var ouro_before: int = eco.get_ouro()
	var conv_jade: Dictionary = eco.convert("jade", "ouro", 2)
	check(bool(conv_jade.get("ok", false)) and eco.get_jade() == jade_before - 2 and eco.get_ouro() == ouro_before + 200, "2 Jade convertem em 200 Ouro")
	var used: int = eco.conversion_used_today("jade_para_ouro")
	check(used == 2, "uso diário da conversão Jade→Ouro é registrado")
	var conv_limit: Dictionary = eco.convert("jade", "ouro", 19)
	check(not bool(conv_limit.get("ok", false)), "limite diário de 20 Jade→Ouro bloqueia o excesso")
	eco.set_now_unix(t0 + 86400)
	var conv_next: Dictionary = eco.convert("jade", "ouro", 1)
	check(bool(conv_next.get("ok", false)), "reset diário libera nova conversão Jade→Ouro")

	# Loja com limite e reset
	eco.set_now_unix(t0)
	eco.reset_economy()
	check(eco.shop_remaining("pocao_vida") == 20, "Poção de Vida começa com limite diário 20")
	var buy1: Dictionary = eco.buy_shop_item("pocao_vida", 2)
	check(bool(buy1.get("ok", false)) and eco.get_ouro() == 230, "compra 2 poções por 70 ouro")
	check(eco.shop_remaining("pocao_vida") == 18, "estoque diário cai após a compra")
	var inv_count := 0
	for it in save.save_data.get("inv", []):
		if it is Dictionary and str(it.get("nome", "")) == "Poção de Vida":
			inv_count += 1
	check(inv_count >= 2, "compra entrega poções no inventário")
	var buy_limit: Dictionary = eco.buy_shop_item("pocao_vida", 19)
	check(not bool(buy_limit.get("ok", false)) and eco.shop_remaining("pocao_vida") == 18, "compra acima do limite diário é recusada")
	eco.set_now_unix(t0 + 86400)
	check(eco.shop_remaining("pocao_vida") == 20, "reset diário restaura o limite da loja")

	eco.set_now_unix(t0)
	eco.reset_economy()
	eco.add("jade", 200, "setup_jade_loja")
	check(eco.shop_remaining("frag_maior") == 2, "Fragmento Maior começa com limite semanal 2")
	var buy_week: Dictionary = eco.buy_shop_item("frag_maior", 2)
	check(bool(buy_week.get("ok", false)) and eco.get_balance("frag_maior") == 2, "compra semanal entrega Fragmento Maior")
	var buy_week_fail: Dictionary = eco.buy_shop_item("frag_maior", 1)
	check(not bool(buy_week_fail.get("ok", false)), "terceira compra semanal de Fragmento Maior é bloqueada")
	# t0 = 2026-12-31 (quinta). Próxima segunda = +4 dias.
	eco.set_now_unix(t0 + 4 * 86400)
	check(eco.shop_remaining("frag_maior") == 2, "reset semanal na segunda-feira restaura o limite")

	eco.reset_economy()
	eco.spend("jade", 20, "setup_jade_baixo")
	var poor: Dictionary = eco.buy_shop_item("essencia", 1)
	check(not bool(poor.get("ok", false)) and eco.get_jade() == 30, "compra de Essência falha sem Jade suficiente e não debita")
	eco.reset_economy()
	var ess: Dictionary = eco.buy_shop_item("essencia", 1)
	check(bool(ess.get("ok", false)) and eco.get_balance("essencia") == 1 and eco.get_jade() == 10, "compra de Essência Celestial debita 40 Jade")

	# Sinais
	var seen := {"saldo": false, "falta": false, "compra": false, "conv": false}
	eco.saldo_mudou.connect(func(_m, _n, _a): seen["saldo"] = true)
	eco.falta_saldo.connect(func(_c, _f): seen["falta"] = true)
	eco.compra_feita.connect(func(_i, _q, _c): seen["compra"] = true)
	eco.conversao_feita.connect(func(_d, _p, _a, _b): seen["conv"] = true)
	eco.reset_economy()
	eco.add("ouro", 5, "sinal")
	eco.spend("ouro", 999999, "sinal_falta")
	eco.buy_shop_item("pocao_mana", 1)
	eco.add("frag_menor", 5, "sinal_frag")
	eco.convert("frag_menor", "frag_medio", 5)
	check(bool(seen["saldo"]) and bool(seen["falta"]) and bool(seen["compra"]) and bool(seen["conv"]), "sinais de saldo, falta, compra e conversão disparam")
	check(eco.history(5).size() > 0, "histórico registra transações")

	# Migração de save antigo sem bloco economia
	var old_save := {
		"versao": 4,
		"ouro": 777,
		"cristais": 33,
		"jade": 12,
		"esp": 8,
		"pb": 4,
		"mat": {"frag": 6, "essencia": 2, "jade": 1, "cristais": 3},
	}
	var migrated: Dictionary = eco.migrate_save_dict(old_save)
	check(int(migrated.get("ouro", 0)) == 777, "migração preserva ouro 777 do save antigo")
	check(int(migrated.get("economia", {}).get("saldos", {}).get("ouro", 0)) == 777, "migração copia ouro para economia.saldos")
	check(int(migrated.get("cristais", 0)) == 33, "migração preserva cristais do topo do save")
	check(int(migrated.get("jade", 0)) == 12, "migração preserva jade do topo do save")
	check(int(migrated.get("esp", 0)) == 8, "migração mapeia esp legado para Pontos Espirituais")
	check(int(migrated.get("mat", {}).get("frag", 0)) == 6 and int(migrated.get("mat", {}).get("essencia", 0)) == 2, "migração preserva Fragmento Espiritual e Essência")
	check(int(migrated.get("economia", {}).get("saldos", {}).get("pontos_espirituais", 0)) == 8, "saldos migrados incluem pontos_espirituais")

	save.save_data = old_save.duplicate(true)
	save._sanitize()
	eco.reload_from_save()
	check(eco.get_ouro() == 777 and int(save.save_data.get("ouro", 0)) == 777, "reload de save antigo não perde ouro")
	check(eco.get_balance("pontos_espirituais") == 8, "reload lê Pontos Espirituais do campo esp")

	# Roundtrip de persistência
	eco.set_auto_store(true)
	eco.reset_economy()
	eco.add_many({"ouro": 540, "cristais": 7, "frag_menor": 5, "pontos_espirituais": 11}, "roundtrip")
	eco.buy_shop_item("pedra", 1)
	var snap_ouro: int = eco.get_ouro()
	var snap_cristais: int = eco.get_cristais()
	var snap_frag: int = eco.get_balance("frag_menor")
	var snap_pe: int = eco.get_balance("pontos_espirituais")
	var snap_shop: int = eco.shop_remaining("pedra")
	save.store()
	save.save_data["ouro"] = 1
	save.save_data["cristais"] = 1
	eco.reload_from_save()
	save.load_save()
	eco.reload_from_save()
	check(eco.get_ouro() == snap_ouro, "roundtrip preserva ouro")
	check(eco.get_cristais() == snap_cristais, "roundtrip preserva cristais")
	check(eco.get_balance("frag_menor") == snap_frag, "roundtrip preserva Fragmento Menor")
	check(eco.get_balance("pontos_espirituais") == snap_pe, "roundtrip preserva Pontos Espirituais")
	check(eco.shop_remaining("pedra") == snap_shop, "roundtrip preserva limite diário da loja")
	check(save.save_data.get("economia", {}) is Dictionary, "save gravado contém bloco economia")

	# Teto de saldo
	eco.set_auto_store(false)
	eco.reset_economy()
	var cap := int(eco.currency_def("essencia").get("max", 0))
	var cap_res: Dictionary = eco.add("essencia", cap + 1, "cap")
	check(not bool(cap_res.get("ok", false)) and eco.get_balance("essencia") == 0, "add acima do teto é recusado")

	save.save_data = orig
	save.store()
	eco.clear_now_override()
	eco.set_auto_store(true)
	eco.reload_from_save()

	print("RESULTADO ECONOMIA V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
