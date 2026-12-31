extends SceneTree
# Valida equipamentos e personagem v99: 5 classes, 15 slots, raridades 0..8,
# fórmula de stats, integração com refino e roundtrip de save.

const _ItemStats := preload("res://scripts/systems/ItemStats.gd")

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
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	forge.load_data()
	forge._ensure_save_state()
	eq.reload_from_save()

	_test_classes(eq, save)
	_test_slots(eq)
	_test_rarities()
	_test_formula(forge)
	_test_refine_integration(save, forge, eq)
	_test_equip_all_slots(save, forge, eq)
	_test_monk_migration(save, eq)
	_test_roundtrip(save, forge, eq)
	_test_legacy_api(eq)
	_finish()


func _test_classes(eq: Node, save: Node) -> void:
	var expected := ["warrior", "trojan", "archer", "taoist", "ninja"]
	var ids: Array = eq.list_classes()
	check(ids.size() == 5, "Há exatamente 5 classes")
	var classes_json: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/classes.json"))
	check(classes_json is Dictionary, "data/classes.json parseia")
	for c in expected:
		check(ids.has(c), "Classe %s está na lista" % c)
		check(classes_json is Dictionary and classes_json.has(c), "data/classes.json contém %s" % c)
		check(eq.set_classe(c), "set_classe(%s) aceito" % c)
		check(str(eq.get_classe()) == c, "Personagem ficou %s" % c)
		check(str(save.save_data.get("classe", "")) == c, "Save persistiu classe %s" % c)
		var data: Dictionary = eq.get_class_data()
		check(not data.is_empty() and str(data.get("nome", "")) != "", "Dados de combate de %s carregados" % c)
		var sheet: Dictionary = eq.get_character_stats()
		check(str(sheet.get("classe", "")) == c and int(sheet.get("atk", 0)) > 0, "Ficha de %s tem ATK de classe" % c)
	check(not ids.has("monk") and not ids.has("monge"), "Monk/Monge fora da lista de classes")
	if classes_json is Dictionary:
		check(not classes_json.has("monk") and not classes_json.has("monge"), "data/classes.json não contém Monk")
	check(eq.set_classe("guerreiro"), "Alias guerreiro aceito")
	check(str(eq.get_classe()) == "warrior", "Alias guerreiro vira warrior")
	eq.set_classe("warrior")


func _test_slots(eq: Node) -> void:
	var expected := [
		"capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira",
		"botas", "acessorio", "asas", "montaria", "reliquia", "mascote", "cinto", "luvas",
	]
	var ids: Array = eq.list_slots()
	check(ids.size() == 15, "Há 15 slots de equipamento")
	var slots_json: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/slots.json"))
	check(slots_json is Dictionary, "data/slots.json parseia")
	for s in expected:
		check(ids.has(s), "Slot %s existe" % s)
		check(slots_json is Dictionary and slots_json.has(s), "data/slots.json contém %s" % s)
		check(eq.equipped.has(s), "EquipSys inicializa o slot %s" % s)
	check(_ItemStats.canonical_slot("elmo") == "capacete", "Alias elmo vira capacete")
	check(_ItemStats.canonical_slot("escudo") == "secundaria", "Alias escudo vira secundaria")


func _test_rarities() -> void:
	var expected_mult := [1.0, 1.12, 1.25, 1.4, 1.55, 1.75, 2.0, 2.3, 2.7]
	var items_json: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	check(items_json is Dictionary and items_json.has("raridades"), "data/items.json tem tabela de raridades")
	for n in 9:
		var mult := _ItemStats.mult_evo_for_level(n)
		check(is_equal_approx(mult, expected_mult[n]), "Raridade %d mult_evo=%.2f" % [n, expected_mult[n]])
		check(_ItemStats.rarity_id(n) != "", "Raridade %d tem id" % n)
	check(_ItemStats.rarity_level({"raridade": "comum"}) == 0, "comum = raridade 0")
	check(_ItemStats.rarity_level({"raridade": "incomum"}) == 1, "incomum = raridade 1")
	check(_ItemStats.rarity_level({"raridade": "refinado"}) == 1, "alias refinado = raridade 1")
	check(_ItemStats.rarity_level({"raridade": "raro"}) == 2, "raro = raridade 2")
	check(_ItemStats.rarity_level({"raridade": "elite"}) == 3, "elite = raridade 3")
	check(_ItemStats.rarity_level({"raridade": "super"}) == 4, "super = raridade 4")
	check(_ItemStats.rarity_level({"raridade": "epico"}) == 5, "epico = raridade 5")
	check(_ItemStats.rarity_level({"raridade": "lendario"}) == 6, "lendario = raridade 6")
	check(_ItemStats.rarity_level({"raridade": "divino"}) == 7, "divino = raridade 7")
	check(_ItemStats.rarity_level({"raridade": "transcendente"}) == 8, "transcendente = raridade 8")
	check(_ItemStats.rarity_level({"qualidade": 4}) == 0, "qualidade numérica da forja não vira raridade")
	check(_ItemStats.rarity_level({"raridade": "divino", "evoluido": true}) == 8, "Item evoluído sobe para raridade 8")


func _expected_stat(base: float, plus: int, flat: float, evo: float) -> int:
	return int(roundf((base + 0.08 * base * float(plus) + flat * float(plus)) * evo))


func _test_formula(forge: Node) -> void:
	check(is_equal_approx(_ItemStats.percent_per_plus(), 0.08), "Percentual por plus é 8% do base")
	var cases := [
		{"base": 10, "plus": 0, "flat": 1, "nivel": 0},
		{"base": 10, "plus": 1, "flat": 1, "nivel": 0},
		{"base": 10, "plus": 5, "flat": 1, "nivel": 0},
		{"base": 10, "plus": 12, "flat": 1, "nivel": 0},
		{"base": 20, "plus": 3, "flat": 2, "nivel": 2},
		{"base": 8, "plus": 7, "flat": 0, "nivel": 6},
		{"base": 15, "plus": 12, "flat": 1, "nivel": 8},
		{"base": 12, "plus": 4, "flat": 1, "nivel": 5},
	]
	for c in cases:
		var item := {
			"nome": "Peça fórmula",
			"slot": "arma",
			"stats_base": {"atk": int(c["base"])},
			"stats": {"atk": int(c["base"])},
			"flat": {"atk": int(c["flat"])},
			"forge": int(c["plus"]),
			"raridade_nivel": int(c["nivel"]),
			"raridade": _ItemStats.rarity_id(int(c["nivel"])),
		}
		forge.normalize_item(item)
		var evo := _ItemStats.mult_evo_for_level(int(c["nivel"]))
		var want := _expected_stat(float(c["base"]), int(c["plus"]), float(c["flat"]), evo)
		var got := int(item["stats"].get("atk", -1))
		check(got == want, "Fórmula base=%s plus=%s flat=%s rar=%s => %d (obtido %d)" % [c["base"], c["plus"], c["flat"], c["nivel"], want, got])
		check(int(item.get("forge", -1)) == int(c["plus"]), "Plus/forge preservado em +%s" % c["plus"])
	# +0 comum sem flat extra: stat = base
	var plain: Dictionary = forge.make_item("Espada lisa", "arma", {"atk": 10}, "comum")
	plain["flat"] = {"atk": 0}
	plain["stats_base"] = {"atk": 10}
	forge.normalize_item(plain)
	check(int(plain["stats"].get("atk", 0)) == 10, "+0 comum sem flat mantém o base")


func _test_refine_integration(save: Node, forge: Node, eq: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 100000
	var item: Dictionary = forge.make_item("Lança de Teste", "arma", {"atk": 10}, "comum")
	item["flat"] = {"atk": 1}
	item["stats_base"] = {"atk": 10}
	forge.normalize_item(item)
	save.save_data["inv"] = [item]
	forge._set_stone_count(save.save_data, 1, 2)
	forge._ensure_save_state()
	var before := int(save.save_data.inv[0]["stats"].get("atk", 0))
	var r: Dictionary = forge.refine(0)
	check(bool(r.get("success", false)), "Refino +0→+1 integrado: " + str(r.get("msg", "")))
	var refined: Dictionary = save.save_data.inv[0]
	check(int(refined.get("forge", 0)) == 1, "Item refinado ficou +1")
	var want := _expected_stat(10.0, 1, 1.0, 1.0)
	check(int(refined["stats"].get("atk", -1)) == want, "Stats pós-refino seguem a fórmula v99 (%d)" % want)
	check(int(refined["stats"].get("atk", 0)) != before or want != before, "Refino alterou o ATK pela fórmula")
	eq.equip("arma", refined)
	var total := int(eq.get_total_stats().get("atk", 0))
	var effective: Dictionary = forge.effective_stats(eq.get_equipped("arma"))
	check(total == int(effective.get("atk", -1)), "Total equipado usa effective_stats da forja")
	check(total == want, "EquipSys soma o ATK já recalculado")


func _slot_item(slot: String, forge: Node) -> Dictionary:
	var stats := {"atk": 4, "def": 3, "vida": 6, "vel": 2, "crit": 1}
	var item: Dictionary = forge.make_item("Item " + slot, slot, stats, "raro")
	item["flat"] = {"atk": 1, "def": 1, "vida": 1, "vel": 1, "crit": 0}
	item["stats_base"] = stats.duplicate(true)
	return forge.normalize_item(item)


func _test_equip_all_slots(save: Node, forge: Node, eq: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eq.reload_from_save()
	eq.set_classe("warrior")
	for slot in eq.list_slots():
		var item: Dictionary = _slot_item(str(slot), forge)
		var ok: bool = eq.equip(str(slot), item)
		check(ok, "Equipou slot %s" % slot)
		check(not eq.get_equipped(str(slot)).is_empty(), "Slot %s ficou ocupado" % slot)
	var totals: Dictionary = eq.get_total_stats()
	check(int(totals.get("atk", 0)) > 0 and int(totals.get("def", 0)) > 0, "Totais somam os 15 slots")
	# Restrição de classe na arma inicial do catálogo
	var arco: Dictionary = _ItemStats.find_catalog_item("arco_basico")
	check(not arco.is_empty(), "Catálogo tem arco_basico")
	eq.set_classe("warrior")
	var denied: bool = eq.equip("arma", arco)
	check(not denied, "Warrior não equipa arma exclusiva do Archer")
	eq.set_classe("archer")
	var allowed: bool = eq.equip("arma", arco)
	check(allowed, "Archer equipa arco_basico")
	# Alias de slot antigo
	var elmo: Dictionary = forge.make_item("Elmo antigo", "elmo", {"def": 4}, "comum")
	eq.set_classe("warrior")
	check(eq.equip("capacete", elmo), "Item com slot legado elmo entra em capacete")
	eq.set_classe("warrior")


func _test_monk_migration(save: Node, eq: Node) -> void:
	save.save_data["classe"] = "monk"
	save._sanitize()
	# SaveManager já descarta classe inválida; EquipSys reforça a migração.
	save.save_data["classe"] = "monk"
	eq.reload_from_save()
	check(str(eq.get_classe()) == "warrior", "Save com Monk migra para warrior")
	check(str(save.save_data.get("classe", "")) == "warrior", "Save gravado deixa de ser Monk")
	save.save_data["classe"] = "monge"
	eq.reload_from_save()
	check(str(eq.get_classe()) == "warrior", "Save com Monge migra para warrior")
	eq.set_classe("ninja")


func _test_roundtrip(save: Node, forge: Node, eq: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eq.reload_from_save()
	eq.set_classe("taoist")
	var arma: Dictionary = forge.make_item("Talismã Persistente", "arma", {"atk": 11}, "epico")
	arma["classe"] = "taoist"
	arma["flat"] = {"atk": 1}
	arma["stats_base"] = {"atk": 11}
	arma["forge"] = 3
	arma["sockets"] = 2
	arma["gems"] = ["dragao"]
	forge.normalize_item(arma)
	check(eq.equip("arma", arma), "Equipou talismã épico +3 com soquete")
	var asas: Dictionary = forge.make_item("Asas Persistentes", "asas", {"atk": 4, "vel": 8}, "lendario")
	asas["forge"] = 2
	asas["sockets"] = 1
	asas["gems"] = []
	forge.normalize_item(asas)
	check(eq.equip("asas", asas), "Equipou asas lendárias")
	save.store()
	var snap_atk := int(eq.get_equipped("arma").get("stats", {}).get("atk", 0))
	var snap_plus := int(eq.get_equipped("arma").get("forge", 0))
	var snap_rar := int(eq.get_equipped("arma").get("raridade_nivel", -1))
	var snap_sock := int(eq.get_equipped("arma").get("sockets", 0))
	var snap_gems: Array = eq.get_equipped("arma").get("gems", []).duplicate()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	forge._ensure_save_state()
	eq.reload_from_save()
	check(str(eq.get_classe()) == "taoist", "Roundtrip preserva classe taoist")
	check(str(save.save_data.get("classe", "")) == "taoist", "Roundtrip preserva classe no SaveManager")
	var loaded: Dictionary = eq.get_equipped("arma")
	check(not loaded.is_empty(), "Roundtrip preserva arma equipada")
	check(int(loaded.get("forge", -1)) == snap_plus, "Roundtrip preserva plus/forge")
	check(int(loaded.get("raridade_nivel", -2)) == snap_rar, "Roundtrip preserva raridade_nivel")
	check(int(loaded.get("sockets", -1)) == snap_sock, "Roundtrip preserva soquetes")
	check(loaded.get("gems", []) == snap_gems, "Roundtrip preserva gemas")
	check(int(loaded.get("stats", {}).get("atk", -1)) == snap_atk, "Roundtrip preserva ATK calculado")
	check(not eq.get_equipped("asas").is_empty(), "Roundtrip preserva slot extra asas")
	check(int(eq.get_equipped("arma").get("raridade_nivel", 0)) == 5, "Épico permanece raridade 5")


func _test_legacy_api(eq: Node) -> void:
	check(eq.has_method("equip"), "API antiga equip permanece")
	check(eq.has_method("unequip"), "API antiga unequip permanece")
	check(eq.has_method("get_total_stats"), "API antiga get_total_stats permanece")
	check(eq.has_method("save"), "API antiga save permanece")
	var totals: Dictionary = eq.get_total_stats()
	for k in ["atk", "def", "vida", "vel", "crit"]:
		check(totals.has(k), "get_total_stats mantém chave %s" % k)
	var removed: Dictionary = eq.unequip("asas")
	check(removed is Dictionary, "unequip devolve dicionário")


func _finish() -> void:
	print("RESULTADO equipamentos v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
