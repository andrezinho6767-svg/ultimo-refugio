extends SceneTree
# Persistência completa: Loteria, Ranking e Sets (mapa v99).
var passes := 0
var fails := 0
var save: Node
var eco: Node
var restauracoes := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)

func _initialize() -> void:
	create_timer(20.0).timeout.connect(func():
		print("FAIL: timeout")
		quit(1))
	call_deferred("_run")

func _ler() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(save.SAVE_PATH))
	return v if v is Dictionary else {}

func _gravar(texto: String) -> void:
	var f := FileAccess.open(save.SAVE_PATH, FileAccess.WRITE)
	f.store_string(texto)
	f.close()

func _json(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))

func _preparar() -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	eco.reset_economy()
	save.store()

func _run() -> void:
	save = root.get_node("SaveManager")
	eco = root.get_node("EconomyManager")
	eco.set_auto_store(false)
	var rank: Node = load("res://scripts/systems/RankingManager.gd").obter()
	var sets: Node = load("res://scripts/systems/SetManager.gd").obter()
	var lot: Node = load("res://scripts/systems/LoteriaManager.gd").obter()
	await process_frame
	save.sistemas_restaurados.connect(func(): restauracoes += 1)
	_preparar()

	var item := {
		"id": "lot_teste_1", "nome": "Arma de teste", "slot": "arma",
		"raridade": "comum", "plus": 3, "origem": "loteria", "caixa": "comum"
	}
	save.save_data["lot"] = [item.duplicate(true), {"tipo": "materiais", "pedras": 3, "materiais": 1, "caixa": "comum"}]
	save.save_data["eq"] = {
		"arma": {"nome": "Lança", "slot": "arma", "r": 3, "set_id": ""},
		"armadura": {"nome": "Peitoral", "slot": "armadura", "r": 3},
		"botas": {"nome": "Botas", "slot": "botas", "r": 3}
	}
	var agora: int = rank.now_unix()
	rank.set_now_unix(agora)
	var bloco: Dictionary = rank._bloco_vazio()
	bloco["periodos"] = {
		"diario": rank._periodo_id("diario", agora),
		"semanal": rank._periodo_id("semanal", agora),
		"temporada": rank._periodo_id("temporada", agora)
	}
	bloco["caixa_dia"] = {"id": bloco["periodos"]["diario"], "usadas": 1}
	bloco["arena_dia"] = {"id": bloco["periodos"]["diario"], "lutas": 2}
	bloco["tabelas"] = {"poder": [{"id": "rival", "nome": "Rival", "poder": 100, "pontuacao": 100, "jogador": false}]}
	bloco["arvore"] = {"raiz": 2}
	bloco["marcos"] = {"vitorias": [1, 5]}
	bloco["resgates"] = {"diario:teste:posicao": true}
	bloco["vitorias"] = 4
	save.save_data["ranking_v99"] = bloco.duplicate(true)

	save.store()
	var disco := _ler()
	check(disco.has("lot") and disco.has("ranking_v99") and disco.has("sets_ativos"), "Store grava as três chaves")
	check(_json(disco.get("lot")) == _json(save.save_data["lot"]), "lot gravado corretamente")
	check(_json(disco.get("ranking_v99")) == _json(bloco), "ranking_v99 gravado sem perda")
	check(disco.get("sets_ativos", {}).get("quantidade", 0) == 3 and disco.get("sets_ativos", {}).get("produto", 0) == 9, "sets_ativos calcula 3 itens raridade 3")

	var esperado := {
		"lot": _json(disco.get("lot")),
		"ranking_v99": _json(disco.get("ranking_v99")),
		"sets_ativos": _json(disco.get("sets_ativos"))
	}
	save.save_data["lot"] = []
	save.save_data["ranking_v99"] = {}
	sets.deserialize({})
	var antes_disco := FileAccess.get_file_as_string(save.SAVE_PATH)
	save.load_save()
	for k in esperado:
		check(_json(save.save_data[k]) == esperado[k], "Round-trip de " + k)
	check(_json(sets.get_estado_ativo()) == esperado["sets_ativos"], "SetManager restaura o estado")
	check(rank.nivel_no("raiz") == 2, "RankingManager restaura a árvore")
	check(FileAccess.get_file_as_string(save.SAVE_PATH) == antes_disco, "Load não regrava o arquivo")
	check(restauracoes == 1, "Load emite sistemas_restaurados")

	# Save antigo v3 sem as novas chaves.
	_gravar(JSON.stringify({"versao": 3, "nivel": 7, "ouro": 123}))
	save.load_save()
	check(save.save_data["lot"] == [], "Save antigo: lot padrão")
	check(_json(save.save_data["ranking_v99"]) == _json(rank._bloco_vazio()), "Save antigo: ranking padrão")
	check(_json(save.save_data["sets_ativos"]) == _json(sets.estado_padrao()), "Save antigo: sets padrão")
	check(int(save.save_data["nivel"]) == 7, "Save antigo preserva progresso existente")

	_gravar(JSON.stringify({"versao": 3, "eq": {
		"a": {"slot": "arma", "r": 2}, "b": {"slot": "botas", "r": 2}, "c": {"slot": "anel", "r": 2}
	}}))
	save.load_save()
	check(int(save.save_data["sets_ativos"].get("produto", 0)) == 6, "Save antigo recalcula sets dos equipamentos")

	for invalido in [null, 12, "texto", true, [], {}]:
		_gravar(JSON.stringify({"versao": 4, "lot": invalido, "ranking_v99": invalido, "sets_ativos": invalido}))
		save.load_save()
		check(save.save_data["lot"] == [], "lot inválido/vazio: " + str(invalido))
		check(_json(save.save_data["ranking_v99"]) == _json(rank._bloco_vazio()), "ranking inválido/vazio: " + str(invalido))
		check(_json(save.save_data["sets_ativos"]) == _json(sets.estado_padrao()), "sets inválidos/vazios: " + str(invalido))

	_gravar(JSON.stringify({
		"versao": 4,
		"lot": [null, 3, "x", item, {"id": [], "plus": {}}],
		"ranking_v99": {
			"tabelas": {"poder": [null, 4, {"id": "a", "poder": [], "jogador": {}, "pontuacao": 10}], "arena": "x"},
			"arvore": {"raiz": {}, "outro": 3},
			"marcos": {"vitorias": 5},
			"resgates": {"a": []},
			"periodos": {"diario": null},
			"caixa_dia": null,
			"arena_dia": [],
			"historico_periodos": "x",
			"pb_visto": [],
			"poder_visto": null,
			"liga_vista": 2
		},
		"sets_ativos": {"quantidade": [], "raridade": "x", "combinacao": 7, "sets": [1, {"set_id": []}]}
	}))
	save.load_save()
	check(save.save_data["lot"].size() == 2, "Remove somente entradas inválidas de lot")
	check(save.save_data["ranking_v99"]["tabelas"]["poder"].size() == 1, "Preserva entrada válida de ranking")
	check(rank.nivel_no("outro") == 3 and rank.nivel_no("raiz") == 0, "Normaliza árvore inválida")
	rank.sincronizar()
	check(rank.get_ranking("poder") is Array, "Ranking continua utilizável após dados inválidos")
	save.store()
	save.load_save()
	check(save.save_data["lot"].size() == 2, "Dados normalizados persistem")

	# Equipamentos malformados para o cálculo de sets.
	save.save_data["eq"] = {
		"a": {"slot": "arma", "r": [], "evo": {}, "set_id": 4},
		"b": {"slot": null},
		"c": 5
	}
	check(sets.serialize(save) is Dictionary, "Sets tolera equipamentos inválidos")

	# Recuperação de arquivo corrompido pelo backup.
	save.save_data["eq"] = {}
	save.save_data["lot"] = [item.duplicate(true)]
	save.store()
	save.store()
	_gravar("{invalido")
	save.load_save()
	check(save.recovered_from_backup and save.save_data["lot"].size() == 1, "Backup recupera os blocos persistentes")

	# Ausência de arquivo limpa o estado anterior.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.SAVE_PATH))
	save.load_save()
	check(save.save_data["lot"] == [] and _json(sets.get_estado_ativo()) == _json(sets.estado_padrao()), "Sem arquivo restaura padrões")

	# SaveManager independente não deve alterar o autoload.
	var outro: Node = load("res://scripts/core/SaveManager.gd").new()
	outro.save_data["lot"] = [item.duplicate(true)]
	outro.save_data["ranking_v99"] = {"vitorias": 8}
	outro.store()
	check(_ler()["ranking_v99"]["vitorias"] == 8, "SaveManager independente serializa seus próprios dados")
	check(save.save_data["lot"] == [], "SaveManager independente preserva o autoload")
	outro.free()

	_preparar()
	rank.clear_now_override()
	await process_frame

	# A loteria usa a economia real e persiste o resultado.
	var inicial_c: int = eco.get_balance("cristais")
	if inicial_c > 0:
		eco.spend("cristais", inicial_c, "teste")
	var sem_saldo: Dictionary = lot.girar("comum")
	check(not bool(sem_saldo.get("ok", true)) and save.save_data["lot"].is_empty(), "Loteria recusa giro sem cristais")
	eco.add("cristais", 10000, "teste")
	var giros_ok := 0
	for caixa in ["comum", "rara", "epica", "lendaria"]:
		var antes_c: int = eco.get_balance("cristais")
		var antes_o: int = eco.get_balance("ouro")
		var antes_lot: int = save.save_data["lot"].size()
		var res: Dictionary = lot.girar(caixa)
		var preco: int = lot.preco(caixa)
		var depois_c: int = eco.get_balance("cristais")
		var ok := bool(res.get("ok", false))
		if res.get("tipo", "") == "jackpot":
			ok = ok and depois_c == antes_c - preco + preco * 20 and eco.get_balance("ouro") == antes_o + preco * 500
		else:
			ok = ok and depois_c == antes_c - preco and save.save_data["lot"].size() == antes_lot + 1
		if ok:
			giros_ok += 1
	check(giros_ok == 4, "Quatro caixas cobram e entregam prêmios")
	var lot_antes: Variant = _json(save.save_data["lot"])
	save.load_save()
	check(_json(save.save_data["lot"]) == lot_antes, "Prêmios da loteria sobrevivem ao recarregamento")

	var jack: Dictionary = lot._aplicar_jackpot(50)
	check(bool(jack.get("ok", false)) and int(_ler().get("cristais", -1)) == eco.get_balance("cristais"), "Jackpot grava o novo saldo")

	save.reset_progress()
	check(save.save_data["lot"] == [] and int(save.save_data["ranking_v99"].get("vitorias", -1)) == 0, "Reset limpa persistência da Loteria e do Ranking")
	check(_json(sets.get_estado_ativo()) == _json(sets.estado_padrao()), "Reset limpa estado dos sets")

	print("RESULTADO PERSISTENCIA COMPLETA: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
