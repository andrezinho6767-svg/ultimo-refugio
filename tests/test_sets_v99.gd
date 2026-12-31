extends SceneTree
# Sets v99: limiares 3/5/8, detecção de peças, bônus por raridade e roundtrip de set_id.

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
	check(save != null, "SaveManager autoload presente")
	if save == null:
		_finish()
		return
	var mgr = load("res://scripts/systems/SetManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	_test_tabela(mgr)
	_test_deteccao(mgr)
	_test_limiares(mgr)
	_test_raridade(mgr)
	_test_marcar_e_falha(mgr)
	_test_roundtrip(save, mgr)
	_finish()


func _peca(set_id: String, slot: String, raridade: String = "comum") -> Dictionary:
	return {"nome": "Peça %s %s" % [set_id, slot], "slot": slot, "set_id": set_id, "raridade": raridade, "stats": {"atk": 1}}


func _test_tabela(mgr) -> void:
	check(FileAccess.file_exists("res://data/sets.json"), "data/sets.json existe")
	check(mgr.set_ids().has("dragao") and mgr.set_ids().has("fenix") and mgr.set_ids().has("tartaruga"), "Três sets clássicos presentes")
	var d: Dictionary = mgr.def_set("dragao")
	check(int(d.get("pecas", 0)) == 3, "Campo pecas=3 preservado para o lobby")
	check(d.get("bonus", {}) is Dictionary and float(d["bonus"].get("atk", 0.0)) == 0.15, "Bônus legado do Dragão preservado")
	var lim: Array = d.get("limiares", [])
	check(lim.size() == 3 and int(lim[0]) == 3 and int(lim[1]) == 5 and int(lim[2]) == 8, "Limiares 3/5/8")
	check((d.get("pecas_ids", []) as Array).size() == 8, "Dragão declara 8 peças")


func _test_deteccao(mgr) -> void:
	var gerado := {"nome": "Arma do Dragão Celestial", "slot": "arma", "raridade": "divino"}
	check(mgr.set_id_de(gerado) == "dragao", "Detecta peça pelo nome do catálogo")
	var marcado := {"nome": "Qualquer", "slot": "anel", "set_id": "fenix"}
	check(mgr.set_id_de(marcado) == "fenix", "Detecta peça pelo campo set_id")
	var comum := {"nome": "Espada de Ferro", "slot": "arma"}
	check(mgr.set_id_de(comum) == "", "Item comum não entra em set")
	var bonus_item: Dictionary = mgr.bonus_item(gerado)
	check(bool(bonus_item.get("pertence", false)), "bonus_item marca pertencimento")


func _eq_n(set_id: String, n: int, raridade: String = "comum") -> Dictionary:
	var slots := ["arma", "armadura", "capacete", "botas", "anel", "colar", "pulseira", "luvas"]
	var eq := {}
	for i in n:
		eq[slots[i]] = _peca(set_id, slots[i], raridade)
	return eq


func _test_limiares(mgr) -> void:
	var dois: Dictionary = mgr.avaliar(_eq_n("dragao", 2))
	check(int(_set_row(dois, "dragao").get("limiar", -1)) == 0, "2 peças não ativam set")
	check(dois.get("bonus", {}).is_empty(), "2 peças não geram bônus")

	var tres: Dictionary = mgr.avaliar(_eq_n("dragao", 3, "comum"))
	var row3: Dictionary = _set_row(tres, "dragao")
	check(int(row3.get("limiar", 0)) == 3, "3 peças ativam limiar 3")
	check(is_equal_approx(float(tres["bonus"].get("atk", 0.0)), 0.15), "3 peças comuns: atk +15%")
	check(is_equal_approx(float(tres["bonus"].get("hp", 0.0)), 100.0), "3 peças comuns: hp +100")

	var cinco: Dictionary = mgr.avaliar(_eq_n("dragao", 5, "comum"))
	check(int(_set_row(cinco, "dragao").get("limiar", 0)) == 5, "5 peças ativam limiar 5")
	check(is_equal_approx(float(cinco["bonus"].get("atk", 0.0)), 0.25), "5 peças comuns: atk +25%")

	var oito: Dictionary = mgr.avaliar(_eq_n("dragao", 8, "comum"))
	check(int(_set_row(oito, "dragao").get("limiar", 0)) == 8, "8 peças ativam limiar 8")
	check(is_equal_approx(float(oito["bonus"].get("atk", 0.0)), 0.40), "8 peças comuns: atk +40%")
	check(is_equal_approx(float(oito["bonus"].get("crit", 0.0)), 0.05), "8 peças comuns: crit +5%")

	# Limiar 5 não acumula o de 3; vale o maior limiar atingido.
	check(not is_equal_approx(float(cinco["bonus"].get("atk", 0.0)), 0.40), "Limiar 5 substitui o de 3, não soma os dois")


func _test_raridade(mgr) -> void:
	var comum: Dictionary = mgr.avaliar(_eq_n("tartaruga", 3, "comum"))
	check(is_equal_approx(float(comum["bonus"].get("def", 0.0)), 0.2), "Tartaruga comum 3 peças: def 0.20")
	var divino: Dictionary = mgr.avaliar(_eq_n("tartaruga", 3, "divino"))
	check(is_equal_approx(float(divino["bonus"].get("def", 0.0)), 0.2 * 2.3), "Tartaruga divina escala def pelo mult 2.30")
	check(is_equal_approx(float(divino["bonus"].get("reducao", 0.0)), 0.08 * 2.3), "Tartaruga divina escala redução")

	# Mistura: duas divinas e uma comum → vale a menor (comum, mult 1).
	var misto := {
		"arma": _peca("fenix", "arma", "divino"),
		"armadura": _peca("fenix", "armadura", "divino"),
		"capacete": _peca("fenix", "capacete", "comum"),
	}
	var av: Dictionary = mgr.avaliar(misto)
	check(is_equal_approx(float(_set_row(av, "fenix").get("mult_raridade", 0.0)), 1.0), "Mistura usa a menor raridade")
	check(is_equal_approx(float(av["bonus"].get("atk_mag", 0.0)), 0.12), "Fênix mista fica no bônus comum")

	var prim: Dictionary = mgr.avaliar(_eq_n("fenix", 3, "primordial"))
	check(is_equal_approx(float(prim["bonus"].get("crit", 0.0)), 0.05 * 3.65), "Primordial escala crit por 3.65")


func _test_marcar_e_falha(mgr) -> void:
	var item := {"nome": "Elmo", "slot": "capacete"}
	var ok: Dictionary = mgr.marcar_peca(item, "dragao")
	check(bool(ok.get("success", false)), "Marca peça no set do Dragão")
	check(str(item.get("set_id", "")) == "dragao", "Campo set_id gravado")
	var bad: Dictionary = mgr.marcar_peca(item, "inexistente")
	check(not bool(bad.get("success", true)), "Set inexistente falha")
	var pocao := {"nome": "Poção"}
	var rp: Dictionary = mgr.marcar_peca(pocao, "dragao")
	check(not bool(rp.get("success", true)), "Consumível não entra em set")
	var aplicado: Dictionary = mgr.aplicar(_eq_n("dragao", 3))
	check(bool(aplicado.get("success", false)), "aplicar recalcula bônus sem custo")


func _test_roundtrip(save: Node, mgr) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	var item := {"nome": "Capacete do Dragão Celestial", "slot": "capacete", "stats": {"def": 7}, "forge": 0, "raridade": "divino"}
	mgr.marcar_peca(item, "dragao")
	save.save_data["inv"] = [item]
	save.save_data["eq"] = {"capacete": item.duplicate(true)}
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(str(save.save_data.inv[0].get("set_id", "")) == "dragao", "Roundtrip preserva set_id")
	check(str(save.save_data.eq.get("capacete", {}).get("set_id", "")) == "dragao", "Roundtrip preserva set_id no equipamento")
	var lido = mgr.set_id_de(save.save_data.inv[0])
	check(lido == "dragao", "Após load o SetManager ainda reconhece a peça")


func _set_row(avaliacao: Dictionary, set_id: String) -> Dictionary:
	for row in avaliacao.get("sets", []):
		if row is Dictionary and str(row.get("set_id", "")) == set_id:
			return row
	return {}


func _finish() -> void:
	print("RESULTADO sets v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
