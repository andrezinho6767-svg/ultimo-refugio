extends SceneTree
# Bênção v99: custos 0→4, redução de dano, falha com RNG fixo,
# consumo atômico e roundtrip do campo item.bencao.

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

	var mgr = load("res://scripts/systems/BencaoManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	_fresh(save, eco)

	_test_tabela(mgr)
	_test_custos_e_bonus(save, eco, mgr)
	_test_limites(save, eco, mgr)
	_test_atomico(save, eco, mgr)
	_test_falha_rng(save, eco, mgr)
	_test_personagem(mgr)
	_test_roundtrip(save, eco, mgr)
	_test_sem_autoload()
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 10000
	save.save_data["mat"]["selo"] = 20
	save.save_data["inv"] = [
		{"nome": "Armadura Bênção", "slot": "armadura", "stats": {"def": 8, "vida": 30}, "forge": 0, "bencao": 0},
	]
	save.save_data["eq"] = {}
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()
	elif eco.has_method("reset_economy"):
		eco.reset_economy()
		eco.add("ouro", 10000 - int(eco.get_ouro()), "teste")


func _test_tabela(mgr) -> void:
	check(FileAccess.file_exists("res://data/bencao.json"), "data/bencao.json existe")
	check(mgr.max_nivel() == 4, "Bênção vai até o nível 4")
	check(is_equal_approx(mgr.reducao_por_nivel(), 0.02), "Redução de 2% por nível")
	var esperado := [
		{"selo": 1, "ouro": 200},
		{"selo": 1, "ouro": 400},
		{"selo": 2, "ouro": 600},
		{"selo": 2, "ouro": 800},
	]
	for i in 4:
		var item := {"slot": "armadura", "bencao": i}
		var c: Dictionary = mgr.custo_proximo(item)
		check(int(c.get("selo", 0)) == int(esperado[i]["selo"]) and int(c.get("ouro", 0)) == int(esperado[i]["ouro"]),
			"Custo %d→%d = %d selo + %d ouro" % [i, i + 1, esperado[i]["selo"], esperado[i]["ouro"]])


func _test_custos_e_bonus(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var ouro0 := int(eco.get_ouro())
	var selo0 := int(save.save_data.mat.get("selo", 0))
	var r: Dictionary = mgr.aplicar(item)
	check(bool(r.get("success", false)), "Sobe bênção 0→1: " + str(r.get("msg", "")))
	check(int(item.get("bencao", -1)) == 1, "Item ficou com bênção 1")
	check(int(eco.get_ouro()) == ouro0 - 200, "Consumiu 200 ouro")
	check(int(save.save_data.mat.get("selo", -1)) == selo0 - 1, "Consumiu 1 selo")
	check(is_equal_approx(mgr.reducao_item(item), 0.02), "Nível 1 reduz 2% do dano")
	check(is_equal_approx(mgr.aplicar_reducao(100.0, item), 98.0), "100 de dano vira 98 com bênção 1")

	# Sobe até 4 conferindo custos crescentes
	var custos_ouro := [400, 600, 800]
	var custos_selo := [1, 2, 2]
	for i in 3:
		var ouro_antes := int(eco.get_ouro())
		var selo_antes := int(save.save_data.mat.get("selo", 0))
		var step: Dictionary = mgr.aplicar(item)
		check(bool(step.get("success", false)), "Sobe bênção para %d" % (i + 2))
		check(int(eco.get_ouro()) == ouro_antes - custos_ouro[i], "Ouro do passo %d" % (i + 2))
		check(int(save.save_data.mat.get("selo", 0)) == selo_antes - custos_selo[i], "Selo do passo %d" % (i + 2))
	check(int(item.get("bencao", 0)) == 4, "Chegou na bênção 4")
	check(is_equal_approx(mgr.reducao_item(item), 0.08), "Nível 4 reduz 8% do dano")
	check(is_equal_approx(float(mgr.bonus_item(item).get("reducao_dano", 0.0)), 0.08), "bonus_item expõe redução 8%")


func _test_limites(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	item["bencao"] = 4
	var ouro := int(eco.get_ouro())
	var selo := int(save.save_data.mat.get("selo", 0))
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Bloqueia bênção acima de 4")
	check(int(item.get("bencao", 0)) == 4, "Nível permanece 4")
	check(int(eco.get_ouro()) == ouro and int(save.save_data.mat.get("selo", 0)) == selo, "Máximo não consome recurso")
	var pocao := {"nome": "Poção", "efeito": "cura"}
	var rp: Dictionary = mgr.aplicar(pocao)
	check(not bool(rp.get("success", true)), "Consumível não recebe bênção")


func _test_atomico(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	save.save_data.mat["selo"] = 0
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()
	var ouro := int(eco.get_ouro())
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Sem selo a bênção falha")
	check(str(r.get("motivo", "")) == "sem_recurso", "Motivo sem_recurso")
	check(int(item.get("bencao", 0)) == 0, "Item intacto sem selo")
	check(int(eco.get_ouro()) == ouro, "Ouro intacto sem selo")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	# Gasta ouro até sobrar menos de 200
	var falta := int(eco.get_ouro()) - 50
	if falta > 0:
		eco.spend_many({"ouro": falta}, "teste_sem_ouro")
	var selo := int(save.save_data.mat.get("selo", 0))
	var r2: Dictionary = mgr.aplicar(item)
	check(not bool(r2.get("success", true)), "Sem ouro a bênção falha")
	check(int(item.get("bencao", 0)) == 0, "Item intacto sem ouro")
	check(int(save.save_data.mat.get("selo", 0)) == selo, "Selo intacto sem ouro")


func _test_falha_rng(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(1)
	var ouro := int(eco.get_ouro())
	var selo := int(save.save_data.mat.get("selo", 0))
	var r: Dictionary = mgr.aplicar(item)
	check(not bool(r.get("success", true)), "Chance 0 com RNG fixo falha")
	check(str(r.get("motivo", "")) == "chance", "Motivo da falha é chance")
	check(int(item.get("bencao", 0)) == 0, "Falha de chance não sobe o nível")
	check(int(eco.get_ouro()) == ouro - 200, "Falha consome o ouro do custo")
	check(int(save.save_data.mat.get("selo", 0)) == selo - 1, "Falha consome o selo do custo")
	mgr.clear_chance_override()
	mgr.set_chance_override(1.0)
	mgr.set_rng_seed(99)
	var ok: Dictionary = mgr.aplicar(item)
	check(bool(ok.get("success", false)), "Chance 1 com RNG fixo sobe o nível")
	check(int(item.get("bencao", 0)) == 1, "Sucesso após falha deixa bênção 1")
	mgr.clear_chance_override()
	mgr.clear_rng_seed()


func _test_personagem(mgr) -> void:
	var eq := {
		"armadura": {"slot": "armadura", "bencao": 4},
		"capacete": {"slot": "capacete", "bencao": 4},
		"botas": {"slot": "botas", "bencao": 2},
	}
	# 0.08 + 0.08 + 0.04 = 0.20
	check(is_equal_approx(mgr.reducao_personagem(eq), 0.20), "Personagem soma redução das peças")
	var muitas := {}
	for i in 8:
		muitas["s%d" % i] = {"slot": "anel", "bencao": 4}
	check(is_equal_approx(mgr.reducao_personagem(muitas), 0.40), "Soma do personagem respeita o teto 40%")
	check(is_equal_approx(mgr.aplicar_reducao(200.0, eq), 160.0), "200 de dano vira 160 com 20% de redução")


func _test_roundtrip(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var r: Dictionary = mgr.aplicar_no_inventario(0)
	check(bool(r.get("success", false)), "Aplica bênção no inventário")
	check(int(save.save_data.inv[0].get("bencao", 0)) == 1, "Inventário gravou bênção 1")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(int(save.save_data.inv[0].get("bencao", -1)) == 1, "Roundtrip preserva item.bencao")


func _test_sem_autoload() -> void:
	var mgr = load("res://scripts/systems/BencaoManager.gd").obter()
	check(mgr != null, "BencaoManager.obter() funciona sem autoload dedicado")
	var item := {"slot": "arma", "bencao": 2}
	check(is_equal_approx(mgr.reducao_item(item), 0.04), "Leitura de bônus funciona na instância sob demanda")


func _finish() -> void:
	print("RESULTADO bencao v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
