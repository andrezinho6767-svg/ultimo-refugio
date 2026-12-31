extends SceneTree
# Testes do TrajesManager — valores da seção 1.5 e persistência.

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
	var trajes: Node = load("res://scripts/systems/TrajesManager.gd").obter()
	check(save != null and eco != null and trajes != null, "Autoloads e TrajesManager disponíveis")
	if save == null or eco == null or trajes == null:
		_finish()
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eco.set_auto_store(false)
	eco.reset_economy()
	trajes.configurar(save, eco)
	trajes.set_auto_store(false)
	trajes.reset_estado()

	var lista: Array = trajes.listar_trajes()
	check(lista.size() == 5, "Exatamente 5 trajes no catálogo")
	var esperado := {
		"dragao": {"nome": "Traje do Dragão Escarlate", "preco": 150, "bonus": {"atk_pct": 0.12}},
		"jade": {"nome": "Manto de Jade Imperial", "preco": 150, "bonus": {"vida": 120}},
		"lua": {"nome": "Vestes da Sombra Lunar", "preco": 150, "bonus": {"vel": 25, "crit_pct": 0.10}},
		"fenix": {"nome": "Armadura da Fênix Dourada", "preco": 300, "bonus": {"atk_pct": 0.15, "def": 20}},
		"celeste": {"nome": "Traje do Vazio Celestial", "preco": 600, "bonus": {"atk_pct": 0.25, "vida": 200}},
	}
	for id in esperado:
		var def: Dictionary = trajes.traje(id)
		var esp: Dictionary = esperado[id]
		check(str(def.get("nome", "")) == str(esp["nome"]), "Nome exato do traje " + id)
		check(int(def.get("preco", 0)) == int(esp["preco"]) and str(def.get("moeda", "")) == "cristais", "Preço exato em cristais do traje " + id)

	eco.spend("cristais", eco.get_balance("cristais"), "zerar")
	var r_sem: Dictionary = trajes.comprar("dragao")
	check(not bool(r_sem.get("ok", true)) and str(r_sem.get("motivo", "")) == "faltam_cristais", "Recusa compra sem cristais")
	check(not bool(trajes.equipar("dragao").get("ok", true)), "Recusa equipar traje não desbloqueado")

	eco.add("cristais", 1350, "teste_trajes")
	for id in ["dragao", "jade", "lua", "fenix", "celeste"]:
		check(bool(trajes.comprar(id).get("ok", false)), "Compra do traje " + id + " funciona")
	check(eco.get_balance("cristais") == 0, "Soma dos preços dos 5 trajes == 1350 cristais")
	check(trajes.desbloqueados().size() == 5, "Todos os 5 trajes desbloqueados")
	eco.add("cristais", 500, "extra")
	check(not bool(trajes.comprar("dragao").get("ok", true)), "Recusa compra duplicada")

	save.save_data["classe"] = "warrior"
	trajes.equipar("dragao")
	check(absf(float(trajes.bonus_ativo().get("atk_pct", 0.0)) - 0.12) < 0.0001, "dragao ativo em warrior: +12% atk")
	save.save_data["classe"] = "trojan"
	check(absf(float(trajes.bonus_ativo().get("atk_pct", 0.0)) - 0.12) < 0.0001, "dragao ativo em trojan: +12% atk")
	save.save_data["classe"] = "archer"
	check(trajes.bonus_ativo().is_empty(), "dragao inativo em archer")

	trajes.equipar("jade")
	save.save_data["classe"] = "monk"
	check(int(trajes.bonus_ativo().get("vida", 0)) == 120, "jade ativo em monk: +120 vida")
	save.save_data["classe"] = "taoist"
	check(int(trajes.bonus_ativo().get("vida", 0)) == 120, "jade ativo em taoist: +120 vida")
	save.save_data["classe"] = "warrior"
	check(trajes.bonus_ativo().is_empty(), "jade inativo em warrior")

	trajes.equipar("lua")
	save.save_data["classe"] = "ninja"
	var b_lua: Dictionary = trajes.bonus_ativo()
	check(int(b_lua.get("vel", 0)) == 25 and absf(float(b_lua.get("crit_pct", 0.0)) - 0.10) < 0.0001, "lua ativo em ninja: +25 vel +10% crit")
	save.save_data["classe"] = "monk"
	check(trajes.bonus_ativo().is_empty(), "lua inativo em monk")

	trajes.equipar("fenix")
	save.save_data["eq"] = {"arma": {"slot": "arma", "plus": 8}}
	check(trajes.bonus_ativo().is_empty(), "fenix inativo com arma +8")
	save.save_data["eq"] = {"arma": {"slot": "arma", "plus": 9}}
	var b_fenix: Dictionary = trajes.bonus_ativo()
	check(absf(float(b_fenix.get("atk_pct", 0.0)) - 0.15) < 0.0001 and int(b_fenix.get("def", 0)) == 20, "fenix ativo com arma +9")

	trajes.equipar("celeste")
	save.save_data["eq"] = {"arma": {"evo": 1}, "armadura": {"evo": 2}, "botas": {"evo": 0}}
	check(trajes.bonus_ativo().is_empty(), "celeste inativo com apenas 2 itens evoluídos")
	save.save_data["eq"]["botas"] = {"evo": 1}
	var b_cel: Dictionary = trajes.bonus_ativo()
	check(absf(float(b_cel.get("atk_pct", 0.0)) - 0.25) < 0.0001 and int(b_cel.get("vida", 0)) == 200, "celeste ativo com 3 itens evoluídos")

	trajes.deserialize(["dragao", "invalido", 123, "dragao", "fenix"], "nao_tenho", save)
	check(trajes.desbloqueados() == ["dragao", "fenix"], "Deserialize remove inválidos e duplicados")
	check(trajes.equipado() == "", "Deserialize limpa traje equipado não possuído")
	trajes.deserialize(["dragao", "fenix"], "fenix", save)
	check(trajes.equipado() == "fenix", "Deserialize restaura traje equipado válido")
	trajes.deserialize("corrompido", 999, save)
	check(trajes.desbloqueados().is_empty() and trajes.equipado() == "", "Deserialize tolera dados corrompidos")

	save.save_data = orig
	eco.reload_from_save()
	eco.set_auto_store(true)
	trajes.set_auto_store(true)
	_finish()


func _finish() -> void:
	print("RESULTADO UNIT TRAJES: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
