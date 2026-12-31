extends SceneTree
# Valida Compose +13..+20, evolução Divino→Celestial→Ancestral→Primordial,
# migração de Transcendente, quebra integrada ao desmonte e trajes.

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")
const _ItemCompose := preload("res://scripts/systems/ItemCompose.gd")
const _CostumeSystem := preload("res://scripts/systems/CostumeSystem.gd")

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
	var eq := root.get_node_or_null("EquipSys")
	check(save != null, "SaveManager autoload presente")
	check(forge != null, "ForgeSys autoload presente")
	check(eq != null, "EquipSys autoload presente")
	if save == null or forge == null or eq == null:
		_finish()
		return

	_ItemStats.reload()
	_ItemCompose.reload()
	_CostumeSystem.reload()
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	forge.load_data()
	forge._ensure_save_state()
	eq.reload_from_save()

	_test_tables()
	_test_rarity_migration()
	_test_compose(save, forge, eq)
	_test_evolution(save, forge)
	_test_break(save, forge)
	_test_costumes(save, forge, eq)
	_test_old_save(save, forge, eq)
	_test_roundtrip(save, forge, eq)
	_finish()


func _fresh(save: Node, forge: Node, eq: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 100000
	save.save_data["inv"] = [
		forge.make_item("Lâmina Compose", "arma", {"atk": 10}, "divino"),
	]
	save.save_data.inv[0]["flat"] = {"atk": 1}
	save.save_data.inv[0]["stats_base"] = {"atk": 10}
	save.save_data.inv[0]["forge"] = 12
	save.save_data.inv[0]["plus"] = 12
	forge.normalize_item(save.save_data.inv[0])
	save.save_data.mat["perola"] = 40
	save.save_data.mat["frag_maior"] = 40
	save.save_data.mat["essencia"] = 20
	forge._ensure_save_state()
	forge.clear_forced_roll()
	forge.set_rng_seed(99)
	eq.reload_from_save()
	eq.set_classe("warrior")


func _test_tables() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/compose_evolucao.json"))
	check(parsed is Dictionary, "data/compose_evolucao.json parseia")
	if parsed is Dictionary:
		check(int(parsed.get("compose", {}).get("plus_max", 0)) == 20, "Compose vai até +20")
		check(int(parsed.get("compose", {}).get("niveis", {}).get("13", {}).get("ouro", 0)) == 840, "Compose +13 custa 840 ouro")
		check(is_equal_approx(float(parsed.get("evolucao", {}).get("mult_evo", {}).get("8", 0.0)), 2.7), "Celestial mantém mult_evo 2.70")
		check(is_equal_approx(float(parsed.get("evolucao", {}).get("mult_evo", {}).get("10", 0.0)), 3.65), "Primordial mult_evo 3.65")
	var trajes: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/trajes.json"))
	check(trajes is Dictionary and trajes.get("catalogo", {}).has("dragao_escarlate"), "data/trajes.json tem o Dragão Escarlate")
	check(_CostumeSystem.is_valid("manto_sombrio"), "Variante Manto Sombrio entra no catálogo")


func _test_rarity_migration() -> void:
	check(_ItemStats.rarity_level({"raridade": "divino"}) == 7, "divino continua raridade 7")
	check(_ItemStats.rarity_level({"raridade": "transcendente"}) == 8, "transcendente migra para o nível 8")
	check(_ItemStats.rarity_id(8) == "celestial", "Nível 8 canônico é celestial")
	check(_ItemStats.rarity_level({"raridade": "celestial"}) == 8, "celestial = raridade 8")
	check(_ItemStats.rarity_level({"raridade": "ancestral"}) == 9, "ancestral = raridade 9")
	check(_ItemStats.rarity_level({"raridade": "primordial"}) == 10, "primordial = raridade 10")
	check(is_equal_approx(_ItemStats.mult_evo_for_level(8), 2.7), "Nível 8 conserva mult_evo 2.70")
	check(is_equal_approx(_ItemStats.mult_evo_for_level(9), 3.15), "Ancestral mult_evo 3.15")
	var legacy := {"slot": "arma", "stats": {"atk": 10}, "stats_base": {"atk": 10}, "flat": {"atk": 0}, "raridade": "transcendente", "forge": 12}
	_ItemStats.normalize_item(legacy)
	check(str(legacy.get("raridade", "")) == "celestial", "Normalize reescreve transcendente como celestial")
	check(int(legacy.get("raridade_nivel", 0)) == 8, "Item migrado fica raridade_nivel 8")
	check(bool(legacy.get("evoluido", false)), "Item migrado marca evoluido")
	var want := int(roundf((10.0 + 0.08 * 10.0 * 12.0 + 0.0) * 2.7))
	check(int(legacy.get("stats", {}).get("atk", -1)) == want, "Stats do item migrado usam mult_evo 2.70")


func _test_compose(save: Node, forge: Node, eq: Node) -> void:
	_fresh(save, forge, eq)
	var blocked: Dictionary = forge.compose_item(0)
	# item já está +12, então o bloqueio abaixo usa um +11
	save.save_data.inv[0]["forge"] = 11
	save.save_data.inv[0]["plus"] = 11
	save.save_data.inv[0]["compose"] = 0
	forge.normalize_item(save.save_data.inv[0])
	blocked = forge.compose_item(0)
	check(not bool(blocked.get("success", true)), "Compose recusa item abaixo de +12")
	check(int(save.save_data.inv[0].get("forge", 0)) == 11, "Recusa não altera o plus")

	_fresh(save, forge, eq)
	var refine_block: Dictionary = forge.refine(0)
	check(not bool(refine_block.get("success", true)), "Refino continua parado em +12")
	var req: Dictionary = forge.compose_requirements(save.save_data.inv[0])
	check(int(req.get("para", 0)) == 13 and int(req.get("ouro", 0)) == 840, "Requisito de +12→+13 vem da tabela")
	var pearl_before := int(save.save_data.mat.get("perola", 0))
	var frag_before := int(save.save_data.mat.get("frag_maior", 0))
	var gold_before := int(save.save_data.ouro)
	forge.set_forced_roll(0.0)
	var up: Dictionary = forge.compose_item(0)
	check(bool(up.get("success", false)), "Compose +12→+13: " + str(up.get("msg", "")))
	check(int(save.save_data.inv[0].get("forge", 0)) == 13, "Item ficou +13")
	check(int(save.save_data.inv[0].get("compose", 0)) == 1, "Campo compose ficou 1")
	check(int(save.save_data.mat.get("perola", 0)) == pearl_before - 1, "Compose +13 consome 1 Pérola")
	check(int(save.save_data.mat.get("frag_maior", 0)) == frag_before - 1, "Compose +13 consome 1 Fragmento Maior")
	check(int(save.save_data.ouro) == gold_before - 840, "Compose +13 consome 840 ouro")
	var want := int(roundf((10.0 + 0.08 * 10.0 * 13.0 + 1.0 * 13.0) * 2.3))
	check(int(save.save_data.inv[0]["stats"].get("atk", -1)) == want, "Plus +13 entra na fórmula de stats (%d)" % want)

	_fresh(save, forge, eq)
	save.save_data.mat["perola"] = 0
	gold_before = int(save.save_data.ouro)
	var missing: Dictionary = forge.compose_item(0)
	check(not bool(missing.get("success", true)), "Sem Pérola o compose é recusado")
	check(int(save.save_data.ouro) == gold_before, "Compose sem material não gasta ouro")
	check(int(save.save_data.inv[0].get("forge", 0)) == 12, "Compose sem material não altera o item")

	_fresh(save, forge, eq)
	forge.set_forced_roll(0.0)
	for n in range(13, 21):
		var step: Dictionary = forge.compose_item(0)
		check(bool(step.get("success", false)), "Compose sobe para +%d" % n)
	check(int(save.save_data.inv[0].get("forge", 0)) == 20, "Compose chega a +20")
	check(not bool(forge.compose_item(0).get("success", true)), "Compose +20 recusa novo nível")
	var want20 := int(roundf((10.0 + 0.08 * 10.0 * 20.0 + 1.0 * 20.0) * 2.3))
	check(int(save.save_data.inv[0]["stats"].get("atk", -1)) == want20, "Plus +20 entra na fórmula (%d)" % want20)

	# Chance abaixo de 1 usa o RNG semeável, sem reduzir o plus.
	_fresh(save, forge, eq)
	_ItemCompose.data["compose"]["niveis"]["13"]["chance"] = 0.5
	forge.set_forced_roll(0.99)
	pearl_before = int(save.save_data.mat.get("perola", 0))
	var failed: Dictionary = forge.compose_item(0)
	check(not bool(failed.get("success", true)) and str(failed.get("reason", "")) == "falha", "RNG alto falha o compose quando a chance é 50%")
	check(int(save.save_data.inv[0].get("forge", 0)) == 12, "Falha de compose não reduz o plus")
	check(int(save.save_data.mat.get("perola", 0)) == pearl_before - 1, "Falha de compose consome a Pérola")
	_ItemCompose.data["compose"]["niveis"]["13"]["chance"] = 1.0
	forge.clear_forced_roll()


func _test_evolution(save: Node, forge: Node) -> void:
	_fresh(save, forge, root.get_node("EquipSys"))
	var ess_before := int(save.save_data.mat.get("essencia", 0))
	var r: Dictionary = forge.evolve_rarity(0)
	check(bool(r.get("success", false)), "Divino +12 evolui para Celestial: " + str(r.get("msg", "")))
	check(str(save.save_data.inv[0].get("raridade", "")) == "celestial", "Item ficou celestial")
	check(int(save.save_data.inv[0].get("raridade_nivel", 0)) == 8, "raridade_nivel ficou 8")
	check(is_equal_approx(float(save.save_data.inv[0].get("mult_evo", 0.0)), 2.7), "Celestial aplica mult_evo 2.70")
	check(int(save.save_data.mat.get("essencia", 0)) == ess_before - 1, "Primeira evolução consome 1 Essência")

	save.save_data.mat["frag_maior"] = 0
	var missing: Dictionary = forge.evolve_rarity(0)
	check(not bool(missing.get("success", true)), "Sem Fragmento Maior a evolução Ancestral é recusada")
	check(str(save.save_data.inv[0].get("raridade", "")) == "celestial", "Falha de evolução não altera a raridade")

	save.save_data.mat["frag_maior"] = 10
	save.save_data.mat["perola"] = 10
	var anc: Dictionary = forge.evolve_rarity(0)
	check(bool(anc.get("success", false)), "Celestial evolui para Ancestral")
	check(str(save.save_data.inv[0].get("raridade", "")) == "ancestral", "Item ficou ancestral")
	check(is_equal_approx(float(save.save_data.inv[0].get("mult_evo", 0.0)), 3.15), "Ancestral aplica mult_evo 3.15")

	var low: Dictionary = forge.evolve_rarity(0)
	check(not bool(low.get("success", true)), "Primordial exige +15")
	save.save_data.inv[0]["forge"] = 15
	save.save_data.inv[0]["plus"] = 15
	forge.normalize_item(save.save_data.inv[0])
	var pri: Dictionary = forge.evolve_rarity(0)
	check(bool(pri.get("success", false)), "Ancestral +15 evolui para Primordial")
	check(str(save.save_data.inv[0].get("raridade", "")) == "primordial", "Item ficou primordial")
	check(is_equal_approx(float(save.save_data.inv[0].get("mult_evo", 0.0)), 3.65), "Primordial aplica mult_evo 3.65")
	check(not bool(forge.evolve_rarity(0).get("success", true)), "Primordial não evolui de novo")

	_fresh(save, forge, root.get_node("EquipSys"))
	save.save_data.inv[0]["raridade"] = "transcendente"
	save.save_data.inv[0]["raridade_nivel"] = 8
	forge.normalize_item(save.save_data.inv[0])
	check(str(save.save_data.inv[0].get("raridade", "")) == "celestial", "Evolução antiga transcendente vira celestial")
	var next: Dictionary = forge.evolve_rarity(0)
	check(bool(next.get("success", false)) and str(save.save_data.inv[0].get("raridade", "")) == "ancestral", "Item migrado segue a cadeia para Ancestral")


func _test_break(save: Node, forge: Node) -> void:
	_fresh(save, forge, root.get_node("EquipSys"))
	save.save_data.inv[0]["raridade"] = "raro"
	save.save_data.inv[0]["raridade_nivel"] = 2
	save.save_data.inv[0]["evoluido"] = false
	save.save_data.inv[0]["forge"] = 0
	save.save_data.inv[0]["plus"] = 0
	save.save_data.inv[0]["sockets"] = 1
	save.save_data.inv[0]["gems"] = ["dragao"]
	forge.normalize_item(save.save_data.inv[0])
	var gems_before := int(save.save_data.gem.get("dragao", 0))
	var broken: Dictionary = forge.break_item(0)
	check(bool(broken.get("success", false)), "Quebra de item raro funciona")
	check(int(broken.get("fragmentos", {}).get("frag_menor", 0)) == 2, "Quebra reusa o rendimento de fragmentos do raro")
	check(int(broken.get("fragmentos", {}).get("frag_medio", 0)) == 1, "Quebra mantém 1 fragmento médio do raro")
	check(int(save.save_data.gem.get("dragao", 0)) == gems_before + 1, "Quebra devolve a gema encaixada")
	check(save.save_data.inv.is_empty(), "Quebra remove o item da bolsa")

	_fresh(save, forge, root.get_node("EquipSys"))
	save.save_data.inv.append(forge.make_item("Anel Reserva", "anel", {"atk": 5}, "raro"))
	var dismantled: Dictionary = forge.dismantle_item(1)
	check(bool(dismantled.get("success", false)), "Desmonte antigo continua disponível")
	check(int(dismantled.get("fragmentos", {}).get("frag_menor", 0)) == 2, "Desmonte de raro continua rendendo 2 menores")

	_fresh(save, forge, root.get_node("EquipSys"))
	save.save_data.inv[0]["forge"] = 13
	save.save_data.inv[0]["plus"] = 13
	forge.normalize_item(save.save_data.inv[0])
	var pearl_before := int(save.save_data.mat.get("perola", 0))
	var ess_before := int(save.save_data.mat.get("essencia", 0))
	var divine_break: Dictionary = forge.break_item(0)
	check(bool(divine_break.get("success", false)), "Quebra de divino +13 funciona")
	check(int(divine_break.get("materiais", {}).get("perola", 0)) == 1, "Plus +13 devolve 1 Pérola")
	check(int(divine_break.get("materiais", {}).get("essencia", 0)) == 1, "Divino devolve 1 Essência")
	check(int(save.save_data.mat.get("perola", 0)) == pearl_before + 1, "Pérola volta ao inventário")
	check(int(save.save_data.mat.get("essencia", 0)) == ess_before + 1, "Essência volta ao inventário")
	check(int(divine_break.get("fragmentos", {}).get("frag_maior", 0)) == 1, "Divino rende 1 fragmento maior")


func _test_costumes(save: Node, forge: Node, eq: Node) -> void:
	_fresh(save, forge, eq)
	check(eq.list_slots().size() == 15, "Traje não entra nos 15 slots")
	check(eq.add_traje("dragao_escarlate"), "Coleção recebe o Dragão Escarlate")
	check(eq.equip_traje("dragao_escarlate"), "Warrior equipa traje de warrior/trojan")
	var weapon: Dictionary = save.save_data.inv[0]
	check(eq.equip("arma", weapon), "Equipa a arma para medir o bônus do traje")
	var base_atk := int(forge.effective_stats(eq.get_equipped("arma")).get("atk", 0))
	var total := int(eq.get_total_stats().get("atk", 0))
	var want := int(roundf(float(base_atk) * 1.12))
	check(total == want, "Traje aplica 12 por cento de ATK sobre o equipamento (%d)" % want)
	check(str(save.save_data.get("traje", "")) == "dragao_escarlate", "Save guarda o traje equipado")

	eq.set_classe("ninja")
	check(str(eq.get_traje()) == "", "Troca para classe incompatível desequipa o traje")
	check(not eq.equip_traje("dragao_escarlate"), "Ninja não equipa Dragão Escarlate")

	eq.set_classe("warrior")
	check(eq.add_traje("jade_imperial"), "Coleção recebe Jade Imperial")
	check(not eq.equip_traje("jade_imperial"), "Warrior não equipa traje de Taoist")
	eq.set_classe("taoist")
	check(eq.equip_traje("jade_imperial"), "Taoist equipa Jade Imperial")
	var vida := int(eq.get_total_stats().get("vida", 0))
	check(vida >= 120, "Jade Imperial soma 120 de vida")

	eq.set_classe("warrior")
	check(eq.add_traje("fenix_dourada"), "Coleção recebe Fênix Dourada")
	var arma: Dictionary = forge.make_item("Lança +8", "arma", {"atk": 10}, "comum")
	arma["forge"] = 8
	arma["plus"] = 8
	forge.normalize_item(arma)
	eq.equip("arma", arma)
	check(eq.equip_traje("fenix_dourada"), "Fênix Dourada pode ser vestida")
	check(not eq.traje_bonus_active(), "Bônus da Fênix fica inativo com arma abaixo de +9")
	arma["forge"] = 9
	arma["plus"] = 9
	forge.normalize_item(arma)
	eq.equip("arma", arma)
	check(eq.traje_bonus_active(), "Bônus da Fênix ativa com arma +9")
	var unequipped: String = str(eq.unequip_traje())
	check(unequipped == "fenix_dourada" and eq.get_traje() == "", "Unequip remove o traje e mantém a coleção")
	check(eq.owned_trajes().has("fenix_dourada"), "Traje continua na coleção depois de desequipar")


func _test_old_save(save: Node, forge: Node, eq: Node) -> void:
	save.save_data = {
		"versao": 3,
		"ouro": 500,
		"classe": "warrior",
		"mat": {"pedra": 4, "essencia": 2},
		"gem": {"dragao": 1},
		"inv": [{
			"nome": "Lâmina Antiga",
			"slot": "arma",
			"stats": {"atk": 10},
			"forge": 12,
			"raridade": "transcendente",
			"evoluido": true,
		}],
		"eq": {},
	}
	save._migrate(3)
	save._sanitize()
	forge._ensure_save_state()
	eq.reload_from_save()
	var item: Dictionary = save.save_data.inv[0]
	check(str(item.get("raridade", "")) == "celestial", "Save antigo com transcendente vira celestial")
	check(int(item.get("raridade_nivel", 0)) == 8, "Save antigo migrado fica nível 8")
	check(int(item.get("compose", -1)) == 0, "Save antigo ganha compose=0")
	check(str(eq.get_traje()) == "", "Save antigo sem traje carrega traje vazio")
	check(eq.owned_trajes().is_empty(), "Save antigo sem coleção de trajes não quebra")
	check(int(save.save_data.mat.get("perola", -1)) >= 0, "Save antigo aceita Pérola ausente")


func _test_roundtrip(save: Node, forge: Node, eq: Node) -> void:
	_fresh(save, forge, eq)
	forge.set_forced_roll(0.0)
	check(bool(forge.compose_item(0).get("success", false)), "Prepara +13 para roundtrip")
	check(bool(forge.evolve_rarity(0).get("success", false)), "Prepara celestial para roundtrip")
	check(eq.add_traje("dragao_escarlate") and eq.equip_traje("dragao_escarlate"), "Prepara traje para roundtrip")
	eq.equip("arma", save.save_data.inv[0])
	save.store()
	var snap_plus := int(eq.get_equipped("arma").get("plus", 0))
	var snap_compose := int(eq.get_equipped("arma").get("compose", 0))
	var snap_rar := str(eq.get_equipped("arma").get("raridade", ""))
	var snap_atk := int(eq.get_equipped("arma").get("stats", {}).get("atk", 0))
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	forge._ensure_save_state()
	eq.reload_from_save()
	var loaded: Dictionary = eq.get_equipped("arma")
	check(int(loaded.get("plus", -1)) == snap_plus, "Roundtrip preserva plus +13 via campo plus/compose")
	check(int(loaded.get("compose", -1)) == snap_compose, "Roundtrip preserva compose")
	check(str(loaded.get("raridade", "")) == snap_rar, "Roundtrip preserva raridade celestial")
	check(int(loaded.get("stats", {}).get("atk", -1)) == snap_atk, "Roundtrip preserva ATK com plus e evolução")
	check(str(eq.get_traje()) == "dragao_escarlate", "Roundtrip preserva traje equipado")
	check(eq.owned_trajes().has("dragao_escarlate"), "Roundtrip preserva coleção de trajes")
	# SaveManager ainda grava forge limitado a 12 no sanitize; a recuperação usa plus/compose.
	check(snap_plus == 13, "Snapshot do roundtrip estava em +13")


func _finish() -> void:
	print("RESULTADO compose/evolução v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
