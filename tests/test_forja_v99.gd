extends SceneTree
# Valida a forja v99: custos de refino +0..+12, fusão, broca máx 2 e roundtrip de save.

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
	var forge := root.get_node_or_null("ForgeSys")
	check(save != null, "SaveManager autoload presente")
	check(forge != null, "ForgeSys autoload presente")
	if save == null or forge == null:
		_finish()
		return

	# Isola o save de disco.
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	forge.load_data()
	forge._ensure_save_state()

	_test_tables(forge)
	_test_refine_costs(save, forge)
	_test_refine_atomic(save, forge)
	_test_fusion(save, forge)
	_test_socket_and_gem(save, forge)
	_test_old_save(save, forge)
	_test_roundtrip(save, forge)
	_finish()


func _fresh(save: Node, forge: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 100000
	save.save_data["inv"] = [
		forge.make_item("Espada de Teste", "arma", {"atk": 10}, "comum"),
		{"nome": "Poção", "efeito": "cura", "valor": 50},
	]
	for lv in range(1, 13):
		forge._set_stone_count(save.save_data, lv, 0)
	save.save_data.mat["broca"] = 5
	save.save_data.mat["frag"] = 20
	save.save_data.gem = {"dragao": 2, "fenix": 2, "tartaruga": 2, "furia": 2}
	forge._ensure_save_state()


func _test_tables(forge: Node) -> void:
	var expected_custo := [2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	var expected_fusao := [10, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
	check(forge.pedra_custo.size() == 12, "PEDRA_CUSTO tem 12 entradas")
	check(forge.pedra_fusao.size() == 11, "PEDRA_FUSAO tem 11 entradas")
	var custo_ok := true
	for i in 12:
		if int(forge.pedra_custo[i]) != int(expected_custo[i]):
			custo_ok = false
	check(custo_ok, "PEDRA_CUSTO bate com a regra v99")
	var fusao_ok := true
	for i in 11:
		if int(forge.pedra_fusao[i]) != int(expected_fusao[i]):
			fusao_ok = false
	check(fusao_ok, "PEDRA_FUSAO bate com a regra v99")
	var json_txt := FileAccess.get_file_as_string("res://data/materials.json")
	var parsed: Variant = JSON.parse_string(json_txt)
	check(parsed is Dictionary, "data/materials.json parseia")
	if parsed is Dictionary:
		check(_ints(parsed.get("PEDRA_CUSTO", [])) == expected_custo, "JSON PEDRA_CUSTO igual à constante")
		check(_ints(parsed.get("PEDRA_FUSAO", [])) == expected_fusao, "JSON PEDRA_FUSAO igual à constante")
		var expected_preco := [500, 2000, 6000, 18000, 50000]
		check(_ints(parsed.get("PD_PRECO", [])) == expected_preco, "JSON PD_PRECO bate com a seção 3.1")
		var Precos := load("res://scripts/systems/ForjaPrecosV99.gd")
		check(Precos != null, "ForjaPrecosV99 carrega")
		if Precos != null:
			check(Precos.preco_pedra(1) == 500 and Precos.preco_pedra(5) == 50000, "Preço de compra +1=500 e +5=50000 (seção 3.1)")
			check(Precos.preco_pedra(6) == 0, "Pedra +6 não tem preço de compra no mapa")
		check(int(forge.preco_compra_pedra(1)) == 500 and int(forge.preco_compra_pedra(5)) == 50000, "ForgeSys expõe PD_PRECO da seção 3.1")
	for n in 12:
		var item := {"slot": "arma", "forge": n, "stats": {"atk": 10}}
		check(int(forge.cost_for(item)) == (n + 1) * 60, "Ouro +%d→+%d = %d" % [n, n + 1, (n + 1) * 60])
		check(int(forge.stones_needed_for(item)) == int(expected_custo[n]), "Pedras +%d→+%d = %d" % [n, n + 1, expected_custo[n]])
		check(int(forge.stone_level_needed_for(item)) == n + 1, "Nível da pedra para +%d é +%d" % [n, n + 1])
		check(is_equal_approx(float(forge.chance_for(item)), 1.0), "Refino +%d sem chance de falha" % n)
	var maxed := {"slot": "arma", "forge": 12}
	check(int(forge.cost_for(maxed)) == 0, "Item +12 não tem próximo custo")


func _test_refine_costs(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	# +0 → +1: 2 pedras +1 e 60 ouro
	forge._set_stone_count(save.save_data, 1, 2)
	save.save_data.ouro = 60
	var r: Dictionary = forge.forge(0)
	check(bool(r.get("success", false)), "Refino +0→+1 com 2 pedras e 60 ouro: " + str(r.get("msg", "")))
	check(int(save.save_data.inv[0].get("forge", 0)) == 1, "Item ficou +1")
	check(int(save.save_data.mat.get("pedra", -1)) == 0, "Consumiu 2 Pedras +1")
	check(int(save.save_data.ouro) == 0, "Consumiu 60 ouro")

	# Sem recursos não consome nada
	_fresh(save, forge)
	forge._set_stone_count(save.save_data, 1, 1)
	save.save_data.ouro = 60
	var before_gold := int(save.save_data.ouro)
	var fail: Dictionary = forge.forge(0)
	check(not bool(fail.get("success", true)), "Bloqueia +0→+1 com só 1 pedra")
	check(str(fail.get("msg", "")).contains("Material insuficiente"), "Mensagem de material insuficiente")
	check(int(save.save_data.ouro) == before_gold, "Falha não gasta ouro")
	check(int(save.save_data.mat.get("pedra", 0)) == 1, "Falha não gasta pedra")
	check(int(save.save_data.inv[0].get("forge", 0)) == 0, "Falha não altera o item")

	# Sobe até +12 conferindo consumo de cada nível
	_fresh(save, forge)
	forge._set_stone_count(save.save_data, 1, 2)
	for lv in range(2, 13):
		forge._set_stone_count(save.save_data, lv, 1)
	save.save_data.ouro = 100000
	var gold_spent := 0
	var all_ok := true
	for n in 12:
		var gold_before := int(save.save_data.ouro)
		var stones_before := int(forge.get_stone_count(n + 1))
		var step: Dictionary = forge.forge(0)
		if not bool(step.get("success", false)):
			all_ok = false
			print("  falha no passo +%d: %s" % [n, str(step.get("msg", ""))])
			break
		var expect_stones := 2 if n == 0 else 1
		if int(forge.get_stone_count(n + 1)) != stones_before - expect_stones:
			all_ok = false
			print("  consumo de pedra errado no +%d" % n)
		if int(save.save_data.ouro) != gold_before - (n + 1) * 60:
			all_ok = false
			print("  consumo de ouro errado no +%d" % n)
		gold_spent += (n + 1) * 60
	check(all_ok and int(save.save_data.inv[0].get("forge", 0)) == 12, "Sobe +0 até +12 com custos v99 (ouro gasto %d)" % gold_spent)
	var over: Dictionary = forge.forge(0)
	check(not bool(over.get("success", true)), "Recusa passar de +12")
	var potion: Dictionary = forge.forge(1)
	check(not bool(potion.get("success", true)), "Recusa forjar consumível")


func _test_refine_atomic(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	forge._set_stone_count(save.save_data, 1, 10)
	save.save_data.ouro = 50
	var r: Dictionary = forge.forge(0)
	check(not bool(r.get("success", true)), "Bloqueia refino sem ouro suficiente")
	check(int(save.save_data.mat.get("pedra", 0)) == 10, "Sem ouro, pedras permanecem")
	check(int(save.save_data.inv[0].get("forge", 0)) == 0, "Sem ouro, item permanece +0")


func _test_fusion(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	forge._set_stone_count(save.save_data, 1, 25)
	var r: Dictionary = forge.fuse_stones(1, 2)
	check(bool(r.get("success", false)), "Funde 20 Pedras +1 em 2 Pedras +2")
	check(int(forge.get_stone_count(1)) == 5, "Restam 5 Pedras +1")
	check(int(forge.get_stone_count(2)) == 2, "Gerou 2 Pedras +2")
	var batch: Dictionary = forge.fuse_stones_max(1)
	check(not bool(batch.get("success", true)), "Lote recusa quando não há 10 Pedras +1")
	forge._set_stone_count(save.save_data, 1, 30)
	var batch2: Dictionary = forge.fuse_stones_max(1)
	check(bool(batch2.get("success", false)) and int(batch2.get("produzidas", 0)) == 3, "Fusão em lote gera o máximo possível")
	check(int(forge.get_stone_count(1)) == 0, "Lote consumiu todas as Pedras +1 possíveis")
	forge._set_stone_count(save.save_data, 2, 3)
	var up: Dictionary = forge.fuse_stones(2, 1)
	check(bool(up.get("success", false)), "3 Pedras +2 → 1 Pedra +3")
	check(int(forge.get_stone_count(3)) == 1, "Gerou Pedra +3")
	forge._set_stone_count(save.save_data, 11, 3)
	var top: Dictionary = forge.fuse_stones(11, 1)
	check(bool(top.get("success", false)), "3 Pedras +11 → 1 Pedra +12")
	var no12: Dictionary = forge.fuse_stones(12, 1)
	check(not bool(no12.get("success", true)), "Pedra +12 não funde")
	check(int(forge.fusion_cost(1)) == 10, "Custo de fusão +1 é 10")
	check(int(forge.fusion_cost(2)) == 3, "Custo de fusão +2 é 3")


func _test_socket_and_gem(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	save.save_data.mat["perola"] = 1
	save.save_data.mat["broca"] = 2
	forge.set_socket_chance_forcada(0.0)
	var s1: Dictionary = forge.open_socket(0)
	var s2: Dictionary = forge.open_socket(0)
	var s3: Dictionary = forge.open_socket(0)
	forge.clear_socket_chance_forcada()
	check(bool(s1.get("success", false)) and bool(s2.get("success", false)), "Pérola abre o 1º soquete e Broca abre o 2º")
	check(not bool(s3.get("success", true)), "Terceiro soquete é recusado")
	check(int(save.save_data.inv[0].get("sockets", 0)) == 2, "Item ficou com 2 soquetes")
	check(int(save.save_data.mat.get("perola", 0)) == 0, "Consumiu 1 Pérola no 1º soquete")
	check(int(save.save_data.mat.get("broca", 0)) == 1, "Consumiu 1 Broca no 2º soquete")
	var g1: Dictionary = forge.insert_gem(0, "dragao")
	var g2: Dictionary = forge.insert_gem(0, "furia")
	var g3: Dictionary = forge.insert_gem(0, "fenix")
	check(bool(g1.get("success", false)) and bool(g2.get("success", false)), "Encaixa 2 gemas")
	check(not bool(g3.get("success", true)), "Sem soquete livre recusa terceira gema")
	check(int(save.save_data.gem.get("dragao", 0)) == 1, "Consumiu Gema do Dragão")
	var gems: Array = save.save_data.inv[0].get("gems", [])
	check(gems.size() == 2 and str(gems[0]) == "dragao", "Gemas persistidas no item")
	var rm: Dictionary = forge.remove_gem(0, 0)
	check(bool(rm.get("success", false)), "Remove gema e devolve ao inventário")
	check(int(save.save_data.gem.get("dragao", 0)) == 2, "Gema do Dragão voltou ao inventário")


func _test_old_save(save: Node, forge: Node) -> void:
	# Simula save antigo: só "pedra", item sem sockets/gems/stats_base.
	save.save_data = {
		"versao": 3,
		"ouro": 500,
		"mat": {"pedra": 4, "frag": 2},
		"inv": [{"nome": "Espada Velha", "slot": "arma", "stats": {"atk": 9}, "forge": 0, "qualidade": "comum"}],
		"eq": {},
	}
	save._migrate(3)
	save._sanitize()
	forge._ensure_save_state()
	check(int(save.save_data.mat.get("pedra", 0)) == 4, "Save antigo preserva Pedra +1")
	check(int(save.save_data.mat.get("pedra_2", -1)) == 0, "Save antigo ganha pedras +2..+12")
	check(save.save_data.gem is Dictionary and save.save_data.gem.has("dragao"), "Save antigo ganha inventário de gemas")
	check(int(save.save_data.inv[0].get("sockets", -1)) == 0, "Item antigo ganha sockets=0")
	check(save.save_data.inv[0].get("gems", null) is Array, "Item antigo ganha lista de gemas")
	var r: Dictionary = forge.forge(0)
	check(bool(r.get("success", false)), "Forja funciona em save antigo migrado: " + str(r.get("msg", "")))
	check(int(save.save_data.mat.get("pedra", 0)) == 2, "Save antigo consome 2 Pedras +1")


func _test_roundtrip(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	forge._set_stone_count(save.save_data, 1, 2)
	forge._set_stone_count(save.save_data, 7, 4)
	save.save_data.ouro = 5000
	save.save_data.mat["perola"] = 1
	save.save_data.mat["broca"] = 2
	var rf: Dictionary = forge.forge(0)
	check(bool(rf.get("success", false)), "Prepara item +1 para roundtrip")
	forge.open_socket(0)
	forge.insert_gem(0, "tartaruga")
	save.store()
	var snap_forge := int(save.save_data.inv[0].get("forge", 0))
	var snap_sockets := int(save.save_data.inv[0].get("sockets", 0))
	var snap_gems: Array = save.save_data.inv[0].get("gems", []).duplicate()
	var snap_p7 := int(save.save_data.mat.get("pedra_7", 0))
	var snap_broca := int(save.save_data.mat.get("broca", 0))
	var snap_gem := int(save.save_data.gem.get("tartaruga", 0))
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(int(save.save_data.inv[0].get("forge", -1)) == snap_forge, "Roundtrip preserva nível de forja")
	check(int(save.save_data.inv[0].get("sockets", -1)) == snap_sockets, "Roundtrip preserva soquetes")
	check(save.save_data.inv[0].get("gems", []) == snap_gems, "Roundtrip preserva gemas encaixadas")
	check(int(save.save_data.mat.get("pedra_7", -1)) == snap_p7, "Roundtrip preserva Pedra +7")
	check(int(save.save_data.mat.get("broca", -1)) == snap_broca, "Roundtrip preserva Broca")
	check(int(save.save_data.gem.get("tartaruga", -1)) == snap_gem, "Roundtrip preserva inventário de gemas")


func _ints(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for v in raw:
			out.append(int(v))
	return out


func _finish() -> void:
	print("RESULTADO forja v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
