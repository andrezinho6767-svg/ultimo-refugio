extends SceneTree
# Bênção v99 seção 3.6: BENCAO [0,1,3,5,7], selos 1/2/3/4, ouro 200/400/600/800, teto 60%.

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
	check(save != null and eco != null, "Autoloads SaveManager e EconomyManager")
	if save == null or eco == null:
		_finish()
		return
	var mgr = load("res://scripts/systems/BencaoManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	_fresh(save, eco)
	check(mgr.max_nivel() == 4, "Máximo nível 4")
	check(mgr.bencao_pct(0) == 0 and mgr.bencao_pct(1) == 1 and mgr.bencao_pct(2) == 3 and mgr.bencao_pct(3) == 5 and mgr.bencao_pct(4) == 7, "BENCAO = [0,1,3,5,7]")
	var esperado := [1, 2, 3, 4]
	for i in 4:
		var c: Dictionary = mgr.custo_proximo({"slot": "armadura", "bencao": i})
		check(int(c.get("selo", 0)) == esperado[i] and int(c.get("ouro", 0)) == 200 * (i + 1), "Custo %d→%d" % [i, i + 1])

	var item: Dictionary = save.save_data.inv[0]
	var selo0 := int(save.save_data.mat.get("selo", 0))
	var ouro0 := int(eco.get_ouro())
	var r: Dictionary = mgr.aplicar(item)
	check(bool(r.get("success", false)), "Sobe 0→1")
	check(int(save.save_data.mat.get("selo", 0)) == selo0 - 1, "Consome 1 selo")
	check(int(eco.get_ouro()) == ouro0 - 200, "Consome 200 ouro")
	check(is_equal_approx(mgr.reducao_item(item), 0.01), "Nível 1 reduz 1%")
	check(is_equal_approx(mgr.aplicar_reducao(100.0, item), 99.0), "100 de dano vira 99")

	check(bool(mgr.aplicar(item).get("success", false)), "Sobe 1→2")
	check(int(item.get("bencao", 0)) == 2 and is_equal_approx(mgr.reducao_item(item), 0.03), "Nível 2 reduz 3%")
	check(bool(mgr.aplicar(item).get("success", false)), "Sobe 2→3")
	check(bool(mgr.aplicar(item).get("success", false)), "Sobe 3→4")
	check(is_equal_approx(mgr.reducao_item(item), 0.07), "Nível 4 reduz 7%")
	var ouro := int(eco.get_ouro())
	check(not bool(mgr.aplicar(item).get("success", true)), "Bloqueia acima de 4")
	check(int(eco.get_ouro()) == ouro, "Máximo não consome")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	save.save_data.mat["selo"] = 0
	ouro = int(eco.get_ouro())
	var fail: Dictionary = mgr.aplicar(item)
	check(not bool(fail.get("success", true)) and str(fail.get("motivo", "")) == "sem_recurso", "Sem selo falha")
	check(int(item.get("bencao", 0)) == 0 and int(eco.get_ouro()) == ouro, "Falha sem recurso é atômica")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(1)
	var selo := int(save.save_data.mat.get("selo", 0))
	var rf: Dictionary = mgr.aplicar(item)
	check(not bool(rf.get("success", true)) and str(rf.get("motivo", "")) == "chance", "RNG fixo com chance 0 falha")
	check(int(item.get("bencao", 0)) == 0, "Falha de chance não sobe nível")
	check(int(save.save_data.mat.get("selo", 0)) == selo - 1, "Falha de chance consome o custo")
	mgr.clear_chance_override()
	mgr.clear_rng_seed()

	var eq := {
		"a": {"slot": "armadura", "bencao": 4},
		"b": {"slot": "capacete", "bencao": 4},
	}
	check(is_equal_approx(mgr.reducao_personagem(eq), 0.14), "Duas peças nível 4 somam 14%")
	var muitas := {}
	for i in 12:
		muitas["s%d" % i] = {"slot": "anel", "bencao": 4}
	check(is_equal_approx(mgr.reducao_personagem(muitas), 0.60), "Teto 60% da redução total")
	var com_gema := {"arma": {"slot": "arma", "bencao": 4, "gems": ["tartaruga"]}}
	check(is_equal_approx(mgr.reducao_personagem(com_gema), 0.09), "Bênção 7% + tartaruga 2%")

	_fresh(save, eco)
	check(bool(mgr.aplicar_no_inventario(0).get("success", false)), "Aplica no inventário")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(int(save.save_data.inv[0].get("bencao", -1)) == 1, "Roundtrip preserva bencao")
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 10000
	save.save_data["mat"]["selo"] = 20
	save.save_data["inv"] = [{"nome": "Armadura", "slot": "armadura", "stats": {"def": 8}, "forge": 0, "bencao": 0}]
	save.save_data["eq"] = {}
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _finish() -> void:
	print("RESULTADO bencao v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
