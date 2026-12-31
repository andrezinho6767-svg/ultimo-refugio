extends SceneTree
# Qualidade v99: Bronze→Supremo, custos Jade+Fragmentos, falha com RNG,
# consumo atômico, bônus e roundtrip.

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
		_finish()
		return
	var mgr = load("res://scripts/systems/QualidadeManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	_test_tabela(mgr)
	_test_custos_e_bonus(save, eco, mgr)
	_test_limites(save, eco, mgr)
	_test_atomico(save, eco, mgr)
	_test_falha_rng(save, eco, mgr)
	_test_legado(mgr)
	_test_roundtrip(save, eco, mgr)
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 10000
	save.save_data["jade"] = 200
	save.save_data["mat"]["jade"] = 200
	save.save_data["mat"]["frag"] = 80
	save.save_data["inv"] = [
		{"nome": "Lâmina Qualidade", "slot": "arma", "stats": {"atk": 10}, "forge": 0, "qualidade": 0, "qualidade_nivel": 0},
	]
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _test_tabela(mgr) -> void:
	check(FileAccess.file_exists("res://data/qualidade.json"), "data/qualidade.json existe")
	check(mgr.max_nivel() == 5, "Qualidade vai até o nível 5")
	var nomes := ["Bronze", "Prata", "Ouro", "Platina", "Diamante", "Supremo"]
	for i in 6:
		check(mgr.nome_de_nivel(i) == nomes[i], "Nível %d = %s" % [i, nomes[i]])
	var esperado := [
		{"frag": 2, "jade": 5, "ouro": 50},
		{"frag": 4, "jade": 8, "ouro": 100},
		{"frag": 6, "jade": 12, "ouro": 150},
		{"frag": 8, "jade": 16, "ouro": 200},
		{"frag": 10, "jade": 20, "ouro": 250},
	]
	for i in 5:
		var c: Dictionary = mgr.custo_proximo({"slot": "arma", "qualidade_nivel": i})
		check(int(c.get("frag", 0)) == esperado[i]["frag"] and int(c.get("jade", 0)) == esperado[i]["jade"] and int(c.get("ouro", 0)) == esperado[i]["ouro"],
			"Custo %s→%s" % [nomes[i], nomes[i + 1]])


func _test_custos_e_bonus(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var frag0 := int(eco.get_balance("frag"))
	var jade0 := int(eco.get_jade())
	var ouro0 := int(eco.get_ouro())
	var r: Dictionary = mgr.aplicar(item)
	check(bool(r.get("success", false)), "Sobe Bronze→Prata: " + str(r.get("msg", "")))
	check(int(item.get("qualidade_nivel", -1)) == 1, "Item ficou Prata")
	check(str(item.get("qualidade_nome", "")) == "Prata", "Nome gravado Prata")
	check(int(eco.get_balance("frag")) == frag0 - 2, "Consumiu 2 Fragmentos")
	check(int(eco.get_jade()) == jade0 - 5, "Consumiu 5 Jade")
	check(int(eco.get_ouro()) == ouro0 - 50, "Consumiu 50 ouro")
	check(is_equal_approx(mgr.multiplicador(item), 1.03), "Prata multiplica stats em 1.03")
	var boosted: Dictionary = mgr.aplicar_em_stats({"atk": 10}, item)
	check(int(boosted.get("atk", 0)) == 10, "atk 10 * 1.03 arredonda para 10")
	var boosted2: Dictionary = mgr.aplicar_em_stats({"atk": 100}, item)
	check(int(boosted2.get("atk", 0)) == 103, "atk 100 * 1.03 = 103")

	for passo in 4:
		var step: Dictionary = mgr.aplicar(item)
		check(bool(step.get("success", false)), "Sobe qualidade para nível %d" % (passo + 2))
	check(int(item.get("qualidade_nivel", 0)) == 5, "Chegou em Supremo")
	check(str(item.get("qualidade_nome", "")) == "Supremo", "Nome Supremo")
	check(is_equal_approx(mgr.multiplicador(item), 1.15), "Supremo multiplica stats em 1.15")
	check(is_equal_approx(float(mgr.bonus_item(item).get("bonus_pct", 0.0)), 0.15), "bonus_item expõe +15%")


func _test_limites(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	item["qualidade_nivel"] = 5
	item["qualidade"] = 5
	var jade := int(eco.get_jade())
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Bloqueia acima de Supremo")
	check(int(eco.get_jade()) == jade, "Máximo não consome Jade")


func _test_atomico(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	# Zera Jade
	var jade := int(eco.get_jade())
	if jade > 0:
		eco.spend_many({"jade": jade}, "teste_sem_jade")
	var frag := int(eco.get_balance("frag"))
	var ouro := int(eco.get_ouro())
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Sem Jade o polimento falha")
	check(str(r.get("motivo", "")) == "sem_recurso", "Motivo sem_recurso")
	check(int(item.get("qualidade_nivel", 0)) == 0, "Item intacto sem Jade")
	check(int(eco.get_balance("frag")) == frag, "Fragmentos intactos sem Jade")
	check(int(eco.get_ouro()) == ouro, "Ouro intacto sem Jade")


func _test_falha_rng(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(7)
	var frag := int(eco.get_balance("frag"))
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Chance 0 com RNG fixo falha")
	check(str(r.get("motivo", "")) == "chance", "Motivo chance")
	check(int(item.get("qualidade_nivel", 0)) == 0, "Falha não sobe qualidade")
	check(int(eco.get_balance("frag")) == frag - 2, "Falha consome Fragmentos")
	mgr.clear_chance_override()
	mgr.clear_rng_seed()


func _test_legado(mgr) -> void:
	var antigo := {"slot": "arma", "qualidade": "comum"}
	check(mgr.nivel_de(antigo) == 0, "qualidade 'comum' legado conta como Bronze")
	mgr.normalize(antigo)
	check(str(antigo.get("qualidade_nome", "")) == "Bronze", "Normaliza legado para Bronze")


func _test_roundtrip(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var r: Dictionary = mgr.aplicar_no_inventario(0)
	check(bool(r.get("success", false)), "Aplica qualidade no inventário")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(int(save.save_data.inv[0].get("qualidade_nivel", -1)) == 1, "Roundtrip preserva qualidade_nivel")
	check(str(save.save_data.inv[0].get("qualidade_nome", "")) == "Prata", "Roundtrip preserva qualidade_nome")


func _finish() -> void:
	print("RESULTADO qualidade v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
