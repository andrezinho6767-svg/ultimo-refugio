extends SceneTree
# Suíte do sub-bloco 5A: soquete 3.3, trocas, energia, modos, monge, missões do mapa.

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
	var eco := root.get_node_or_null("EconomyManager")
	var daily := root.get_node_or_null("DailyMissions")
	check(save != null and forge != null and eco != null and daily != null, "Autoloads da triagem presentes")
	if save == null or forge == null or eco == null or daily == null:
		_finish()
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eco.set_auto_store(false)
	eco.reload_config()
	eco.reset_economy()

	_test_soquete(save, forge)
	_test_trocas(save, eco)
	_test_energia(save, eco)
	_test_modos(save)
	_test_monge()
	_test_missoes(daily, save)
	_test_equipamento()
	_test_combate()

	save.save_data = orig
	save.store()
	eco.set_auto_store(true)
	eco.reload_from_save()
	_finish()


func _test_soquete(save: Node, forge: Node) -> void:
	save.save_data["inv"] = [forge.make_item("Lâmina", "arma", {"atk": 10}, "comum")]
	save.save_data.mat["perola"] = 1
	save.save_data.mat["broca"] = 2
	forge._ensure_save_state()
	var s1: Dictionary = forge.open_socket(0)
	check(bool(s1.get("success", false)) and int(save.save_data.inv[0].get("sockets", 0)) == 1, "1º soquete abre com Pérola a 100%")
	check(int(save.save_data.mat.get("perola", -1)) == 0, "1º soquete gasta 1 Pérola")
	forge.set_socket_chance_forcada(0.9)
	var falha: Dictionary = forge.open_socket(0)
	forge.clear_socket_chance_forcada()
	check(not bool(falha.get("success", true)) and int(save.save_data.inv[0].get("sockets", 0)) == 1, "2º soquete pode falhar e o item não sobe")
	check(int(save.save_data.mat.get("broca", -1)) == 1, "Broca é gasta mesmo quando o 2º soquete falha")
	forge.set_socket_chance_forcada(0.0)
	var s2: Dictionary = forge.open_socket(0)
	forge.clear_socket_chance_forcada()
	check(bool(s2.get("success", false)) and int(save.save_data.inv[0].get("sockets", 0)) == 2, "2º soquete abre quando a Broca passa")


func _test_trocas(save: Node, eco: Node) -> void:
	check(eco.currency_ids().has("energia"), "Catálogo da Economia contém a moeda energia")
	check(int(eco.data.get("trocas_fragmento", {}).get("FRAG_PEDRA", 0)) == 5, "FRAG_PEDRA = 5")
	check(int(eco.data.get("trocas_fragmento", {}).get("FRAG_PEROLA", 0)) == 40, "FRAG_PEROLA = 40")
	save.save_data["inv"] = [{"nome": "Item Guardado", "slot": "arma", "stats": {"atk": 1}}]
	save.save_data.mat["frag"] = 45
	save.save_data.mat["pedra"] = 2
	save.save_data.mat["perola"] = 0
	eco.reload_from_save()
	var t1: Dictionary = eco.trocar_fragmentos("pedra", 1)
	check(bool(t1.get("ok", false)) and int(save.save_data.mat.get("pedra", 0)) == 3, "5 fragmentos viram 1 Pedra +1")
	check(int(save.save_data.mat.get("frag", 0)) == 40, "Troca de pedra gasta 5 fragmentos")
	var t2: Dictionary = eco.trocar_fragmentos("perola", 1)
	check(bool(t2.get("ok", false)) and int(save.save_data.mat.get("perola", 0)) == 1, "40 fragmentos viram 1 Pérola")
	var inv_antes := (save.save_data.get("inv", []) as Array).size()
	var pedra_antes := int(save.save_data.mat.get("pedra", 0))
	eco.reset_economy()
	check((save.save_data.get("inv", []) as Array).size() == inv_antes, "reset_economy não zera o inventário")
	check(int(save.save_data.mat.get("pedra", 0)) == pedra_antes, "reset_economy não zera Pedra +1 da mochila de materiais")


func _test_energia(save: Node, eco: Node) -> void:
	var energia: Node = load("res://scripts/systems/EnergiaCampanha.gd").obter()
	check(energia != null, "EnergiaCampanha disponível")
	if energia == null:
		return
	energia.set_now_unix(1_000_000)
	save.save_data["energia"] = 4
	save.save_data["energia_ts"] = 1_000_000
	eco.reload_from_save()
	check(energia.custo_modo("campanha") == 10 and energia.custo_modo("arena") == 10, "Custo de entrada é 10 (ENERGIA_BASE e CUSTO_ARENA)")
	check(energia.custo_pulo("torre") == 5, "Pulo gasta metade da energia")
	energia.set_now_unix(1_000_000 + 180)
	check(energia.regenerar() == 7, "Regeneração de 1 energia por minuto")
	save.save_data["energia"] = 20
	eco.reload_from_save()
	var gasto: Dictionary = energia.gastar_entrada("campanha")
	check(bool(gasto.get("ok", false)) and int(save.save_data.get("energia", 0)) == 10, "Entrar na campanha gasta 10")
	var volta: Dictionary = energia.devolver_vitoria("campanha", 10)
	check(int(volta.get("devolvido", 0)) == 10 and int(save.save_data.get("energia", 0)) == 20, "Vitória fora da arena devolve a energia")
	save.save_data["energia"] = 20
	energia.gastar_entrada("arena")
	var arena: Dictionary = energia.devolver_vitoria("arena", 10)
	check(int(arena.get("devolvido", -1)) == 0 and int(save.save_data.get("energia", 0)) == 10, "Vitória na arena não devolve energia")


func _test_modos(save: Node) -> void:
	var modos: Node = load("res://scripts/systems/ModeManager.gd").obter()
	check(modos != null and modos.has_method("hp_torre"), "ModeManager disponível")
	if modos == null:
		return
	check(modos.hp_torre(1) == 11150, "HP da Torre no andar 1 segue a fórmula da seção 5.3")
	check(modos.dano_torre(1) == 9, "Dano da Torre no andar 1")
	check(modos.tiros_torre(1) == 6, "Tiros da Torre no andar 1")
	check(modos.patente_torre(10) == "Guarda", "Patente do andar 10 é Guarda")
	check(modos.fraqueza_chefe(5) == "monk", "Fraqueza do 6º chefe clássico é monk")
	save.save_data["energia"] = 30
	save.save_data["energia_ts"] = int(Time.get_unix_time_from_system())
	var entra: Dictionary = modos.entrar("campanha", 1)
	check(bool(entra.get("ok", false)), "ModeManager entra na campanha gastando energia")
	var fim: Dictionary = modos.concluir(true)
	check(bool(fim.get("ok", false)) and int(fim.get("devolvido", 0)) == 10, "Vitória da campanha devolve a energia")


func _test_monge() -> void:
	var ficha: Dictionary = ClasseMonge.ficha()
	check(str(ficha.get("arma", "")) == "Bastão" and is_equal_approx(float(ficha.get("ganho", 0)), 1.25), "Monge usa Bastão e ganho 1.25")
	check(is_equal_approx(float(ficha.get("dano", 0)), 1.2) and int(ficha.get("alcance", 0)) == 230, "Monge tem dano 1.2 e alcance 230")
	var skills: Dictionary = ClasseMonge.habilidades()
	check(str(skills.get("ofensiva", {}).get("nome", "")) == "Palma do Vazio", "Ofensiva do Monge é Palma do Vazio")
	check(str(skills.get("passiva", {}).get("nome", "")) == "Corpo Iluminado", "Passiva do Monge é Corpo Iluminado")
	check(ClasseMonge.kit_inicial().size() == 5 and str(ClasseMonge.kit_inicial()[4].get("slot", "")) == "pulseira", "Kit do Monge inclui pulseira")
	var stats: Dictionary = ItemStats.calcular({"stats_base": {"atk": 3}, "forge": 1, "evo": 0})
	check(int(stats.get("atk", 0)) == 5, "Fórmula 2.3: atk 3 com +1 vira 5")


func _test_missoes(daily: Node, save: Node) -> void:
	check(daily.has_method("ids_mapa") and daily.ids_mapa().has("kills") and daily.ids_mapa().has("arena"), "DailyMissions aceita os IDs do mapa")
	check(daily.has_method("resgatar_extra") and daily.has_method("resgatar_escudo") and daily.has_method("resgatar_cronica") and daily.has_method("resgatar_marco"), "DailyMissions expõe resgate de extras, escudos, crônicas e marcos")
	daily.reportar_mapa("kills", 100)
	var mapa: Dictionary = save.save_data.get("missoes_mapa", {})
	check(bool(mapa.get("kills", {}).get("concluida", false)), "100 kills concluem a diária kills do mapa")
	var sys: Node = load("res://scripts/systems/MissoesManager.gd").obter()
	check(sys != null and sys.has_method("resgatar"), "MissoesManager continua com resgatar")
	if sys == null:
		return
	sys.registrar_evento("kills", 500)
	var extra: Dictionary = daily.resgatar_extra("kills500")
	check(extra is Dictionary, "Resgate do extra kills500 responde sem erro de script")
	var esc: Dictionary = daily.resgatar_escudo("kills")
	check(esc is Dictionary, "Resgate de escudo responde sem erro de script")
	var cron: Dictionary = daily.resgatar_cronica("cronica_1")
	check(cron is Dictionary, "Resgate de crônica responde sem erro de script")
	var marco: Dictionary = daily.resgatar_marco("vitorias", 0)
	check(marco is Dictionary, "Resgate de marco responde sem erro de script")


func _test_equipamento() -> void:
	var slots: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/slots.json"))
	check(slots is Dictionary and slots.has("orbe") and slots.has("tomo") and slots.has("totem"), "Slots de arena orbe, tomo e totem existem")
	var classes: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/classes.json"))
	check(classes is Dictionary and classes.has("monk"), "data/classes.json inclui monk")


func _test_combate() -> void:
	check(is_equal_approx(CombatRegrasV99.bonus_fraqueza("monk", 5), 1.75), "Monge causa 1.75 contra o chefe de fraqueza monk")
	check(CombatRegrasV99.vida_chefe_classico(0) == (900 + 6000) * 30, "Vida do Ogro de Pedra usa CHEFE_VIDA_MULT 30")
	check(is_equal_approx(CombatRegrasV99.imunidade_critico(0), 0.3), "Imunidade crítica base 0.3")


func _finish() -> void:
	print("RESULTADO TRIAGEM 5A: %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
