extends SceneTree
# Evolução v99: Divino→Celestial→Ancestral→Primordial, custos, plus mínimo,
# migração de Transcendente, falha com RNG, consumo atômico e roundtrip.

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
	var mgr = load("res://scripts/systems/EvolucaoManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	_test_tabela(mgr)
	_test_cadeia(save, eco, mgr)
	_test_limites(save, eco, mgr)
	_test_atomico(save, eco, mgr)
	_test_falha_rng(save, eco, mgr)
	_test_migracao(mgr)
	_test_formula(mgr)
	_test_roundtrip(save, eco, mgr)
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 20000
	save.save_data["mat"]["essencia"] = 20
	save.save_data["mat"]["frag_maior"] = 20
	save.save_data["mat"]["perola"] = 10
	save.save_data["inv"] = [
		{
			"nome": "Lâmina Divina",
			"slot": "arma",
			"stats": {"atk": 10},
			"stats_base": {"atk": 10},
			"forge": 12,
			"raridade": "divino",
			"raridade_nivel": 7,
		},
	]
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _test_tabela(mgr) -> void:
	check(FileAccess.file_exists("res://data/evolucao.json"), "data/evolucao.json existe")
	check(mgr.id_de_nivel(8) == "celestial", "Nível 8 é Celestial")
	check(mgr.id_de_nivel(9) == "ancestral", "Nível 9 é Ancestral")
	check(mgr.id_de_nivel(10) == "primordial", "Nível 10 é Primordial")
	var divino := {"slot": "arma", "raridade": "divino", "forge": 12}
	var c: Dictionary = mgr.custo_proximo(divino)
	check(int(c.get("essencia", 0)) == 1 and int(c.get("ouro", 0)) == 0, "Divino→Celestial custa 1 essência")
	var cel := {"slot": "arma", "raridade": "celestial", "raridade_nivel": 8, "forge": 12}
	var c2: Dictionary = mgr.custo_proximo(cel)
	check(int(c2.get("essencia", 0)) == 2 and int(c2.get("frag_maior", 0)) == 2 and int(c2.get("perola", 0)) == 1 and int(c2.get("ouro", 0)) == 1500,
		"Celestial→Ancestral custa 2 essência, 2 frag maior, 1 pérola, 1500 ouro")
	var anc := {"slot": "arma", "raridade": "ancestral", "raridade_nivel": 9, "plus": 15}
	var c3: Dictionary = mgr.custo_proximo(anc)
	check(int(c3.get("essencia", 0)) == 3 and int(c3.get("frag_maior", 0)) == 4 and int(c3.get("perola", 0)) == 3 and int(c3.get("ouro", 0)) == 3000,
		"Ancestral→Primordial custa 3 essência, 4 frag maior, 3 pérola, 3000 ouro")


func _test_cadeia(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var ess0 := int(eco.get_balance("essencia"))
	var r: Dictionary = mgr.aplicar(item)
	check(bool(r.get("success", false)), "Divino evolui para Celestial: " + str(r.get("msg", "")))
	check(str(item.get("raridade", "")) == "celestial", "Raridade Celestial")
	check(is_equal_approx(float(item.get("mult_evo", 0.0)), 2.7), "Celestial conserva mult 2.70")
	check(int(eco.get_balance("essencia")) == ess0 - 1, "Consumiu 1 essência")

	var ouro0 := int(eco.get_ouro())
	var perola0 := int(save.save_data.mat.get("perola", 0))
	var frag0 := int(eco.get_balance("frag_maior"))
	var r2: Dictionary = mgr.aplicar(item)
	check(bool(r2.get("success", false)), "Celestial evolui para Ancestral")
	check(str(item.get("raridade", "")) == "ancestral", "Raridade Ancestral")
	check(is_equal_approx(float(item.get("mult_evo", 0.0)), 3.15), "Ancestral mult 3.15")
	check(int(eco.get_ouro()) == ouro0 - 1500, "Consumiu 1500 ouro")
	check(int(save.save_data.mat.get("perola", 0)) == perola0 - 1, "Consumiu 1 pérola")
	check(int(eco.get_balance("frag_maior")) == frag0 - 2, "Consumiu 2 frag maior")

	# Primordial exige +15. SaveManager prende forge em 12; usamos plus.
	item["plus"] = 15
	var r3: Dictionary = mgr.aplicar(item)
	check(bool(r3.get("success", false)), "Ancestral evolui para Primordial com plus 15")
	check(str(item.get("raridade", "")) == "primordial", "Raridade Primordial")
	check(is_equal_approx(float(item.get("mult_evo", 0.0)), 3.65), "Primordial mult 3.65")
	var r4: Dictionary = mgr.aplicar(item)
	check(not bool(r4.get("success", true)), "Primordial não evolui mais")


func _test_limites(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	item["forge"] = 11
	var ess := int(eco.get_balance("essencia"))
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Divino +11 não evolui")
	check(str(r.get("motivo", "")) == "plus", "Motivo plus")
	check(int(eco.get_balance("essencia")) == ess, "Plus insuficiente não consome essência")
	item["raridade"] = "lendario"
	item["raridade_nivel"] = 6
	item["forge"] = 12
	var r2: Dictionary = mgr.aplicar(item)
	check(not bool(r2.get("success", true)), "Lendário não entra na cadeia divina")


func _test_atomico(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	item["raridade"] = "celestial"
	item["raridade_nivel"] = 8
	save.save_data.mat["perola"] = 0
	var ouro := int(eco.get_ouro())
	var ess := int(eco.get_balance("essencia"))
	var frag := int(eco.get_balance("frag_maior"))
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Sem pérola a evolução falha")
	check(str(r.get("motivo", "")) == "sem_recurso", "Motivo sem_recurso")
	check(str(item.get("raridade", "")) == "celestial", "Item permanece Celestial")
	check(int(eco.get_ouro()) == ouro, "Ouro intacto sem pérola")
	check(int(eco.get_balance("essencia")) == ess, "Essência intacta sem pérola")
	check(int(eco.get_balance("frag_maior")) == frag, "Frag maior intacto sem pérola")


func _test_falha_rng(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(11)
	var ess := int(eco.get_balance("essencia"))
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Chance 0 com RNG fixo falha")
	check(str(r.get("motivo", "")) == "chance", "Motivo chance")
	check(str(item.get("raridade", "")) == "divino", "Falha não muda a raridade")
	check(int(eco.get_balance("essencia")) == ess - 1, "Falha consome a essência")
	mgr.clear_chance_override()
	mgr.clear_rng_seed()


func _test_migracao(mgr) -> void:
	var antigo := {"slot": "arma", "raridade": "transcendente", "forge": 12}
	mgr.normalize(antigo)
	check(str(antigo.get("raridade", "")) == "celestial", "Transcendente migra para Celestial")
	check(int(antigo.get("raridade_nivel", 0)) == 8, "Nível migrado = 8")
	check(is_equal_approx(float(antigo.get("mult_evo", 0.0)), 2.7), "Mult 2.70 preservado")
	var flag := {"slot": "arma", "raridade": "divino", "evoluido": true}
	mgr.normalize(flag)
	check(str(flag.get("raridade", "")) == "celestial", "Flag evoluido migra para Celestial")


func _test_formula(mgr) -> void:
	# (10 + 0.08*10*12 + 0) * 2.3 = (10+9.6)*2.3 = 45.08 → 45
	var item := {"slot": "arma", "stats_base": {"atk": 10}, "forge": 12, "raridade": "divino"}
	var st: Dictionary = mgr.stats_evoluidos(item)
	check(int(st.get("atk", 0)) == 45, "Fórmula PR #3 em Divino +12 = 45")
	item["raridade"] = "celestial"
	item["raridade_nivel"] = 8
	item.erase("mult_evo")
	var st2: Dictionary = mgr.stats_evoluidos(item)
	# (10+9.6)*2.7 = 52.92 → 53
	check(int(st2.get("atk", 0)) == 53, "Fórmula PR #3 em Celestial +12 = 53")


func _test_roundtrip(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var r: Dictionary = mgr.aplicar_no_inventario(0)
	check(bool(r.get("success", false)), "Evolui item do inventário")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	var item: Dictionary = save.save_data.inv[0]
	check(str(item.get("raridade", "")) == "celestial", "Roundtrip preserva raridade celestial")
	check(int(item.get("raridade_nivel", 0)) == 8, "Roundtrip preserva raridade_nivel")
	check(is_equal_approx(float(item.get("mult_evo", 0.0)), 2.7), "Roundtrip preserva mult_evo")


func _finish() -> void:
	print("RESULTADO evolucao v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
