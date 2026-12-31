extends SceneTree
# Integração dos sistemas v99 no SaveManager.

var passes := 0
var fails := 0
var _sinal_count := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _on_sistemas_restaurados() -> void:
	_sinal_count += 1


func _initialize() -> void:
	call_deferred("_run")


func _ler_disco(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var j := JSON.new()
	var ok := j.parse(f.get_as_text()) == OK
	f.close()
	return j.data if ok and j.data is Dictionary else {}


func _gravar_raw(path: String, txt: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var eco := root.get_node_or_null("EconomyManager")
	check(save != null and eco != null, "SaveManager e EconomyManager presentes")
	if save == null or eco == null:
		_finish()
		return

	var lot: Node = load("res://scripts/systems/LoteriaManager.gd").obter()
	var trajes: Node = load("res://scripts/systems/TrajesManager.gd").obter()
	var meta: Node = load("res://scripts/systems/MetamorfoseManager.gd").obter()
	var missoes: Node = load("res://scripts/systems/MissoesManager.gd").obter()
	var arvore: Node = load("res://scripts/systems/ArvoreLinhagem.gd").obter()
	var poder: Node = load("res://scripts/systems/PoderBatalha.gd").obter()
	var rank: Node = load("res://scripts/systems/RankingManager.gd").obter()
	var sets: Node = load("res://scripts/systems/SetManager.gd").obter()
	var set_def: Node = load("res://scripts/systems/SetBonusDefinido.gd").obter()
	var sist_int: Node = load("res://scripts/systems/SistemasIntegracao.gd").obter()

	var orig_save_txt := ""
	var tinha_save := FileAccess.file_exists(save.SAVE_PATH)
	if tinha_save:
		var f0 := FileAccess.open(save.SAVE_PATH, FileAccess.READ)
		if f0 != null:
			orig_save_txt = f0.get_as_text()
			f0.close()

	save.sistemas_restaurados.connect(_on_sistemas_restaurados)

	save.save_data = save.DEFAULTS.duplicate(true)
	save.save_data["classe"] = "warrior"
	meta.configurar(save)
	meta.reset_estado()
	check(absf(meta.calcular_cura(1000.0) - 300.0) < 0.01, "Metamorfose cura 30% da vida máxima")
	var formas_esp := [
		[0, "Espírito do Tigre", "#ffa53b", 1.5, 1.15],
		[1, "Dragão Celestial", "#7ff3ff", 2.0, 1.25],
		[2, "Fênix Ancestral", "#ffe066", 2.5, 1.35],
		[3, "Divindade Primordial", "#ff4df0", 3.2, 1.5],
	]
	for fe in formas_esp:
		meta.reset_estado()
		save.save_data["eq"] = {"arma": {"slot": "arma", "classe": "warrior", "evo": int(fe[0])}}
		meta.adicionar_furia(100.0)
		var res_m: Dictionary = meta.ativar(save)
		var fm: Dictionary = res_m.get("forma", {})
		var ok_fm := (
			bool(res_m.get("ok", false))
			and str(fm.get("nome", "")) == str(fe[1])
			and str(fm.get("cor", "")) == str(fe[2])
			and absf(meta.mult_dano() - float(fe[3])) < 0.001
			and absf(meta.mult_vel() - float(fe[4])) < 0.001
		)
		check(ok_fm, "Metamorfose evo %d == %s" % [int(fe[0]), str(fe[1])])
	meta.reset_estado()
	save.save_data["eq"] = {"arma": {"slot": "arma", "classe": "archer", "evo": 3}}
	meta.adicionar_furia(100.0)
	var r_outra: Dictionary = meta.ativar(save)
	check(str(r_outra.get("forma", {}).get("nome", "")) == "Espírito do Tigre", "Metamorfose ignora evo de arma de outra classe")
	meta.tick(9.5)
	check(meta.ativa, "Metamorfose ainda ativa aos 9.5s")
	meta.tick(0.6)
	check(not meta.ativa and absf(meta.mult_dano() - 1.0) < 0.001, "Metamorfose encerra após 10s")

	set_def.configurar(save)
	sist_int.configurar(save, eco)
	set_def.reset_estado()
	sist_int.reset_estado()
	var eq_misto := {
		"arma": {"r": 5, "evo": 1},
		"armadura": {"r": 5, "evo": 1},
		"botas": {"r": 5, "evo": 1},
		"anel": {"r": 3, "evo": 0},
		"colar": {"r": 3, "evo": 0},
	}
	var res_sd: Dictionary = set_def.calcular_estado(eq_misto, save)
	check(bool(res_sd.get("ativo", false)) and int(res_sd.get("tier", 0)) == 3 and int(res_sd.get("raridade", 0)) == 6 and int(res_sd.get("produto", 0)) == 18, "SetBonusDefinido escolhe maior produto 3x6=18")

	meta.reset_estado()
	missoes.configurar(save, eco, root.get_node_or_null("ForgeSys"), false)
	missoes.reset_estado()
	var pb_si0: int = eco.get_balance("pb")
	sist_int.on_kill(4, save)
	check(absf(meta.furia - 20.0) < 0.01, "SistemasIntegracao.on_kill alimenta Metamorfose")
	sist_int.on_vitoria(save)
	sist_int.on_arena_vitoria(save)
	check(eco.get_balance("pb") == pb_si0 + 7, "on_vitoria (+2 PB) + on_arena_vitoria (+5 PB) == +7 PB")
	var res_chefe: Dictionary = sist_int.on_chefe_derrotado(save)
	check(int(res_chefe.get("pb_ganho", 0)) >= 100 and int(res_chefe.get("pb_ganho", 0)) <= 2000, "on_chefe_derrotado credita PB na faixa 100..2000")

	save.save_data = save.DEFAULTS.duplicate(true)
	save.save_data["classe"] = "monk"
	save.save_data["nivel"] = 20
	save.save_data["eq"] = {
		"arma": {"id": "arma-monk-5", "slot": "arma", "classe": "monk", "r": 5, "evo": 2, "plus": 12},
		"armadura": {"id": "armadura-x-5", "slot": "armadura", "r": 5, "evo": 1, "plus": 10},
		"botas": {"id": "botas-x-5", "slot": "botas", "r": 5, "evo": 1, "plus": 9},
	}
	eco.reload_from_save()
	eco.add("cristais", 2000, "int_test")
	eco.add("pb", 500, "int_test")

	lot.configurar(save, eco)
	lot.reset_estado()
	lot.set_seed(999)
	lot.girar("comum")
	lot.girar("lendaria")

	trajes.configurar(save, eco)
	trajes.reset_estado()
	trajes.comprar("jade")
	trajes.comprar("celeste")
	trajes.equipar("celeste")

	meta.reset_estado()
	meta.adicionar_furia(75.0)

	arvore.configurar(save, eco)
	arvore.reset_estado()
	arvore.upar("raiz")
	arvore.upar("raiz")
	arvore.upar("forca")

	missoes.reset_estado()
	missoes.registrar_evento("kills", 55)

	rank.configurar(save, eco, null)
	rank.set_auto_store(false)
	rank.deserialize({"versao": 1, "vitorias": 12})
	sets.serialize(save)
	var poder_antes: int = poder.serialize(save)
	save.store()

	var disco := _ler_disco(save.SAVE_PATH)
	for chave in ["lot", "loteria", "trajes_desbloqueados", "traje_equipado", "metamorfose", "arvore_linhagem", "poder", "missoes_v99", "ranking_v99", "sets_ativos", "set_bonus_definido", "sistemas_integracao"]:
		check(disco.has(chave), "Save em disco contém chave: " + chave)

	var lot_antes_sz: int = save.save_data["lot"].size()
	lot.set_auto_store(false)
	lot.reset_estado()
	lot.set_auto_store(true)
	trajes.reset_estado()
	meta.reset_estado()
	arvore.reset_estado()
	missoes.reset_estado()
	poder.reset_estado()
	var sinais_antes := _sinal_count

	save.load_save()
	check(_sinal_count == sinais_antes + 1, "load_save emite sistemas_restaurados")
	check(save.save_data["classe"] == "monk", "Classe monk preservada")
	check(save.save_data["lot"].size() == lot_antes_sz and lot_antes_sz >= 1, "Round-trip preserva save.lot")
	check(trajes.desbloqueados() == ["jade", "celeste"] and trajes.equipado() == "celeste", "Round-trip preserva trajes")
	check(absf(meta.furia - 75.0) < 0.01, "Round-trip preserva furia da Metamorfose")
	check(arvore.nivel("raiz") == 2 and arvore.nivel("forca") == 1, "Round-trip preserva arvore_linhagem")
	check(int(save.save_data["poder"]) == poder_antes and poder.poder_atual() == poder_antes, "Round-trip preserva save.poder")
	check(int(missoes.diarias.get("kills", {}).get("progresso", 0)) == 55, "Round-trip preserva missoes_v99")
	check(int(save.save_data["ranking_v99"].get("vitorias", 0)) == 12, "Round-trip preserva ranking_v99")
	check(int(save.save_data.get("sets_ativos", {}).get("quantidade", 0)) == 3, "Round-trip preserva sets_ativos")
	check(int(save.save_data.get("set_bonus_definido", {}).get("tier", 0)) == 3, "Round-trip preserva set_bonus_definido")
	check(int(save.save_data.get("sistemas_integracao", {}).get("eventos", {}).get("kills", 0)) == 4, "Round-trip preserva sistemas_integracao")

	var save_antigo := {
		"versao": 3,
		"nome": "Veterano",
		"classe": "warrior",
		"nivel": 15,
		"ouro": 900,
		"cristais": 80,
		"eq": {
			"arma": {"slot": "arma", "r": 3, "plus": 5},
			"armadura": {"slot": "armadura", "r": 3, "plus": 5},
			"botas": {"slot": "botas", "r": 3, "plus": 5},
		},
	}
	_gravar_raw(save.SAVE_PATH, JSON.stringify(save_antigo))
	var mtime_antes := FileAccess.get_modified_time(save.SAVE_PATH)
	save.load_save()
	check(FileAccess.get_modified_time(save.SAVE_PATH) == mtime_antes, "load_save não grava em disco")
	check(save.save_data["lot"] == [], "Save antigo recebe lot padrão []")
	check(trajes.desbloqueados().is_empty() and trajes.equipado() == "", "Save antigo recebe trajes vazios")
	check(arvore.niveis().is_empty(), "Save antigo recebe arvore_linhagem vazia")
	check(int(save.save_data["poder"]) > 1, "Save antigo recalcula save.poder automaticamente")
	check(save.save_data["missoes_v99"] is Dictionary and not (save.save_data["missoes_v99"] as Dictionary).is_empty(), "Save antigo inicializa missoes_v99")
	check(absf(meta.furia) < 0.01 and not meta.ativa, "Save antigo inicializa metamorfose padrão")

	var corrompido_blocos := {
		"versao": 4,
		"lot": "errado",
		"loteria": 123,
		"trajes_desbloqueados": {"nope": true},
		"traje_equipado": 999,
		"metamorfose": ["x"],
		"arvore_linhagem": "bad",
		"poder": "NaN",
		"missoes_v99": 42,
		"ranking_v99": false,
		"sets_ativos": [],
		"set_bonus_definido": "x",
		"sistemas_integracao": 7,
	}
	_gravar_raw(save.SAVE_PATH, JSON.stringify(corrompido_blocos))
	save.load_save()
	check(save.save_data["lot"] == [], "lot malformado cai para []")
	check(trajes.desbloqueados().is_empty(), "trajes_desbloqueados malformado cai para []")
	check(arvore.niveis().is_empty(), "arvore_linhagem malformado cai para {}")
	check(int(save.save_data["poder"]) >= 1, "poder malformado recalcula >= 1")
	check(save.save_data["missoes_v99"] is Dictionary, "missoes_v99 malformado cai para estado válido")

	save.reset_progress()
	check(save.save_data["lot"] == [], "reset_progress limpa lot")
	check(trajes.desbloqueados().is_empty() and trajes.equipado() == "", "reset_progress limpa trajes")
	check(arvore.niveis().is_empty(), "reset_progress limpa arvore_linhagem")
	check(absf(meta.furia) < 0.01 and not meta.ativa, "reset_progress limpa metamorfose")
	check(int(missoes.diarias.get("kills", {}).get("progresso", -1)) == 0, "reset_progress limpa missoes_v99")

	if tinha_save:
		_gravar_raw(save.SAVE_PATH, orig_save_txt)
		save.load_save()
	elif FileAccess.file_exists(save.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save.SAVE_PATH))

	_finish()


func _finish() -> void:
	print("RESULTADO INTEGRACAO COMPLETA: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
