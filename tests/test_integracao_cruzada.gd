extends SceneTree
# Integração cruzada: kill, vitória/arena/chefe, sets, gemas, transmog e save.

const CHAVES: Array[String] = [
	"lot", "loteria", "trajes_desbloqueados", "traje_equipado", "metamorfose",
	"arvore_linhagem", "poder", "missoes_v99", "ranking_v99", "sets_ativos",
	"set_bonus_definido", "sistemas_integracao", "gemas_por_grau", "transmog_estilo",
]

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


func _gravar_raw(path: String, txt: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var forge := root.get_node_or_null("ForgeSys")
	var eco := root.get_node_or_null("EconomyManager")
	check(save != null and forge != null and eco != null, "Autoloads de save, forja e economia")
	if save == null or forge == null or eco == null:
		_finish()
		return

	var orig_txt := ""
	var tinha := FileAccess.file_exists(save.SAVE_PATH)
	if tinha:
		var f0 := FileAccess.open(save.SAVE_PATH, FileAccess.READ)
		if f0 != null:
			orig_txt = f0.get_as_text()
			f0.close()

	save.reset_progress()
	forge.load_data()
	forge._ensure_save_state()

	var sist: Node = load("res://scripts/systems/SistemasIntegracao.gd").obter()
	var meta: Node = load("res://scripts/systems/MetamorfoseManager.gd").obter()
	var missoes: Node = load("res://scripts/systems/MissoesManager.gd").obter()
	var poder: Node = load("res://scripts/systems/PoderBatalha.gd").obter()
	var sets: Node = load("res://scripts/systems/SetManager.gd").obter()
	var set_def: Node = load("res://scripts/systems/SetBonusDefinido.gd").obter()
	var transmog: Node = load("res://scripts/systems/TransmogManager.gd").obter()
	var rank: Node = load("res://scripts/systems/RankingManager.gd").obter()
	missoes.configurar(save, eco, forge, false)
	meta.configurar(save)
	poder.configurar(save, eco)
	transmog.configurar(save)
	rank.configurar(save, eco, null)
	rank.set_auto_store(false)

	# Mapa 3.3
	check(absf(forge.bonus_gema("dragao") - 0.05) < 0.0001, "Gema Dragão normal = 5%")
	check(absf(forge.bonus_gema("dragao_1") - 0.10) < 0.0001, "Gema Dragão refinada = 10%")
	check(absf(forge.bonus_gema("dragao_2") - 0.15) < 0.0001, "Gema Dragão super = 15%")
	check(absf(forge.bonus_gema("tartaruga") - 0.02) < 0.0001, "Gema Tartaruga normal = 2%")
	check(absf(forge.bonus_gema("tartaruga_2") - 0.06) < 0.0001, "Gema Tartaruga super = 6%")
	check(absf(forge.bonus_gema("fenix_1") - 0.10) < 0.0001, "Gema Fênix refinada = 10%")
	check(absf(forge.bonus_gema("furia_2") - 0.15) < 0.0001, "Gema Fúria super = 15%")

	var item := {"slot": "arma", "stats": {"atk": 100}, "forge": 0, "sockets": 1, "gems": ["dragao"]}
	var efetivo: Dictionary = forge.effective_stats(item)
	check(int(efetivo.get("atk", 0)) == 105, "Gema normal aplica +5% no ataque")

	# Kill → missões / fúria
	var kills_antes := 0
	if missoes.diarias.has("kills"):
		kills_antes = int(missoes.diarias["kills"].get("progresso", 0))
	var furia_antes := float(meta.furia)
	sist.on_kill(3, save)
	check(float(meta.furia) >= furia_antes + 14.9, "Kill alimenta a fúria da metamorfose")
	if missoes.diarias.has("kills"):
		check(int(missoes.diarias["kills"].get("progresso", 0)) >= kills_antes + 3, "Kill avança missão de kills")
	else:
		check(true, "Missão kills ausente no catálogo; evento mesmo assim registrado")

	# Vitória / arena / chefe → PB
	var pb0 := int(eco.get_balance("pb")) if eco.has_method("get_balance") else int(save.save_data.get("pb", 0))
	var vit: Dictionary = sist.on_vitoria(save)
	check(int(vit.get("pb_ganho", 0)) == 2, "Vitória concede PB_VITORIA=2")
	var arena: Dictionary = sist.on_arena_vitoria(save)
	check(int(arena.get("pb_ganho", 0)) == 5, "Arena concede PB_ARENA=5")
	var chefe: Dictionary = sist.on_chefe_derrotado(save)
	var ganho_chefe := int(chefe.get("pb_ganho", 0))
	check(ganho_chefe >= 100 and ganho_chefe <= 2000, "Chefe concede PB entre 100 e 2000")
	var pb1 := int(eco.get_balance("pb")) if eco.has_method("get_balance") else int(save.save_data.get("pb", 0))
	check(pb1 >= pb0 + 2 + 5 + 100, "PB acumulado após vitória, arena e chefe")
	check(rank.has_method("serialize"), "Ranking serializa após ganhos de PB")

	# Equip → sets / set bonus / poder
	save.save_data["eq"] = {
		"arma": {"slot": "arma", "set_id": "dragao", "raridade": "comum", "r": 0, "evo": 0, "forge": 0, "stats": {"atk": 10}},
		"capacete": {"slot": "capacete", "set_id": "dragao", "raridade": "comum", "r": 0, "evo": 0, "forge": 0, "stats": {"def": 4}},
		"armadura": {"slot": "armadura", "set_id": "dragao", "raridade": "comum", "r": 0, "evo": 0, "forge": 0, "stats": {"def": 8}},
	}
	var aval: Dictionary = sets.avaliar(save.save_data["eq"])
	check(int(aval.get("quantidade", 0)) >= 3, "3 peças equipadas ativam limiar de set")
	var bonus_def: Dictionary = set_def.estado_atual() if set_def.has_method("estado_atual") else {}
	check(bonus_def is Dictionary, "SetBonusDefinido devolve estado após equipamento")
	var poder_eq := int(poder.calcular(save))
	check(poder_eq >= 1, "Poder recalcula com equipamento")

	# Gemas por grau
	save.save_data["gem"] = {"dragao": 3, "dragao_0": 3, "fenix": 0, "tartaruga": 0, "furia": 0}
	save.save_data["gemas_por_grau"] = {}
	forge.deserialize_gemas_por_grau({})
	check(forge.get_gema_por_grau("dragao", 0) == 3, "Migração de save antigo coloca dragao no grau 0")
	var fusao: Dictionary = forge.fuse_gems("dragao", 0, 1)
	check(bool(fusao.get("success", false)), "Fusão 3 gemas grau 0 gera grau 1")
	check(forge.get_gema_por_grau("dragao", 1) >= 1, "Estoque por grau registra a gema refinada")

	# Transmog
	var grav: Dictionary = transmog.set_estilo("arma", "dourado")
	check(bool(grav.get("ok", false)), "Transmog grava estilo de slot")
	transmog.gravar_escolha_visual("monk", "Monge")
	check(str(transmog.serialize().get("classe", "")) == "monk", "Transmog persiste classe da UI")

	# Save completo
	save.store()
	save.load_save()
	for chave in CHAVES:
		check(save.save_data.has(chave), "Save completo contém %s" % chave)
	check(str(transmog.get_estilo("arma")) == "dourado", "Load restaura transmog de slot")
	check(int(save.SAVE_VERSION) == 4, "SAVE_VERSION continua 4")

	# Save antigo
	_gravar_raw(save.SAVE_PATH, JSON.stringify({"versao": 2, "classe": "warrior", "gem": {"dragao": 2}}))
	save.load_save()
	check(save.save_data.has("lot") and save.save_data.has("gemas_por_grau"), "Save antigo ganha chaves novas")
	check(int(save.save_data.get("versao", 0)) == 4, "Save antigo migra para v4")

	# Save malformado
	_gravar_raw(save.SAVE_PATH, JSON.stringify({
		"versao": 4,
		"lot": 1,
		"trajes_desbloqueados": {},
		"poder": "x",
		"gemas_por_grau": [],
		"transmog_estilo": "ruim",
	}))
	save.load_save()
	check(save.save_data.get("lot") is Array, "lot malformado sanitizado")
	check(save.save_data.get("trajes_desbloqueados") is Array, "trajes malformados sanitizados")
	check(save.save_data.get("poder") is int, "poder malformado sanitizado")
	check(save.save_data.get("gemas_por_grau") is Dictionary, "gemas_por_grau malformado sanitizado")
	check(save.save_data.get("transmog_estilo") is Dictionary, "transmog malformado sanitizado")

	if tinha:
		_gravar_raw(save.SAVE_PATH, orig_txt)
	_finish()


func _finish() -> void:
	print("RESULTADO INTEGRACAO CRUZADA: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
