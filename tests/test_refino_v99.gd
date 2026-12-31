extends SceneTree
# Refino v99 seção 3.8: +3/+3/+15/+2, máx 20, frag 1+floor(q/4), ouro 100*(q+1).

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
	var mgr = load("res://scripts/systems/RefinoManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	check(mgr.max_nivel() == 20, "Máximo 20")
	check(mgr.valor_refino("atk") == 3 and mgr.valor_refino("def") == 3, "Lâmina e Couraça +3")
	check(mgr.valor_refino("vida") == 15 and mgr.valor_refino("vel") == 2, "Vitalidade +15 e Leveza +2")
	var c0: Dictionary = mgr.custo_proximo({"slot": "arma"}, "atk")
	check(int(c0.get("frag", 0)) == 1 and int(c0.get("ouro", 0)) == 100, "q=0 custa 1 frag e 100 ouro")
	var c4: Dictionary = mgr.custo_proximo({"slot": "arma", "espiritual": {"atk": 4}}, "atk")
	check(int(c4.get("frag", 0)) == 2 and int(c4.get("ouro", 0)) == 500, "q=4 custa 2 frag e 500 ouro")
	check(not c0.has("essencia"), "Refino não cobra essência")

	_fresh(save, eco)
	var item: Dictionary = save.save_data.inv[0]
	var frag0 := int(eco.get_balance("frag"))
	var ouro0 := int(eco.get_ouro())
	check(bool(mgr.aplicar(item, "atk").get("success", false)), "Sobe atk 0→1")
	check(int(eco.get_balance("frag")) == frag0 - 1, "Consome 1 fragmento")
	check(int(eco.get_ouro()) == ouro0 - 100, "Consome 100 ouro")
	check(int(mgr.bonus_item(item)["flat"].get("atk", 0)) == 3, "Nível 1 soma +3 atk")
	check(int(mgr.aplicar_em_stats({"atk": 10}, item).get("atk", 0)) == 13, "10+3=13")
	check(bool(mgr.aplicar(item, "vida").get("success", false)), "Sobe vida")
	check(int(mgr.bonus_item(item)["flat"].get("vida", 0)) == 15, "Vida +15")
	check(bool(mgr.aplicar(item, "vel").get("success", false)), "Sobe vel")
	check(int(mgr.bonus_item(item)["flat"].get("vel", 0)) == 2, "Vel +2")

	item["espiritual"] = {"atk": 20, "def": 0, "vida": 0, "vel": 0}
	var frag := int(eco.get_balance("frag"))
	check(not bool(mgr.aplicar(item, "atk").get("success", true)), "Bloqueia acima de 20")
	check(int(eco.get_balance("frag")) == frag, "Máximo não consome")
	check(not bool(mgr.aplicar(item, "crit").get("success", true)), "Atributo inválido")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	var saldo := int(eco.get_balance("frag"))
	if saldo > 0:
		eco.spend_many({"frag": saldo}, "teste")
	var ouro := int(eco.get_ouro())
	var fail: Dictionary = mgr.aplicar(item, "def")
	check(str(fail.get("motivo", "")) == "sem_recurso", "Sem fragmento falha")
	check(mgr.nivel_de(item, "def") == 0 and int(eco.get_ouro()) == ouro, "Falha atômica")

	_fresh(save, eco)
	item = save.save_data.inv[0]
	mgr.set_chance_override(0.0)
	mgr.set_rng_seed(3)
	frag = int(eco.get_balance("frag"))
	var rf: Dictionary = mgr.aplicar(item, "def")
	check(str(rf.get("motivo", "")) == "chance", "RNG fixo falha")
	check(mgr.nivel_de(item, "def") == 0, "Falha não sobe")
	check(int(eco.get_balance("frag")) == frag - 1, "Falha consome fragmento")
	mgr.clear_chance_override()

	var legado := {"slot": "arma", "esp_atk": 4}
	check(mgr.nivel_de(legado, "atk") == 4, "Lê esp_atk legado")
	var eq := {"arma": {"slot": "arma", "espiritual": {"atk": 2, "def": 0, "vida": 1, "vel": 0}}}
	var tot: Dictionary = mgr.bonus_personagem(eq)
	check(int(tot.get("atk", 0)) == 6 and int(tot.get("vida", 0)) == 15, "Personagem soma refinos")

	_fresh(save, eco)
	check(bool(mgr.aplicar_no_inventario(0, "vel").get("success", false)), "Aplica no inventário")
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(int(save.save_data.inv[0].get("espiritual", {}).get("vel", -1)) == 1, "Roundtrip espiritual.vel")
	_finish()


func _fresh(save: Node, eco: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 20000
	save.save_data["mat"]["frag"] = 80
	save.save_data["inv"] = [{"nome": "Arma", "slot": "arma", "stats": {"atk": 10}, "forge": 0}]
	if eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _finish() -> void:
	print("RESULTADO refino v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
