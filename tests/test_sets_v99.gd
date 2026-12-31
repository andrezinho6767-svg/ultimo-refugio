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
	_finish()


func _eq(n: int, raridade: String, r: int, evo: int) -> Dictionary:
	var slots := ["arma", "armadura", "capacete", "botas", "anel", "colar", "pulseira", "luvas"]
	var eq := {}
	for i in n:
		eq[slots[i]] = {"slot": slots[i], "raridade": raridade, "r": r, "evo": evo, "stats": {"atk": 1}}
	return eq


func _finish() -> void:
	print("RESULTADO sets v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
