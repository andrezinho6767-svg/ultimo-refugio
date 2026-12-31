extends SceneTree
# Testes da LoteriaManager na API da base (girar/CAIXAS) + persistência save.lot / save.loteria.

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
	var lot: Node = load("res://scripts/systems/LoteriaManager.gd").obter()
	check(save != null and eco != null and lot != null, "Autoloads e LoteriaManager disponíveis")
	if save == null or eco == null or lot == null:
		_finish()
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eco.set_auto_store(false)
	eco.reset_economy()
	lot.configurar(save, eco)
	lot.set_auto_store(false)
	lot.reset_estado()

	check(lot.preco("comum") == 50, "Caixa Comum custa 50 cristais")
	check(lot.preco("rara") == 120, "Caixa Rara custa 120 cristais")
	check(lot.preco("epica") == 250, "Caixa Épica custa 250 cristais")
	check(lot.preco("lendaria") == 500, "Caixa Lendária custa 500 cristais")
	check(int(lot.CHANCE_TOPO_PCT) == 10, "LOTERIA_CHANCE_TOPO_PCT == 10")
	check(int(lot.JACKPOT_PCT) == 1, "LOTERIA_PREMIO_MAXIMO_PCT == 1")

	var esperado_plus := {
		"comum": [[1, 51.0], [2, 30.6], [3, 18.4]],
		"rara": [[3, 57.1], [4, 28.6], [5, 14.3]],
		"epica": [[5, 61.6], [6, 24.6], [7, 9.9], [8, 3.9]],
		"lendaria": [[8, 65.3], [9, 22.9], [10, 8.0], [11, 2.8], [12, 1.0]],
	}
	for cid in esperado_plus:
		var tabela: Array = lot.CAIXAS[cid].get("plus_tabela", [])
		var esp: Array = esperado_plus[cid]
		var ok_tab := tabela.size() == esp.size()
		for i in range(mini(tabela.size(), esp.size())):
			if int(tabela[i][0]) != int(esp[i][0]) or absf(float(tabela[i][1]) - float(esp[i][1])) > 0.01:
				ok_tab = false
		check(ok_tab, "Tabela de + da caixa " + str(cid) + " bate com o mapa")

	check(lot.SEM_ITEM_PEDRAS == [3, 2, 2, 2], "LOTERIA_SEM_ITEM_PEDRAS == [3,2,2,2]")
	check(lot.SEM_ITEM_MATERIAIS == [1, 2, 4, 8], "LOTERIA_SEM_ITEM_MATERIAIS == [1,2,4,8]")

	eco.spend("cristais", eco.get_balance("cristais"), "zerar_teste")
	var r_sem: Dictionary = lot.girar("comum")
	check(not bool(r_sem.get("ok", true)), "Recusa giro sem cristais")

	eco.add("cristais", 2000, "teste_loteria")
	lot.set_seed(12345)
	var antes_c: int = eco.get_balance("cristais")
	var r_comum: Dictionary = lot.girar("comum")
	check(bool(r_comum.get("ok", false)), "Giro caixa Comum funciona")
	if str(r_comum.get("tipo", "")) == "item":
		check(eco.get_balance("cristais") == antes_c - 50, "Caixa Comum debita exatamente 50 cristais")
		check(save.save_data.get("lot", []).size() >= 1, "Item sorteado vai para save.lot")
	else:
		check(str(r_comum.get("tipo", "")) == "jackpot", "Prêmio alternativo é jackpot")

	var c0: int = eco.get_balance("cristais")
	var o0: int = eco.get_balance("ouro")
	var jk_res: Dictionary = lot._aplicar_jackpot(120)
	check(int(jk_res.get("cristais", 0)) == 2400 and int(jk_res.get("ouro", 0)) == 60000, "Jackpot Rara calcula 2400 cristais e 60000 ouro")
	check(eco.get_balance("cristais") == c0 + 2400 and eco.get_balance("ouro") == o0 + 60000, "Jackpot credita na economia")

	lot.deserialize_save([null, 42, "lixo", {"id": "arma-warrior-5", "plus": 99, "r": 5}], {"jackpots": 2, "giros": 3}, save)
	var lot_san: Array = lot.serialize_lot(save)
	check(lot_san.size() == 1 and int(lot_san[0].get("plus", 0)) == 20, "Sanitização de save.lot remove lixo e limita plus em 20")
	check(int(lot.serialize_loteria().get("jackpots", 0)) == 2, "save.loteria preserva jackpots")

	save.save_data = orig
	eco.reload_from_save()
	eco.set_auto_store(true)
	lot.set_auto_store(true)
	_finish()


func _finish() -> void:
	print("RESULTADO UNIT LOTERIA: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
