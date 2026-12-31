extends SceneTree
# Valida os sistemas avançados de item v99: pd, bênção, polimento, espiritual,
# fragmentos/grau, fusão de gemas, RNG fixo, consumo atômico e roundtrip de save.

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")
const _ItemAdvanced := preload("res://scripts/systems/ItemAdvanced.gd")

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
	_ItemAdvanced.reload()
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	forge.load_data()
	forge._ensure_save_state()
	eq.reload_from_save()

	_test_tables()
	_test_base_formula_intact(forge)
	_test_pd(save, forge)
	_test_bless(save, forge)
	_test_polish(save, forge)
	_test_spiritual(save, forge)
	_test_fragments_and_grau(save, forge)
	_test_gem_fusion(save, forge)
	_test_stat_bonuses(save, forge, eq)
	_test_old_save(save, forge)
	_test_roundtrip(save, forge, eq)
	_finish()


func _fresh(save: Node, forge: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 100000
	save.save_data["jade"] = 200
	save.save_data.mat["jade"] = 200
	save.save_data["inv"] = [
		forge.make_item("Espada Avançada", "arma", {"atk": 10, "def": 4, "vida": 20, "vel": 2}, "comum"),
		forge.make_item("Anel Reserva", "anel", {"atk": 5}, "raro"),
	]
	save.save_data.inv[0]["flat"] = {"atk": 0, "def": 0, "vida": 0, "vel": 0}
	save.save_data.inv[0]["stats_base"] = {"atk": 10, "def": 4, "vida": 20, "vel": 2}
	forge.normalize_item(save.save_data.inv[0])
	save.save_data.mat["frag"] = 50
	save.save_data.mat["selo"] = 20
	save.save_data.mat["essencia"] = 40
	save.save_data.mat["pedra_encaixada"] = 40
	save.save_data.mat["frag_menor"] = 40
	save.save_data.mat["frag_medio"] = 20
	save.save_data.mat["frag_maior"] = 10
	save.save_data.gem = {"dragao": 9, "fenix": 3, "tartaruga": 3, "furia": 3}
	forge._ensure_save_state()
	forge.clear_forced_roll()
	forge.set_rng_seed(99)


func _test_tables() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/itens_avancados.json"))
	check(parsed is Dictionary, "data/itens_avancados.json parseia")
	if not (parsed is Dictionary):
		return
	check(int(parsed.get("pedra_encaixada", {}).get("max", 0)) == 5, "pd máximo 5")
	check(int(parsed.get("bencao", {}).get("max", 0)) == 4, "bênção máxima 4")
	check(int(parsed.get("espiritual", {}).get("max", 0)) == 20, "espiritual máximo 20")
	check(int(parsed.get("gemas", {}).get("fusao_quantidade", 0)) == 3, "fusão de gemas pede 3 iguais")
	var bless: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/blessing.json"))
	check(bless is Dictionary and is_equal_approx(float(bless.get("reducao_por_nivel", 0.0)), 0.02), "blessing.json mantém 2% por nível")
	var variants: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/gem_variants.json"))
	check(variants is Dictionary and is_equal_approx(float(variants.get("dragao_maior", {}).get("bonus", 0.0)), 0.12), "gem_variants grau 2 do Dragão = 0.12")


func _test_base_formula_intact(forge: Node) -> void:
	var item: Dictionary = forge.make_item("Fórmula", "arma", {"atk": 10}, "comum")
	item["flat"] = {"atk": 1}
	item["stats_base"] = {"atk": 10}
	item["forge"] = 5
	forge.normalize_item(item)
	var want := int(roundf((10.0 + 0.08 * 10.0 * 5.0 + 1.0 * 5.0) * 1.0))
	check(int(item["stats"].get("atk", -1)) == want, "item.stats continua na fórmula base v99")
	check(int(item.get("pd", -1)) == 0 and int(item.get("bencao", -1)) == 0, "Item novo nasce com pd=0 e bênção=0")


func _test_pd(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	check(is_equal_approx(float(forge.pd_chance_for(save.save_data.inv[0])), 0.90), "Chance pd 0→1 é 90%")
	forge.set_forced_roll(0.10)
	var gold_before := int(save.save_data.ouro)
	var stones_before := int(save.save_data.mat.get("pedra_encaixada", 0))
	var ok: Dictionary = forge.upgrade_pd(0)
	check(bool(ok.get("success", false)), "pd sobe com RNG abaixo da chance: " + str(ok.get("msg", "")))
	check(int(save.save_data.inv[0].get("pd", 0)) == 1, "Item ficou pd 1")
	check(int(save.save_data.mat.get("pedra_encaixada", 0)) == stones_before - 1, "Sucesso consome 1 Pedra Encaixada")
	check(int(save.save_data.ouro) == gold_before - 80, "Sucesso consome 80 ouro")

	forge.set_forced_roll(0.99)
	gold_before = int(save.save_data.ouro)
	stones_before = int(save.save_data.mat.get("pedra_encaixada", 0))
	var fail: Dictionary = forge.upgrade_pd(0)
	check(not bool(fail.get("success", true)) and str(fail.get("reason", "")) == "falha", "RNG alto falha o pd 1→2")
	check(int(save.save_data.inv[0].get("pd", 0)) == 1, "Falha não sobe o pd")
	check(int(save.save_data.mat.get("pedra_encaixada", 0)) == stones_before - 2, "Falha consome as pedras do nível")
	check(int(save.save_data.ouro) == gold_before - 160, "Falha consome o ouro do nível")

	_fresh(save, forge)
	save.save_data.mat["pedra_encaixada"] = 0
	gold_before = int(save.save_data.ouro)
	var missing: Dictionary = forge.upgrade_pd(0)
	check(not bool(missing.get("success", true)), "Sem Pedra Encaixada a operação é recusada")
	check(int(save.save_data.ouro) == gold_before, "Falta de recurso não gasta ouro")
	check(int(save.save_data.inv[0].get("pd", 0)) == 0, "Falta de recurso não altera o item")

	_fresh(save, forge)
	forge.set_forced_roll(0.0)
	for i in 5:
		var step: Dictionary = forge.upgrade_pd(0)
		check(bool(step.get("success", false)), "pd sobe até o nível %d" % (i + 1))
	check(int(save.save_data.inv[0].get("pd", 0)) == 5, "pd chega a 5")
	var over: Dictionary = forge.upgrade_pd(0)
	check(not bool(over.get("success", true)), "pd 5 recusa novo upgrade")


func _test_bless(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	var selo_before := int(save.save_data.mat.get("selo", 0))
	var gold_before := int(save.save_data.ouro)
	var r: Dictionary = forge.bless_item(0)
	check(bool(r.get("success", false)), "Bênção 0→1: " + str(r.get("msg", "")))
	check(int(save.save_data.inv[0].get("bencao", 0)) == 1, "Item ficou bênção 1")
	check(int(save.save_data.mat.get("selo", 0)) == selo_before - 1, "Bênção 1 consome 1 Selo")
	check(int(save.save_data.ouro) == gold_before - 200, "Bênção 1 consome 200 ouro")
	for i in 3:
		check(bool(forge.bless_item(0).get("success", false)), "Bênção sobe para %d" % (i + 2))
	check(int(save.save_data.inv[0].get("bencao", 0)) == 4, "Bênção chega a 4")
	var over: Dictionary = forge.bless_item(0)
	check(not bool(over.get("success", true)), "Bênção 4 recusa novo selo")

	_fresh(save, forge)
	save.save_data.mat["selo"] = 0
	gold_before = int(save.save_data.ouro)
	var missing: Dictionary = forge.bless_item(0)
	check(not bool(missing.get("success", true)), "Sem Selo a bênção é recusada")
	check(int(save.save_data.ouro) == gold_before, "Bênção sem selo não gasta ouro")


func _test_polish(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	var frag_before := int(save.save_data.mat.get("frag", 0))
	var jade_before := int(save.save_data.jade)
	var gold_before := int(save.save_data.ouro)
	var r: Dictionary = forge.upgrade_quality(0)
	check(bool(r.get("success", false)), "Polimento 0→1 via upgrade_quality: " + str(r.get("msg", "")))
	check(int(save.save_data.inv[0].get("qualidade_nivel", 0)) == 1, "Qualidade ficou 1")
	check(int(save.save_data.mat.get("frag", 0)) == frag_before - 2, "Polimento 1 consome 2 Fragmentos Espirituais")
	check(int(save.save_data.jade) == jade_before - 5, "Polimento 1 consome 5 Jade")
	check(int(save.save_data.ouro) == gold_before - 50, "Polimento 1 consome 50 ouro")

	_fresh(save, forge)
	save.save_data.jade = 0
	save.save_data.mat["jade"] = 0
	frag_before = int(save.save_data.mat.get("frag", 0))
	var missing: Dictionary = forge.polish_item(0)
	check(not bool(missing.get("success", true)), "Sem Jade o polimento é recusado")
	check(int(save.save_data.mat.get("frag", 0)) == frag_before, "Sem Jade os fragmentos permanecem")

	_fresh(save, forge)
	for i in 5:
		check(bool(forge.polish_item(0).get("success", false)), "Polimento sobe para %d" % (i + 1))
	check(int(forge.quality_level(save.save_data.inv[0])) == 5, "Qualidade chega a 5")
	check(not bool(forge.polish_item(0).get("success", true)), "Qualidade 5 recusa novo polimento")


func _test_spiritual(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	var ess_before := int(save.save_data.mat.get("essencia", 0))
	var gold_before := int(save.save_data.ouro)
	var r: Dictionary = forge.forge_spiritual(0, "atk")
	check(bool(r.get("success", false)), "Refino espiritual ATK +1: " + str(r.get("msg", "")))
	check(int(save.save_data.inv[0].get("espiritual", {}).get("atk", 0)) == 1, "ATK espiritual ficou 1")
	check(int(save.save_data.mat.get("essencia", 0)) == ess_before - 1, "Consome 1 Essência")
	check(int(save.save_data.ouro) == gold_before - 50, "Primeiro nível espiritual custa 50 ouro")
	check(not bool(forge.forge_spiritual(0, "crit").get("success", true)), "Atributo fora dos 4 é recusado")
	for i in 19:
		if not bool(forge.forge_spiritual(0, "atk").get("success", false)):
			check(false, "Espiritual ATK deveria subir no passo %d" % (i + 2))
			break
	check(int(save.save_data.inv[0].get("espiritual", {}).get("atk", 0)) == 20, "ATK espiritual chega a 20")
	check(not bool(forge.forge_spiritual(0, "atk").get("success", true)), "Espiritual 20 recusa novo ponto")
	check(bool(forge.forge_spiritual(0, "vida").get("success", false)), "Os 4 atributos são independentes")

	_fresh(save, forge)
	save.save_data.mat["essencia"] = 0
	gold_before = int(save.save_data.ouro)
	var missing: Dictionary = forge.forge_spiritual(0, "def")
	check(not bool(missing.get("success", true)), "Sem Essência o espiritual é recusado")
	check(int(save.save_data.ouro) == gold_before, "Espiritual sem essência não gasta ouro")


func _test_fragments_and_grau(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	var yielded: Dictionary = forge.dismantle_item(1)
	check(bool(yielded.get("success", false)), "Desmonte de item raro gera fragmentos")
	check(int(yielded.get("fragmentos", {}).get("frag_menor", 0)) == 2, "Raro rende 2 fragmentos menores")
	check(int(yielded.get("fragmentos", {}).get("frag_medio", 0)) == 1, "Raro rende 1 fragmento médio")
	check(save.save_data.inv.size() == 1, "Desmonte remove o item da bolsa")

	_fresh(save, forge)
	var conv: Dictionary = forge.fuse_fragments("frag_menor", 2)
	check(bool(conv.get("success", false)), "3 menores viram 1 médio (lote 2)")
	check(int(save.save_data.mat.get("frag_menor", 0)) == 34, "Conversão consome 6 menores")
	var gold_before := int(save.save_data.ouro)
	var menor_before := int(save.save_data.mat.get("frag_menor", 0))
	var up: Dictionary = forge.upgrade_grau(0)
	check(bool(up.get("success", false)), "Grau 0→1: " + str(up.get("msg", "")))
	check(int(save.save_data.inv[0].get("grau", 0)) == 1, "Item ficou grau 1")
	check(int(save.save_data.mat.get("frag_menor", 0)) == menor_before - 5, "Grau 1 consome 5 menores")
	check(int(save.save_data.ouro) == gold_before - 100, "Grau 1 consome 100 ouro")

	_fresh(save, forge)
	save.save_data.mat["frag_menor"] = 1
	gold_before = int(save.save_data.ouro)
	var missing: Dictionary = forge.upgrade_grau(0)
	check(not bool(missing.get("success", true)), "Sem fragmentos o grau é recusado")
	check(int(save.save_data.ouro) == gold_before, "Grau sem fragmento não gasta ouro")
	check(int(save.save_data.inv[0].get("grau", 0)) == 0, "Grau sem fragmento não altera o item")

	_fresh(save, forge)
	save.save_data.mat["frag_menor"] = 99
	save.save_data.mat["frag_medio"] = 99
	save.save_data.mat["frag_maior"] = 99
	for i in 5:
		check(bool(forge.upgrade_grau(0).get("success", false)), "Grau sobe para %d" % (i + 1))
	check(int(save.save_data.inv[0].get("grau", 0)) == 5, "Grau chega a 5")
	check(not bool(forge.upgrade_grau(0).get("success", true)), "Grau 5 recusa novo upgrade")


func _test_gem_fusion(save: Node, forge: Node) -> void:
	_fresh(save, forge)
	check(int(forge.get_gem_count("dragao")) == 9, "Save inicia com 9 Dragões grau 1")
	var r: Dictionary = forge.fuse_gems("dragao", 2)
	check(bool(r.get("success", false)), "Funde 6 Dragões grau 1 em 2 grau 2")
	check(int(forge.get_gem_count("dragao")) == 3, "Restam 3 Dragões grau 1")
	check(int(forge.get_gem_count("dragao_maior")) == 2, "Gerou 2 Dragões Maiores")
	var up: Dictionary = forge.fuse_gems("dragao_maior", 0)
	check(not bool(up.get("success", true)), "Quantidade 0 é recusada")
	save.save_data.gem["dragao_maior"] = 3
	var g3: Dictionary = forge.fuse_gems("dragao_maior", 1)
	check(bool(g3.get("success", false)), "3 Dragões Maiores viram 1 grau 3")
	check(int(forge.get_gem_count("dragao_3")) == 1, "Gerou Dragão grau 3")
	save.save_data.gem["dragao"] = 2
	var missing: Dictionary = forge.fuse_gems("dragao", 1)
	check(not bool(missing.get("success", true)), "Menos de 3 gemas recusa a fusão")
	check(int(forge.get_gem_count("dragao")) == 2, "Fusão recusada não consome gemas")

	_fresh(save, forge)
	save.save_data.mat["broca"] = 2
	forge.open_socket(0)
	save.save_data.gem["dragao_maior"] = 1
	var ins: Dictionary = forge.insert_gem(0, "dragao_maior")
	check(bool(ins.get("success", false)), "Encaixa Dragão Maior")
	check(str(save.save_data.inv[0].get("gems", [])[0]) == "dragao_maior", "Item guarda a gema graduada")
	var rm: Dictionary = forge.remove_gem(0, 0)
	check(bool(rm.get("success", false)), "Remove gema graduada")
	check(int(forge.get_gem_count("dragao_maior")) == 1, "Gema graduada volta ao inventário")
	var legacy: Dictionary = forge.insert_gem(0, "dragao")
	check(bool(legacy.get("success", false)), "Gema legada dragao continua encaixando")
	check(str(save.save_data.inv[0].get("gems", [])[0]) == "dragao", "Gema grau 1 permanece com a chave antiga")


func _test_stat_bonuses(save: Node, forge: Node, eq: Node) -> void:
	_fresh(save, forge)
	var item: Dictionary = save.save_data.inv[0]
	var base_atk := int(item["stats"].get("atk", 0))
	item["qualidade"] = 1
	item["qualidade_nivel"] = 1
	item["pd"] = 1
	item["grau"] = 1
	item["bencao"] = 1
	item["espiritual"] = {"atk": 2, "def": 0, "vida": 0, "vel": 0}
	forge.normalize_item(item)
	check(int(item["stats"].get("atk", -1)) == base_atk, "Bônus avançados não alteram item.stats da fórmula base")
	var effective: Dictionary = forge.effective_stats(item)
	var scaled := float(base_atk) * 1.03 * 1.04 * 1.05
	var want := int(roundf(scaled)) + 2
	check(int(effective.get("atk", -1)) == want, "ATK efetivo aplica polimento, pd, grau e espiritual (%d)" % want)
	var base_def := int(item["stats"].get("def", 0))
	var def_scaled := float(base_def) * 1.03 * 1.04 * 1.05 * 1.02
	check(int(effective.get("def", -1)) == int(roundf(def_scaled)), "DEF efetiva também recebe bênção")
	eq.equip("arma", item)
	var total := int(eq.get_total_stats().get("atk", 0))
	check(total == int(effective.get("atk", -1)), "EquipSys soma o ATK efetivo com bônus avançados")


func _test_old_save(save: Node, forge: Node) -> void:
	save.save_data = {
		"versao": 3,
		"ouro": 500,
		"mat": {"pedra": 4, "frag": 2, "selo": 1},
		"gem": {"dragao": 2},
		"inv": [{"nome": "Espada Velha", "slot": "arma", "stats": {"atk": 9}, "forge": 0, "qualidade": "comum"}],
		"eq": {},
	}
	save._migrate(3)
	save._sanitize()
	forge._ensure_save_state()
	var item: Dictionary = save.save_data.inv[0]
	check(int(item.get("pd", -1)) == 0, "Save antigo ganha pd=0")
	check(int(item.get("bencao", -1)) == 0, "Save antigo ganha bênção=0")
	check(int(item.get("grau", -1)) == 0, "Save antigo ganha grau=0")
	check(item.get("espiritual", null) is Dictionary, "Save antigo ganha dicionário espiritual")
	check(int(save.save_data.mat.get("pedra_encaixada", -1)) == 0, "Save antigo ganha Pedra Encaixada")
	check(int(save.save_data.mat.get("frag_menor", -1)) == 0, "Save antigo ganha fragmentos de item")
	check(int(save.save_data.gem.get("dragao", 0)) == 2, "Save antigo preserva gemas grau 1")
	check(int(save.save_data.gem.get("dragao_maior", -1)) == 0, "Save antigo ganha chave de gema grau 2")
	var r: Dictionary = forge.bless_item(0)
	check(bool(r.get("success", false)), "Bênção funciona em save antigo migrado")


func _test_roundtrip(save: Node, forge: Node, eq: Node) -> void:
	_fresh(save, forge)
	forge.set_forced_roll(0.0)
	check(bool(forge.upgrade_pd(0).get("success", false)), "Prepara pd para roundtrip")
	check(bool(forge.bless_item(0).get("success", false)), "Prepara bênção para roundtrip")
	check(bool(forge.polish_item(0).get("success", false)), "Prepara polimento para roundtrip")
	check(bool(forge.forge_spiritual(0, "vel").get("success", false)), "Prepara espiritual para roundtrip")
	save.save_data.mat["frag_menor"] = 20
	check(bool(forge.upgrade_grau(0).get("success", false)), "Prepara grau para roundtrip")
	save.save_data.gem["dragao"] = 6
	check(bool(forge.fuse_gems("dragao", 1).get("success", false)), "Prepara gema grau 2 para roundtrip")
	eq.equip("arma", save.save_data.inv[0])
	save.store()
	var snap_pd := int(eq.get_equipped("arma").get("pd", 0))
	var snap_bless := int(eq.get_equipped("arma").get("bencao", 0))
	var snap_qual := int(eq.get_equipped("arma").get("qualidade_nivel", 0))
	var snap_grau := int(eq.get_equipped("arma").get("grau", 0))
	var snap_vel := int(eq.get_equipped("arma").get("espiritual", {}).get("vel", 0))
	var snap_maior := int(save.save_data.gem.get("dragao_maior", 0))
	var snap_frag := int(save.save_data.mat.get("frag_menor", 0))
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	forge._ensure_save_state()
	eq.reload_from_save()
	var loaded: Dictionary = eq.get_equipped("arma")
	check(int(loaded.get("pd", -1)) == snap_pd, "Roundtrip preserva pd")
	check(int(loaded.get("bencao", -1)) == snap_bless, "Roundtrip preserva bênção")
	check(int(loaded.get("qualidade_nivel", -1)) == snap_qual, "Roundtrip preserva qualidade")
	check(int(loaded.get("grau", -1)) == snap_grau, "Roundtrip preserva grau")
	check(int(loaded.get("espiritual", {}).get("vel", -1)) == snap_vel, "Roundtrip preserva espiritual")
	check(int(save.save_data.gem.get("dragao_maior", -1)) == snap_maior, "Roundtrip preserva gema grau 2")
	check(int(save.save_data.mat.get("frag_menor", -1)) == snap_frag, "Roundtrip preserva fragmentos de item")


func _finish() -> void:
	print("RESULTADO itens avançados v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
