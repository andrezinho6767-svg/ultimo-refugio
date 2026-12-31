extends SceneTree
# Evolução v99 seções 2.2, 2.3 e 3.10.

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
	check(save != null and eco != null, "Autoloads presentes")
	if save == null or eco == null:
		_finish()
		return
	var mgr = load("res://scripts/systems/EvolucaoManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	check(mgr.id_de_nivel(0) == "comum" and mgr.id_de_nivel(1) == "refinado", "Raridades 0 e 1")
	check(mgr.id_de_nivel(2) == "unico" and mgr.id_de_nivel(5) == "divino", "Único e Divino")
	check(mgr.id_de_nivel(6) == "celestial" and mgr.id_de_nivel(8) == "primordial", "Celestial e Primordial")
	check(is_equal_approx(mgr.mult_raridade_de({"raridade": "divino"}), 5.0), "Divino MULT 5")
	check(is_equal_approx(mgr.mult_evo_de({"raridade": "divino", "r": 5, "evo": 0}), 1.0), "mult_evo Divino = 1")
	check(is_equal_approx(mgr.mult_evo_de({"raridade": "celestial", "r": 5, "evo": 1}), 1.35), "mult_evo Celestial = 1.35")

	var divino := {"slot": "arma", "raridade": "divino", "r": 5, "evo": 0, "forge": 9, "xp": 1000}
	var c: Dictionary = mgr.custo_proximo(divino)
	check(int(c.get("essencia", 0)) == 3 and c.size() == 1, "Divino→Celestial custa 3 essências")
	var cel := {"slot": "arma", "raridade": "celestial", "r": 5, "evo": 1, "forge": 11, "xp": 4000}
	check(int(mgr.custo_proximo(cel).get("essencia", 0)) == 8, "Celestial→Ancestral custa 8 essências")
	var anc := {"slot": "arma", "raridade": "ancestral", "r": 5, "evo": 2, "forge": 12, "xp": 12000}
	check(int(mgr.custo_proximo(anc).get("essencia", 0)) == 20, "Ancestral→Primordial custa 20 essências")

	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var ess0 := int(eco.get_balance("essencia"))
	check(bool(mgr.aplicar(item).get("success", false)), "Divino evolui para Celestial")
	check(str(item.get("raridade", "")) == "celestial" and int(item.get("evo", 0)) == 1, "Ficou Celestial evo 1")
	check(is_equal_approx(float(item.get("mult_evo", 0.0)), 1.35), "Mult 1.35")
	check(int(eco.get_balance("essencia")) == ess0 - 3, "Consumiu 3 essências")
	item["forge"] = 11
	item["xp"] = 4000
	check(bool(mgr.aplicar(item).get("success", false)), "Celestial evolui para Ancestral")
	check(is_equal_approx(float(item.get("mult_evo", 0.0)), 1.8), "Mult 1.8")
	item["forge"] = 12
	item["xp"] = 12000
	check(bool(mgr.aplicar(item).get("success", false)), "Ancestral evolui para Primordial")
	check(str(item.get("raridade", "")) == "primordial", "Primordial")
	check(is_equal_approx(float(item.get("mult_evo", 0.0)), 2.5), "Mult 2.5")
	check(not bool(mgr.aplicar(item).get("success", true)), "Primordial não evolui mais")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	item["forge"] = 8
	var ess := int(eco.get_balance("essencia"))
	var baixo: Dictionary = mgr.aplicar(item)
	check(str(baixo.get("motivo", "")) == "plus", "Divino +8 não evolui")
	check(int(eco.get_balance("essencia")) == ess, "Plus insuficiente não consome")
	item["forge"] = 9
	item["xp"] = 10
	check(str(mgr.aplicar(item).get("motivo", "")) == "xp", "XP insuficiente bloqueia")
	item["raridade"] = "super"
	item["r"] = 4
	item["evo"] = 0
	item["xp"] = 1000
	check(str(mgr.aplicar(item).get("motivo", "")) == "max" or str(mgr.aplicar(item).get("motivo", "")) == "raridade", "Super não evolui")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	var saldo := int(eco.get_balance("essencia"))
	if saldo > 0:
		eco.spend_many({"essencia": saldo}, "teste")
	var sem: Dictionary = mgr.aplicar(item)
	check(str(sem.get("motivo", "")) == "sem_recurso", "Sem essência falha")
	check(str(item.get("raridade", "")) == "divino", "Item intacto")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(11)
	ess = int(eco.get_balance("essencia"))
	var rf: Dictionary = mgr.aplicar(item)
	check(str(rf.get("motivo", "")) == "chance", "RNG fixo falha")
	check(int(item.get("evo", 0)) == 0, "Falha não evolui")
	check(int(eco.get_balance("essencia")) == ess - 3, "Falha consome essência")
	mgr.clear_chance_override()

	# Fórmula 2.3: base 10, plus 0, evo 0 → round(10*1) = 10
	var st: Dictionary = mgr.stats_evoluidos({"slot": "arma", "stats_base": {"atk": 10}, "forge": 0, "raridade": "divino", "r": 5, "evo": 0})
	check(int(st.get("atk", 0)) == 10, "Divino +0 mantém base quando mult_evo=1")
	# plus 1: round(10*0.08*1)=1, flat atk 2 → (10+1+2)*1 = 13
	var st2: Dictionary = mgr.stats_evoluidos({"slot": "arma", "stats_base": {"atk": 10}, "forge": 1, "raridade": "divino", "r": 5, "evo": 0})
	check(int(st2.get("atk", 0)) == 13, "Fórmula +1: base + round(8%) + flat")
	# Celestial mult 1.35: round(13 * 1.35) = round(17.55) = 18
	var st3: Dictionary = mgr.stats_evoluidos({"slot": "arma", "stats_base": {"atk": 10}, "forge": 1, "raridade": "celestial", "r": 5, "evo": 1})
	check(int(st3.get("atk", 0)) == 18, "Celestial aplica mult_evo 1.35")
	# pd 1 = +5%: 18 * 1.05 = 18.9 → 19
	var st4: Dictionary = mgr.stats_evoluidos({"slot": "arma", "stats_base": {"atk": 10}, "forge": 1, "raridade": "celestial", "r": 5, "evo": 1, "pd": 1})
	check(int(st4.get("atk", 0)) == 19, "PD_BONUS pd1 aplica +5%")
	# refino atk 1 = +3
	var st5: Dictionary = mgr.stats_evoluidos({"slot": "arma", "stats_base": {"atk": 10}, "forge": 0, "raridade": "divino", "r": 5, "evo": 0, "espiritual": {"atk": 1}})
	check(int(st5.get("atk", 0)) == 13, "Refino soma +3")
	# star 1 em vida: base 10 → 10 * 1.20 = 12; vel não recebe estrela
	var st6: Dictionary = mgr.stats_evoluidos({"slot": "botas", "stats_base": {"vida": 10, "vel": 10}, "forge": 0, "raridade": "comum", "star": 1})
	check(int(st6.get("vida", 0)) == 12 and int(st6.get("vel", 0)) == 10, "Estrela +20% exceto vel")

	var antigo := {"slot": "arma", "raridade": "transcendente", "forge": 12}
	mgr.normalize(antigo)
	check(str(antigo.get("raridade", "")) == "celestial" and int(antigo.get("evo", 0)) == 1, "Transcendente migra para Celestial")

	_fresh(save, eco)
	check(bool(mgr.aplicar_no_inventario(0).get("success", false)), "Evolui no inventário")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(str(save.save_data.inv[0].get("raridade", "")) == "celestial", "Roundtrip raridade")
	check(int(save.save_data.inv[0].get("evo", -1)) == 1, "Roundtrip evo")
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["mat"]["essencia"] = 40
	save.save_data["inv"] = [{
		"nome": "Lâmina Divina", "slot": "arma", "stats": {"atk": 10}, "stats_base": {"atk": 10},
		"forge": 9, "xp": 1000, "raridade": "divino", "r": 5, "evo": 0,
	}]
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _finish() -> void:
	print("RESULTADO evolucao v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
