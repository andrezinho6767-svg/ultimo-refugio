extends SceneTree
# Suíte das habilidades v99 — pontos, níveis, uso, CD, efeitos, passivas,
# metamorfose e roundtrip de persistência.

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
	check(FileAccess.file_exists("res://data/habilidades.json"), "data/habilidades.json existe")
	if save == null:
		_finish()
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()

	var hab: HabilidadesManager = load("res://scripts/systems/HabilidadesManager.gd").new()
	root.add_child(hab)
	hab.configurar(save, false)
	hab.set_usar_pool_externo(false)
	hab.load_data()
	hab.carregar()
	hab.set_classe("warrior")
	hab.set_energia(200.0, 200.0)

	_test_catalogo(hab)
	_test_pontos(hab)
	_test_upar_reset(hab)
	_test_uso_cd(hab)
	_test_efeitos(hab)
	_test_passivas(hab)
	_test_metamorfose(hab)
	_test_nivel_xp(hab)
	_test_persistencia(hab, save)
	_test_adaptadores(hab)

	save.save_data = orig
	save.store()
	hab.queue_free()
	_finish()


func _test_catalogo(hab: HabilidadesManager) -> void:
	var classes := hab.classes()
	check(classes.size() == 5, "Catálogo tem 5 classes (sem Monk)")
	check(not classes.has("monk"), "Monk fica de fora das classes ativas")
	var nomes := {
		"warrior": ["Golpe do Dragão", "Muralha de Bronze", "Investida", "Vigor do General"],
		"trojan": ["Ciclone Duplo", "Guarda Cruzada", "Salto Feroz", "Fúria Dupla"],
		"archer": ["Chuva de Flechas", "Véu de Folhas", "Recuo Ágil", "Mira Serena"],
		"taoist": ["Tempestade de Selos", "Escudo Arcano", "Passo Etéreo", "Fluxo Espiritual"],
		"ninja": ["Leque de Sombras", "Cortina de Fumaça", "Passo Fantasma", "Lâmina Silenciosa"],
	}
	var slots := ["ofensiva", "defensiva", "mobilidade", "passiva"]
	for c in classes:
		var lista := hab.get_skills(c)
		check(lista.size() == 4, "%s tem 4 slots" % c)
		for i in 4:
			var sk: Dictionary = lista[i]
			check(str(sk.get("slot", "")) == slots[i], "%s slot %s presente" % [c, slots[i]])
			check(str(sk.get("nome", "")) == str(nomes[c][i]), "%s %s = %s" % [c, slots[i], nomes[c][i]])
			check(int(sk.get("nivel", -1)) == 0, "%s %s começa no nível 0" % [c, slots[i]])
	var off := hab.get_skill("warrior", "ofensiva")
	check(is_equal_approx(float(off.get("energia", 0)), 35.0), "Ofensiva custa 35 de energia")
	check(is_equal_approx(float(off.get("cd", 0)), 6.0), "Ofensiva tem CD 6s")
	var df := hab.get_skill("warrior", "defensiva")
	check(is_equal_approx(float(df.get("energia", 0)), 30.0) and is_equal_approx(float(df.get("cd", 0)), 12.0), "Defensiva custa 30 e CD 12s")
	var mv := hab.get_skill("ninja", "mobilidade")
	check(is_equal_approx(float(mv.get("energia", 0)), 20.0) and is_equal_approx(float(mv.get("cd", 0)), 4.0), "Mobilidade custa 20 e CD 4s")
	var ps := hab.get_skill("archer", "passiva")
	check(is_equal_approx(float(ps.get("energia", 0)), 0.0) and is_equal_approx(float(ps.get("cd", 0)), 0.0), "Passiva não custa energia nem CD")


func _test_pontos(hab: HabilidadesManager) -> void:
	_zerar(hab)
	hab.set_classe("warrior")
	for nv in [1, 2, 5, 10, 20]:
		hab.set_nivel_conta(nv)
		check(hab.pontos_disponiveis() == nv + 2, "Nível %d sem skills: %d pontos" % [nv, nv + 2])
	hab.set_nivel_conta(1)
	check(hab.pontos_disponiveis() == 3, "Conta nível 1 começa com 3 pontos")
	hab.upar("ofensiva")
	check(hab.pontos_disponiveis() == 2 and hab.pontos_gastos() == 1, "Upar ofensiva gasta 1 ponto")
	hab.upar("ofensiva")
	hab.upar("passiva")
	check(hab.pontos_gastos() == 3 and hab.pontos_disponiveis() == 0, "Soma dos níveis entra na fórmula")
	hab.set_nivel_conta(4)
	check(hab.pontos_disponiveis() == 3, "Nível 4 com 3 gastos deixa 3 pontos")


func _test_upar_reset(hab: HabilidadesManager) -> void:
	_zerar(hab)
	hab.set_classe("trojan")
	hab.set_nivel_conta(1)
	hab.set_energia(200.0, 200.0)
	var r1 := hab.upar("mobilidade", "trojan")
	check(bool(r1.get("ok", false)) and hab.get_nivel("mobilidade", "trojan") == 1, "Upar mobilidade do trojan vai a 1")
	hab.upar("mobilidade", "trojan")
	hab.upar("mobilidade", "trojan")
	check(hab.get_nivel("mobilidade", "trojan") == 3, "Mobilidade chega ao nível 3")
	var rmax := hab.upar("mobilidade", "trojan")
	check(not bool(rmax.get("ok", false)) and str(rmax.get("motivo", "")) == "max", "Nível 3 recusa novo up")
	hab.set_nivel_conta(1)
	# 3 gastos, nível 1 → 0 pontos
	var rpt := hab.upar("ofensiva", "trojan")
	check(not bool(rpt.get("ok", false)) and str(rpt.get("motivo", "")) == "pontos", "Sem pontos o up falha")
	var rr := hab.resetar("mobilidade", "trojan")
	check(bool(rr.get("ok", false)) and hab.get_nivel("mobilidade", "trojan") == 0, "Reset de um slot devolve o nível a 0")
	check(hab.pontos_disponiveis() == 3, "Reset devolve os pontos")
	hab.set_nivel_conta(4)
	hab.upar("ofensiva", "warrior")
	check(hab.pontos_gastos() == 1 and hab.pontos_disponiveis() == 5, "A soma de pontos conta os níveis de todas as classes")
	hab.resetar("", "warrior")
	hab.upar("defensiva", "trojan")
	hab.resetar("", "trojan")
	check(hab.pontos_gastos("trojan") == 0, "Reset geral zera a classe")


func _test_uso_cd(hab: HabilidadesManager) -> void:
	_zerar(hab)
	hab.set_classe("warrior")
	hab.set_nivel_conta(5)
	hab.set_usar_pool_externo(false)
	hab.set_energia(100.0, 110.0)
	var bloqueada := hab.usar("ofensiva")
	check(not bool(bloqueada.get("ok", false)) and str(bloqueada.get("motivo", "")) == "nivel", "Slot nível 0 não pode ser usado")
	hab.upar("ofensiva")
	hab.set_energia(10.0, 110.0)
	var sem := hab.usar("ofensiva")
	check(not bool(sem.get("ok", false)) and str(sem.get("motivo", "")) == "energia", "Sem energia o uso falha")
	check(is_equal_approx(hab.energia, 10.0), "Falha por energia não consome o pool")
	hab.set_energia(100.0, 110.0)
	var uso := hab.usar("ofensiva")
	check(bool(uso.get("ok", false)), "Ofensiva nível 1 é usada")
	check(is_equal_approx(hab.energia, 65.0), "Uso consome 35 de energia")
	check(is_equal_approx(hab.get_cd("ofensiva"), 6.0), "Uso inicia CD de 6s")
	var recarga := hab.usar("ofensiva")
	check(not bool(recarga.get("ok", false)) and str(recarga.get("motivo", "")) == "cd", "Segundo uso durante o CD falha")
	hab.tick(2.5)
	check(is_equal_approx(hab.get_cd("ofensiva"), 3.5), "tick(delta) reduz o CD")
	hab.tick(3.5)
	check(is_equal_approx(hab.get_cd("ofensiva"), 0.0), "CD termina depois do tick")
	hab.set_energia(100.0, 110.0)
	var uso2 := hab.usar("ofensiva")
	check(bool(uso2.get("ok", false)), "Depois do CD a skill pode ser usada de novo")
	var passiva := hab.usar("passiva")
	check(not bool(passiva.get("ok", false)), "Passiva não é ativada como skill")


func _test_efeitos(hab: HabilidadesManager) -> void:
	hab.set_classe("warrior")
	var e1 := hab.get_efeito("ofensiva", 1, "warrior")
	var e2 := hab.get_efeito("ofensiva", 2, "warrior")
	var e3 := hab.get_efeito("ofensiva", 3, "warrior")
	check(is_equal_approx(float(e1.get("mult", 0)), 3.0) and is_equal_approx(float(e1.get("alcance", 0)), 100.0), "Ofensiva nível 1: 3x alcance 100")
	check(is_equal_approx(float(e2.get("mult", 0)), 4.5) and is_equal_approx(float(e2.get("alcance", 0)), 135.0), "Ofensiva nível 2: 4.5x alcance 135")
	check(is_equal_approx(float(e3.get("mult", 0)), 6.0) and is_equal_approx(float(e3.get("alcance", 0)), 180.0), "Ofensiva nível 3: 6x alcance 180")
	check(not bool(e2.get("explosao_elemental", true)) and bool(e3.get("explosao_elemental", false)), "Explosão elemental só no nível 3")
	var d1 := hab.get_efeito("defensiva", 1)
	var d3 := hab.get_efeito("defensiva", 3)
	check(is_equal_approx(float(d1.get("reducao", 0)), 0.60) and is_equal_approx(float(d1.get("duracao", 0)), 3.0), "Defensiva nível 1: 60% por 3s")
	var d2 := hab.get_efeito("defensiva", 2)
	check(is_equal_approx(float(d2.get("reducao", 0)), 0.70) and is_equal_approx(float(d2.get("duracao", 0)), 4.0), "Defensiva nível 2: 70% por 4s")
	check(is_equal_approx(float(d3.get("reducao", 0)), 0.80) and is_equal_approx(float(d3.get("duracao", 0)), 5.0), "Defensiva nível 3: 80% por 5s")
	check(is_equal_approx(float(hab.get_efeito("mobilidade", 2, "warrior").get("distancia", 0)), 130.0), "Mobilidade nível 2 avança 130")
	var m1 := hab.get_efeito("mobilidade", 1, "archer")
	var m3 := hab.get_efeito("mobilidade", 3, "archer")
	check(is_equal_approx(float(m1.get("distancia", 0)), 90.0), "Mobilidade nível 1 avança 90")
	check(is_equal_approx(float(m3.get("distancia", 0)), 180.0) and bool(m3.get("invulneravel", false)), "Mobilidade nível 3 avança 180 e fica invulnerável")
	check(is_equal_approx(float(hab.get_efeito("mobilidade", 2, "archer").get("invulneravel_s", 1)), 0.0), "Mobilidade nível 2 ainda não dá invulnerabilidade")

	_zerar(hab)
	hab.set_classe("warrior")
	hab.set_nivel_conta(10)
	hab.upar("defensiva")
	hab.upar("defensiva")
	hab.set_energia(100.0, 110.0)
	var uso := hab.usar("defensiva")
	var ef: Dictionary = uso.get("efeito", {})
	check(bool(uso.get("ok", false)) and is_equal_approx(float(ef.get("reducao", 0)), 0.70), "Uso da defensiva nível 2 devolve redução 70%")
	check(is_equal_approx(hab.reducao_ativa(), 0.70), "Redução fica ativa pela duração")
	check(str(ef.get("mana", "")) != "" and bool(ef.get("from_skill", false)), "Efeito expõe mana e from_skill para o combate")
	hab.tick(4.0)
	check(is_equal_approx(hab.reducao_ativa(), 0.0), "Redução acaba quando a duração termina")

	hab.upar("mobilidade")
	hab.upar("mobilidade")
	hab.upar("mobilidade")
	hab.set_energia(100.0, 110.0)
	var dash := hab.usar("mobilidade")
	check(bool(dash.get("ok", false)) and hab.invulneravel_ativo(), "Dash nível 3 liga invulnerabilidade")
	hab.tick(1.0)
	check(not hab.invulneravel_ativo(), "Invulnerabilidade do dash dura 1s")


func _test_passivas(hab: HabilidadesManager) -> void:
	hab.set_nivel_conta(20)
	_zerar(hab)
	hab.set_classe("warrior")
	hab.upar("passiva")
	var p1 := hab.passivas_agregadas("warrior")
	check(is_equal_approx(float(p1.get("vida", 0)), 40.0), "Vigor do General nível 1: +40 vida")
	hab.upar("passiva")
	check(is_equal_approx(float(hab.passivas_agregadas("warrior").get("vida", 0)), 80.0), "Vigor do General nível 2: +80 vida")
	hab.upar("passiva")
	var p3 := hab.passivas_agregadas("warrior")
	check(is_equal_approx(float(p3.get("vida", 0)), 140.0), "Vigor do General nível 3: +140 vida")
	var esperado := {
		"warrior": ["vida", 40.0, 80.0, 140.0],
		"trojan": ["ataque_pct", 0.06, 0.12, 0.20],
		"archer": ["critico_pct", 0.06, 0.12, 0.20],
		"taoist": ["ataque_pct", 0.06, 0.12, 0.20],
		"ninja": ["velocidade", 10.0, 20.0, 35.0],
	}
	for c in esperado:
		_zerar(hab)
		hab.set_nivel_conta(20)
		var chave := str(esperado[c][0])
		for nv in [1, 2, 3]:
			hab.upar("passiva", c)
			var agg := hab.passivas_agregadas(c)
			check(is_equal_approx(float(agg.get(chave, -1)), float(esperado[c][nv])), "%s passiva nível %d = %s" % [c, nv, str(esperado[c][nv])])
		var sk := hab.get_skill(c, "passiva")
		check(sk.get("efeitos_por_nivel", {}).has("1") and sk.get("efeitos_por_nivel", {}).has("3"), "%s expõe efeito da passiva nos níveis 1/2/3" % c)
	_zerar(hab)
	hab.set_nivel_conta(20)
	hab.upar("passiva", "warrior")
	hab.upar("passiva", "warrior")
	hab.upar("passiva", "warrior")
	var stats := hab.aplicar_passivas({"vida": 100.0, "atk": 10.0}, "warrior")
	check(is_equal_approx(float(stats.get("vida", 0)), 240.0), "aplicar_passivas soma a vida")

	hab.resetar("", "trojan")
	hab.upar("passiva", "trojan")
	hab.upar("passiva", "trojan")
	var pt := hab.passivas_agregadas("trojan")
	check(is_equal_approx(float(pt.get("ataque_pct", 0)), 0.12), "Fúria Dupla nível 2: +12% ataque")
	var st := hab.aplicar_passivas({"atk": 100.0}, "trojan")
	check(is_equal_approx(float(st.get("atk", 0)), 112.0), "Passiva de ataque multiplica o atk")

	hab.resetar("", "archer")
	hab.upar("passiva", "archer")
	check(is_equal_approx(float(hab.passivas_agregadas("archer").get("crit", 0)), 0.06), "Mira Serena nível 1: +6% crítico")
	hab.resetar("", "taoist")
	hab.upar("passiva", "taoist")
	hab.upar("passiva", "taoist")
	hab.upar("passiva", "taoist")
	check(is_equal_approx(float(hab.passivas_agregadas("taoist").get("ataque_pct", 0)), 0.20), "Fluxo Espiritual nível 3: +20% ataque")
	hab.resetar("", "ninja")
	hab.upar("passiva", "ninja")
	hab.upar("passiva", "ninja")
	check(is_equal_approx(float(hab.passivas_agregadas("ninja").get("velocidade", 0)), 20.0), "Lâmina Silenciosa nível 2: +20 velocidade")
	var zero := hab.passivas_agregadas("warrior")
	hab.resetar("", "warrior")
	zero = hab.passivas_agregadas("warrior")
	check(is_equal_approx(float(zero.get("vida", 0)), 0.0), "Passiva nível 0 não agrega bônus")
	var com_eq := hab.stats_com_equipamento()
	check(com_eq is Dictionary, "stats_com_equipamento lê EquipSys quando existe")


func _test_metamorfose(hab: HabilidadesManager) -> void:
	hab.set_furia(0.0)
	hab.registrar_kill(10)
	check(is_equal_approx(hab.furia, 50.0), "10 kills somam 50 de fúria (ganho repo 5)")
	var cedo := hab.ativar_metamorfose(0)
	check(not bool(cedo.get("ok", false)), "Metamorfose recusa fúria abaixo de 100")
	hab.set_furia(100.0)
	var tigre := hab.ativar_metamorfose(0)
	check(bool(tigre.get("ok", false)) and str(tigre.get("nome", "")) == "Espírito do Tigre", "Evo 0 ativa Espírito do Tigre")
	check(is_equal_approx(float(tigre.get("mult_dano", 0)), 1.5) and is_equal_approx(float(tigre.get("mult_vel", 0)), 1.15), "Tigre: dano x1.5 e vel x1.15")
	check(is_equal_approx(float(tigre.get("cura_vida_max", 0)), 0.30) and is_equal_approx(float(tigre.get("duracao", 0)), 10.0), "Metamorfose cura 30% e dura 10s")
	check(is_equal_approx(hab.furia, 0.0), "Ativar consome a fúria")
	hab.tick(10.0)
	check(hab.metamorfose_ativa().is_empty(), "Metamorfose termina após 10s")
	hab.set_furia(100.0)
	var div := hab.ativar_metamorfose(3)
	check(str(div.get("nome", "")) == "Divindade Primordial" and is_equal_approx(float(div.get("mult_dano", 0)), 3.2), "Evo 3 ativa Divindade Primordial x3.2")
	check(str(hab.forma_metamorfose(1).get("nome", "")) == "Dragão Celestial", "Evo 1 é Dragão Celestial")
	check(str(hab.forma_metamorfose(2).get("nome", "")) == "Fênix Ancestral", "Evo 2 é Fênix Ancestral")


func _test_nivel_xp(hab: HabilidadesManager) -> void:
	check(hab.nivel_de_xp(0) == 1, "XP 0 é nível 1")
	check(hab.nivel_de_xp(40) == 2, "XP 40 é nível 2")
	check(hab.nivel_de_xp(160) == 3, "XP 160 é nível 3")
	check(hab.nivel_de_xp(39) == 1, "XP 39 ainda é nível 1")


func _test_persistencia(hab: HabilidadesManager, save: Node) -> void:
	_zerar(hab)
	hab.set_classe("ninja")
	hab.set_nivel_conta(8)
	hab.upar("ofensiva", "ninja")
	hab.upar("passiva", "ninja")
	hab.upar("passiva", "ninja")
	hab.set_furia(40.0)
	var snap := hab.serialize()
	hab.persistir()
	check(save.save_data.has("habilidades"), "Save ganha a chave extra habilidades")
	hab.resetar("", "ninja")
	hab.set_furia(0.0)
	hab.deserialize(snap)
	check(hab.get_nivel("ofensiva", "ninja") == 1 and hab.get_nivel("passiva", "ninja") == 2, "deserialize restaura os níveis")
	check(is_equal_approx(hab.furia, 40.0), "deserialize restaura a fúria")
	hab.resetar("", "ninja")
	hab.carregar()
	check(hab.get_nivel("ofensiva", "ninja") == 1 and hab.get_nivel("passiva", "ninja") == 2, "carregar lê o bloco do save")
	save.store()
	save.save_data["habilidades"] = {}
	save.load_save()
	hab.carregar()
	check(hab.get_nivel("ofensiva", "ninja") == 1, "Roundtrip em disco preserva o nível da ofensiva")
	var unlocked: Variant = save.save_data.get("skills_desbloqueadas", {})
	var lista_n: Array = []
	if unlocked is Dictionary:
		lista_n = (unlocked as Dictionary).get("ninja", [])
	var tem_zero := false
	for v in lista_n:
		if int(v) == 0:
			tem_zero = true
	check(tem_zero, "Upar ofensiva espelha índice 0 em skills_desbloqueadas")


func _test_adaptadores(hab: HabilidadesManager) -> void:
	var legado := hab.skills_legado("warrior")
	check(legado is Array and legado.size() == 3, "Adaptador lê as 3 skills legadas do SkillSystem")
	var sys := root.get_node_or_null("SkillSystem")
	check(sys != null and sys.has_method("use_skill"), "SkillSystem continua com use_skill")
	var monk := hab.get_skill("monk", "ofensiva")
	check(monk.is_empty(), "Consulta de Monk não devolve skill ativa")


func _zerar(hab: HabilidadesManager) -> void:
	for c in hab.classes():
		hab.resetar("", c)


func _finish() -> void:
	print("RESULTADO HABILIDADES V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
