extends SceneTree
# Polimento v99 seção 3.7: +5% vida e dano, Jade 5×(N+1), Frag 20×(N+1), máx 5.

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
	var mgr = load("res://scripts/systems/QualidadeManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	check(mgr.max_nivel() == 5, "QUALIDADE_MAX = 5")
	check(is_equal_approx(mgr.bonus_por_nivel(), 0.05), "QUALIDADE_BONUS = 0.05")
	var nomes := ["Bronze", "Prata", "Ouro", "Platina", "Diamante", "Supremo"]
	for i in 6:
		check(mgr.nome_de_nivel(i) == nomes[i], "Nível %d nome de exibição %s" % [i, nomes[i]])
	for n in 5:
		var c: Dictionary = mgr.custo_proximo({"slot": "arma", "qualidade_nivel": n})
		check(int(c.get("jade", 0)) == 5 * (n + 1) and int(c.get("frag", 0)) == 20 * (n + 1), "Custo N=%d" % n)
		check(not c.has("ouro"), "Polimento não cobra ouro")

	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var jade0 := int(eco.get_jade())
	var frag0 := int(eco.get_balance("frag"))
	var r: Dictionary = mgr.aplicar(item)
	check(bool(r.get("success", false)), "Sobe 0→1")
	check(int(eco.get_jade()) == jade0 - 5, "Consome 5 Jade")
	check(int(eco.get("frag") if false else eco.get_balance("frag")) == frag0 - 20, "Consome 20 Fragmentos")
	check(is_equal_approx(mgr.multiplicador(item), 1.05), "Nível 1 = +5%")
	var st: Dictionary = mgr.aplicar_em_stats({"atk": 100, "vida": 100, "def": 100}, item)
	check(int(st.get("atk", 0)) == 105 and int(st.get("vida", 0)) == 105, "Só dano e vida recebem o bônus")
	check(int(st.get("def", 0)) == 100, "Defesa não recebe polimento")

	for _i in 4:
		check(bool(mgr.aplicar(item).get("success", false)), "Sobe até o máximo")
	check(int(item.get("qualidade_nivel", 0)) == 5, "Chegou ao nível 5")
	check(is_equal_approx(mgr.multiplicador(item), 1.25), "Nível 5 = +25%")
	var jade := int(eco.get_jade())
	check(not bool(mgr.aplicar(item).get("success", true)), "Bloqueia acima de 5")
	check(int(eco.get_jade()) == jade, "Máximo não consome")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	var saldo_jade := int(eco.get_jade())
	if saldo_jade > 0:
		eco.spend_many({"jade": saldo_jade}, "teste")
	var frag := int(eco.get_balance("frag"))
	var fail: Dictionary = mgr.aplicar(item)
	check(str(fail.get("motivo", "")) == "sem_recurso", "Sem Jade falha")
	check(int(item.get("qualidade_nivel", 0)) == 0 and int(eco.get_balance("frag")) == frag, "Falha atômica")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(7)
	frag = int(eco.get_balance("frag"))
	var rf: Dictionary = mgr.aplicar(item)
	check(str(rf.get("motivo", "")) == "chance", "RNG fixo falha")
	check(int(item.get("qualidade_nivel", 0)) == 0, "Falha não sobe")
	check(int(eco.get_balance("frag")) == frag - 20, "Falha consome fragmentos")
	mgr.clear_chance_override()

	var legado := {"slot": "arma", "qualidade": "comum"}
	check(mgr.nivel_de(legado) == 0, "qualidade textual legada conta como nível 0")

	_fresh(save, eco)
	check(bool(mgr.aplicar_no_inventario(0).get("success", false)), "Aplica no inventário")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(int(save.save_data.inv[0].get("qualidade_nivel", -1)) == 1, "Roundtrip qualidade_nivel")
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 10000
	save.save_data["jade"] = 200
	save.save_data["mat"]["jade"] = 200
	save.save_data["mat"]["frag"] = 400
	save.save_data["inv"] = [{"nome": "Lâmina", "slot": "arma", "stats": {"atk": 10}, "forge": 0, "qualidade_nivel": 0}]
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _finish() -> void:
	print("RESULTADO qualidade v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
