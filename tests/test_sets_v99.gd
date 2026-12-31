extends SceneTree
# Set Bonus v99 seção 2.4: effR = raridade + evo, limiares 3/5/8, maior produto.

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
	check(save != null, "SaveManager presente")
	var mgr = load("res://scripts/systems/SetManager.gd").new()
	root.add_child(mgr)
	mgr.load_data()
	check(mgr.set_ids().has("dragao"), "Catálogo do lobby preservado")
	check(int(mgr.def_set("dragao").get("pecas", 0)) == 3, "Campo pecas=3 preservado")

	var divino := {"slot": "arma", "raridade": "divino", "r": 5, "evo": 0}
	check(mgr.eff_r(divino) == 5, "Divino effR = 5")
	var cel := {"slot": "arma", "raridade": "celestial", "r": 5, "evo": 1}
	check(mgr.eff_r(cel) == 6, "Celestial effR = 6")
	var anc := {"slot": "anel", "raridade": "ancestral"}
	check(mgr.eff_r(anc) == 7, "Ancestral effR = 7")
	var pri := {"slot": "colar", "raridade": "primordial"}
	check(mgr.eff_r(pri) == 8, "Primordial effR = 8")

	var dois := _eq(2, "divino", 5, 0)
	var c2: Dictionary = mgr.melhor_combinacao(dois)
	check(not bool(c2.get("ativo", true)), "2 itens não ativam limiar 3")

	var tres := _eq(3, "divino", 5, 0)
	var c3: Dictionary = mgr.melhor_combinacao(tres)
	check(int(c3.get("quantidade", 0)) == 3 and int(c3.get("raridade", 0)) == 5, "3 Divinos: quantidade 3 raridade 5")
	check(int(c3.get("produto", 0)) == 15, "Produto 3×5 = 15")

	var oito := _eq(8, "divino", 5, 0)
	var c8: Dictionary = mgr.melhor_combinacao(oito)
	check(int(c8.get("quantidade", 0)) == 8 and int(c8.get("produto", 0)) == 40, "8 Divinos: produto 8×5 = 40")

	# 5 Celestiais (effR 6) e 3 Divinos (effR 5): 8×5=40 ganha de 5×6=30
	var misto := {}
	var slots := ["arma", "armadura", "capacete", "botas", "anel", "colar", "pulseira", "luvas"]
	for i in 5:
		misto[slots[i]] = {"slot": slots[i], "raridade": "celestial", "r": 5, "evo": 1}
	for i in range(5, 8):
		misto[slots[i]] = {"slot": slots[i], "raridade": "divino", "r": 5, "evo": 0}
	var cm: Dictionary = mgr.melhor_combinacao(misto)
	check(int(cm.get("produto", 0)) == 40, "Maior produto: 8×5 vence 5×6")
	check(int(cm.get("quantidade", 0)) == 8 and int(cm.get("raridade", 0)) == 5, "Combinação escolhida 8 e r=5")

	# 5 Primordiais: 5×8=40; só 5 peças, limiar 8 não entra
	var cinco_p := _eq(5, "primordial", 5, 3)
	var cp: Dictionary = mgr.melhor_combinacao(cinco_p)
	check(int(cp.get("quantidade", 0)) == 5 and int(cp.get("raridade", 0)) == 8, "5 Primordiais: 5×8")
	check(int(cp.get("produto", 0)) == 40, "Produto 40")

	var bonus: Dictionary = mgr.bonus_personagem(oito)
	check(int(bonus.get("produto", 0)) == 40, "bonus_personagem expõe o produto vencedor")
	var aplicado: Dictionary = mgr.aplicar(oito)
	check(bool(aplicado.get("success", false)), "aplicar recalcula sem custo")

	var item := {"nome": "Elmo", "slot": "capacete"}
	check(bool(mgr.marcar_peca(item, "dragao").get("success", false)), "Marca peça no catálogo")
	check(not bool(mgr.marcar_peca(item, "nao").get("success", true)), "Set inexistente falha")

	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	var peca := {"nome": "Capacete", "slot": "capacete", "stats": {"def": 3}, "forge": 0, "raridade": "divino", "r": 5, "evo": 1}
	save.save_data["inv"] = [peca]
	save.save_data["eq"] = {"capacete": peca.duplicate(true)}
	save.store()
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	check(int(save.save_data.inv[0].get("evo", -1)) == 1, "Roundtrip preserva evo")
	check(mgr.eff_r(save.save_data.inv[0]) == 6, "Após load effR continua 6")
	_testar_bonus_v99(mgr, oito, dois, tres)
	_finish()


func _testar_bonus_v99(mgr, oito: Dictionary, dois: Dictionary, tres: Dictionary) -> void:
	var catalogo: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sets.json"))
	check(catalogo is Dictionary, "sets.json continua objeto")
	if catalogo is Dictionary:
		var chaves: Array = (catalogo as Dictionary).keys()
		check(chaves.has("dragao") and chaves.has("fenix") and chaves.has("tartaruga"), "Catálogo antigo do lobby permanece")
		check(chaves.size() == 3, "Sem chave nova no topo de sets.json")
		var dragao: Dictionary = catalogo["dragao"]
		check(str(dragao.get("nome", "")) == "Set do Dragão", "Lobby ainda lê nome do Dragão")
		check(dragao.get("bonus", {}) is Dictionary, "Lobby ainda lê bonus do Dragão")
		var bloco: Dictionary = dragao.get("bonus_v99", {})
		check(str(bloco.get("origem", "")).contains("escolhido"), "Bônus de atributo marcado escolhido/sem seção")
		check((bloco.get("limiares", {}) as Dictionary).has("3"), "Tabela escolhida tem limiar 3")
		check((bloco.get("limiares", {}) as Dictionary).has("5"), "Tabela escolhida tem limiar 5")
		check((bloco.get("limiares", {}) as Dictionary).has("8"), "Tabela escolhida tem limiar 8")

	var bonus_mgr = load("res://scripts/systems/SetBonusManager.gd").new()
	root.add_child(bonus_mgr)
	bonus_mgr.load_data()
	check(bonus_mgr.sets() != null, "SetBonusManager reutiliza SetManager")
	check(bonus_mgr.eff_r({"slot": "arma", "raridade": "divino", "r": 5, "evo": 0}) == 5, "effR herdado do SetManager")

	var visto := {"n": 0, "tier": -1}
	bonus_mgr.set_mudou.connect(func(res: Dictionary) -> void:
		visto["n"] = int(visto["n"]) + 1
		visto["tier"] = int(res.get("tier", -1))
	)

	var c_dois: Dictionary = bonus_mgr.calcular(dois)
	check(int(c_dois.get("tier", -1)) == 0, "2 itens: tier 0")
	check(int(c_dois.get("qtd", -1)) == 2, "2 itens: qtd 2")
	check((c_dois.get("bonus", {}) as Dictionary).is_empty(), "2 itens: sem bônus")

	var c_tres: Dictionary = bonus_mgr.calcular(tres)
	var combo_tres: Dictionary = mgr.melhor_combinacao(tres)
	check(int(c_tres.get("tier", 0)) == int(combo_tres.get("quantidade", -1)), "calcular.tier reusa a quantidade do SetManager")
	check(int(c_tres.get("r", -1)) == int(combo_tres.get("raridade", -2)), "calcular.r reusa a raridade do SetManager")
	check(int(c_tres.get("tier", 0)) == 3 and int(c_tres.get("r", 0)) == 5, "3 Divinos: tier 3 r 5")
	check(int(c_tres.get("qtd", 0)) == 3, "3 Divinos: qtd 3")
	var b3: Dictionary = c_tres.get("bonus", {})
	check(is_equal_approx(float(b3.get("atk_pct", 0.0)), 0.05 * 1.5), "Limiar 3 r=5: atk_pct 0.075")
	check(is_equal_approx(float(b3.get("vida", 0.0)), 60.0), "Limiar 3 r=5: vida 60")
	check(str(c_tres.get("origem_bonus", "")).contains("escolhido"), "calcular informa origem escolhida")

	var c_oito: Dictionary = bonus_mgr.calcular(oito)
	check(int(c_oito.get("tier", 0)) == 8 and int(c_oito.get("r", 0)) == 5, "8 Divinos: tier 8 r 5")
	check(int(visto.get("n", 0)) >= 1, "sinal set_mudou dispara quando o set muda")
	check(int(visto.get("tier", -1)) == 8, "set_mudou traz tier 8")
	var stats := {"atk": 100, "def": 50, "vida": 400, "vel": 20, "crit": 0.05, "hp": 400}
	var aplicado: Dictionary = bonus_mgr.aplicar_em_stats(stats, oito)
	check(int(aplicado.get("atk", 0)) == 127, "8 Divinos: atk 100 → 127")
	check(int(aplicado.get("def", 0)) == 59, "8 Divinos: def 50 → 59")
	check(int(aplicado.get("vida", 0)) == 625, "8 Divinos: vida 400 → 625")
	check(int(aplicado.get("vel", 0)) == 32, "8 Divinos: vel 20 → 32")
	check(is_equal_approx(float(aplicado.get("crit", 0.0)), 0.14), "8 Divinos: crit 0.05 → 0.14")
	check(int(stats.get("atk", 0)) == 100, "aplicar_em_stats não altera o dicionário original")

	var stats_dois: Dictionary = bonus_mgr.aplicar_em_stats(stats, dois)
	check(int(stats_dois.get("atk", 0)) == 100 and int(stats_dois.get("vida", 0)) == 400, "Sem limiar, stats ficam iguais")

	var obtido = load("res://scripts/systems/SetBonusManager.gd").obter()
	check(obtido != null, "obter() funciona sem autoload")
	var definido: Node = load("res://scripts/systems/SetBonusDefinido.gd").obter()
	check(definido != null and definido.has_method("calcular_estado"), "SetBonusDefinido da base permanece a fonte de persistência")


func _eq(n: int, raridade: String, r: int, evo: int) -> Dictionary:
	var slots := ["arma", "armadura", "capacete", "botas", "anel", "colar", "pulseira", "luvas"]
	var eq := {}
	for i in n:
		eq[slots[i]] = {"slot": slots[i], "raridade": raridade, "r": r, "evo": evo, "stats": {"atk": 1}}
	return eq


func _finish() -> void:
	print("RESULTADO sets v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
