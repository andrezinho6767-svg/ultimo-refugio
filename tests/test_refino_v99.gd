extends SceneTree
# Refino espiritual v99: custos, teto 20, falha com RNG, consumo atômico,
# bônus flat e roundtrip de item.espiritual.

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
	var mgr = load("res://scripts/systems/RefinoManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	_test_tabela(mgr)
	_test_custos_e_bonus(save, eco, mgr)
	_test_limites(save, eco, mgr)
	_test_atomico(save, eco, mgr)
	_test_falha_rng(save, eco, mgr)
	_test_legado_e_alias(mgr)
	_test_personagem(mgr)
	_test_roundtrip(save, eco, mgr)
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 20000
	save.save_data["mat"]["essencia"] = 40
	save.save_data["inv"] = [
		{"nome": "Arma Espiritual", "slot": "arma", "stats": {"atk": 10}, "forge": 0},
	]
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _test_tabela(mgr) -> void:
	check(FileAccess.file_exists("res://data/refino.json"), "data/refino.json existe")
	check(mgr.max_nivel() == 20, "Refino espiritual vai até 20")
	check(mgr.canon_attr("hp") == "vida" and mgr.canon_attr("speed") == "vel", "Aliases hp/speed resolvem")
	var item := {"slot": "arma"}
	var c0: Dictionary = mgr.custo_proximo(item, "atk")
	check(int(c0.get("essencia", 0)) == 1 and int(c0.get("ouro", 0)) == 50, "Custo nível 0 = 1 essência + 50 ouro")
	item["espiritual"] = {"atk": 3}
	var c3: Dictionary = mgr.custo_proximo(item, "atk")
	check(int(c3.get("ouro", 0)) == 50 + 30 * 3, "Custo no nível 3 = 50+90 ouro")


func _test_custos_e_bonus(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var ess0 := int(eco.get_balance("essencia"))
	var ouro0 := int(eco.get_ouro())
	var r: Dictionary = mgr.aplicar(item, "atk")
	check(bool(r.get("success", false)), "Sobe atk espiritual 0→1: " + str(r.get("msg", "")))
	check(mgr.nivel_de(item, "atk") == 1, "atk espiritual ficou 1")
	check(int(eco.get_balance("essencia")) == ess0 - 1, "Consumiu 1 essência")
	check(int(eco.get_ouro()) == ouro0 - 50, "Consumiu 50 ouro")
	var bonus: Dictionary = mgr.bonus_item(item)
	check(int(bonus["flat"].get("atk", 0)) == 1, "Nível 1 soma +1 atk flat")
	var stats: Dictionary = mgr.aplicar_em_stats({"atk": 10}, item)
	check(int(stats.get("atk", 0)) == 11, "Stats 10 + 1 = 11")

	# Sobe def uma vez e vida uma vez
	check(bool(mgr.aplicar(item, "def").get("success", false)), "Sobe def espiritual")
	check(bool(mgr.aplicar(item, "vida").get("success", false)), "Sobe vida espiritual")
	check(bool(mgr.aplicar(item, "vel").get("success", false)), "Sobe vel espiritual")
	var b2: Dictionary = mgr.bonus_item(item)["flat"]
	check(int(b2.get("def", 0)) == 1 and int(b2.get("vida", 0)) == 1 and int(b2.get("vel", 0)) == 1, "Os quatro atributos somam flat")

	# Confere ouro do segundo nível de atk (nível atual 1 → 80)
	var ouro_antes := int(eco.get_ouro())
	check(bool(mgr.aplicar(item, "atk").get("success", false)), "Sobe atk para 2")
	check(int(eco.get_ouro()) == ouro_antes - 80, "Segundo atk custa 80 ouro")


func _test_limites(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	item["espiritual"] = {"atk": 20, "def": 0, "vida": 0, "vel": 0}
	var ess := int(eco.get_balance("essencia"))
	var r: Dictionary = mgr.aplicar(item, "atk")
	check(not bool(r.get("success", true)), "Bloqueia atk acima de 20")
	check(int(eco.get_balance("essencia")) == ess, "Máximo não consome essência")
	var bad: Dictionary = mgr.aplicar(item, "crit")
	check(not bool(bad.get("success", true)), "Atributo crit é recusado")


func _test_atomico(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var ess := int(eco.get_balance("essencia"))
	if ess > 0:
		eco.spend_many({"essencia": ess}, "teste_sem_essencia")
	var ouro := int(eco.get_ouro())
	var r: Dictionary = mgr.aplicar(item, "atk")
	check(not bool(r.get("success", true)), "Sem essência o refino falha")
	check(str(r.get("motivo", "")) == "sem_recurso", "Motivo sem_recurso")
	check(mgr.nivel_de(item, "atk") == 0, "Item intacto sem essência")
	check(int(eco.get_ouro()) == ouro, "Ouro intacto sem essência")


func _test_falha_rng(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(3)
	var ess := int(eco.get_balance("essencia"))
	var r: Dictionary = mgr.aplicar(item, "def")
	check(not bool(r.get("success", true)), "Chance 0 com RNG fixo falha")
	check(str(r.get("motivo", "")) == "chance", "Motivo chance")
	check(mgr.nivel_de(item, "def") == 0, "Falha não sobe o nível")
	check(int(eco.get_balance("essencia")) == ess - 1, "Falha consome essência")
	mgr.clear_chance_override()
	mgr.clear_rng_seed()


func _test_legado_e_alias(mgr) -> void:
	var item := {"slot": "arma", "esp_atk": 4}
	check(mgr.nivel_de(item, "atk") == 4, "Lê campo legado esp_atk")
	mgr.normalize(item)
	check(int(item.get("espiritual", {}).get("atk", 0)) == 4, "Normaliza esp_atk para espiritual.atk")
	check(mgr.nivel_de(item, "hp") == 0, "Alias hp lê vida")


func _test_personagem(mgr) -> void:
	var eq := {
		"arma": {"slot": "arma", "espiritual": {"atk": 5, "def": 0, "vida": 0, "vel": 0}},
		"anel": {"slot": "anel", "espiritual": {"atk": 2, "def": 1, "vida": 0, "vel": 3}},
	}
	var tot: Dictionary = mgr.bonus_personagem(eq)
	check(int(tot.get("atk", 0)) == 7, "Personagem soma atk espiritual")
	check(int(tot.get("vel", 0)) == 3 and int(tot.get("def", 0)) == 1, "Personagem soma vel e def")


func _test_roundtrip(save: Node, eco: Node, mgr) -> void:
	_fresh(save, eco)
	var r: Dictionary = mgr.aplicar_no_inventario(0, "vel")
	check(bool(r.get("success", false)), "Aplica refino no inventário")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	var item: Dictionary = save.save_data.inv[0]
	check(int(item.get("espiritual", {}).get("vel", -1)) == 1, "Roundtrip preserva espiritual.vel")
	check(int(item.get("esp_vel", -1)) == 1, "Roundtrip preserva esp_vel")


func _finish() -> void:
	print("RESULTADO refino v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
