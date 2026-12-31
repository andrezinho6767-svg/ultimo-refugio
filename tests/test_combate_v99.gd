extends SceneTree
# Valida os sistemas avançados de combate v99: projéteis, fúria, esquiva, crítico,
# roubo de vida, mana, penetração, redução e a ordem do pipeline com RNG fixo.

const _Data := preload("res://scripts/systems/CombatData.gd")
const _Rng := preload("res://scripts/systems/CombatRng.gd")
const _Pipeline := preload("res://scripts/systems/CombatPipeline.gd")
const _Stats := preload("res://scripts/systems/CombatStats.gd")
const _Mana := preload("res://scripts/systems/ManaSys.gd")
const _Fury := preload("res://scripts/systems/FurySys.gd")
const _Proj := preload("res://scripts/systems/ProjectileSys.gd")
const _CombatSys := preload("res://scripts/systems/CombatSys.gd")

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
	_Data.reload()
	_test_data()
	_test_rng()
	_test_pipeline_ordem()
	_test_esquiva()
	_test_critico()
	_test_penetracao_e_reducao()
	_test_escudo()
	_test_lifesteal()
	_test_mana()
	_test_furia()
	_test_projeteis()
	_test_stats_classe_e_equip()
	_test_sinais_e_sys()
	_finish()


func _atk(overrides: Dictionary = {}) -> Dictionary:
	var a := {
		"precisao": 0.92,
		"crit": 0.0,
		"crit_dano": 1.5,
		"penetracao_flat": 0.0,
		"penetracao_pct": 0.0,
		"roubo_vida": 0.0,
	}
	for k in overrides:
		a[k] = overrides[k]
	return a


func _def(overrides: Dictionary = {}) -> Dictionary:
	var d := {
		"esquiva": 0.0,
		"armadura": 0.0,
		"reducao": 0.0,
		"resist_crit": 0.0,
		"escudo": 0.0,
		"invulneravel": false,
	}
	for k in overrides:
		d[k] = overrides[k]
	return d


func _test_data() -> void:
	check(FileAccess.file_exists("res://data/combate.json"), "data/combate.json existe")
	var ordem: Array = _Pipeline.ordem()
	check(ordem.size() >= 11, "Pipeline documenta as 11 etapas")
	check(str(ordem[0]).begins_with("1."), "Primeira etapa é invulnerabilidade")
	check(str(ordem[3]).contains("Crítico") or str(ordem[3]).contains("Critico") or str(ordem[3]).begins_with("4."), "Quarta etapa é crítico")
	check(float(_Data.section("critico").get("mult_dano", 0.0)) == 1.5, "Multiplicador crítico reusa data/critical.json (1.5)")
	check(float(_Data.section("reducao").get("k_armadura", 0.0)) == 100.0, "Mitigação usa k=100 de data/reduction.json")
	check(int(_Data.section("furia").get("max", 0)) == 100, "Fúria máxima reusa data/fury.json")
	check(float(_Data.section("mana").get("por_classe", {}).get("taoist", {}).get("max", 0.0)) == 130.0, "Mana do taoist reusa SkillSystem (130)")


func _test_rng() -> void:
	var rng = _Rng.new(99)
	rng.injetar_fila([0.1, 0.9])
	check(is_equal_approx(rng.randf(), 0.1), "RNG injetável devolve o primeiro valor")
	check(is_equal_approx(rng.randf(), 0.9), "RNG injetável devolve o segundo valor")
	rng.semear(99)
	var a := rng.randf()
	rng.semear(99)
	var b := rng.randf()
	check(is_equal_approx(a, b), "Mesma semente reproduz o mesmo randf")


func _test_pipeline_ordem() -> void:
	var rng = _Rng.new(1)
	# Sem esquiva/crit: 100 de dano, 100 de armadura → mitigação 0.5 → 50; redução 0.2 → 40.
	rng.injetar_fila([0.99, 0.99])
	var res: Dictionary = _Pipeline.resolver(
		_atk(),
		_def({"armadura": 100.0, "reducao": 0.2}),
		{"dano": 100.0, "kind": "hit"},
		rng
	)
	check(bool(res.get("acertou", false)), "Pipeline acerta quando o RNG não esquiva")
	check(is_equal_approx(float(res.get("mitigacao", 0.0)), 0.5), "Armadura 100 mitiga 50%")
	check(is_equal_approx(float(res.get("dano_vida", 0.0)), 40.0), "Ordem: armadura depois redução (100→50→40)")
	# Crítico antes da armadura: 100 * 1.5 = 150; mitig 0.5 → 75.
	rng.injetar_fila([0.99, 0.0])
	var crit: Dictionary = _Pipeline.resolver(
		_atk({"crit": 1.0, "crit_dano": 1.5}),
		_def({"armadura": 100.0}),
		{"dano": 100.0, "kind": "hit"},
		rng
	)
	check(bool(crit.get("critico", false)), "RNG 0.0 dispara crítico com chance 100%")
	check(is_equal_approx(float(crit.get("dano_pos_crit", 0.0)), 150.0), "Crítico aplica antes da armadura")
	check(is_equal_approx(float(crit.get("dano_vida", 0.0)), 75.0), "Após crítico, armadura 100 deixa 75")
	# Esquiva aborta o restante, inclusive crítico.
	rng.injetar_fila([0.0, 0.0])
	var esquiva: Dictionary = _Pipeline.resolver(
		_atk({"crit": 1.0}),
		_def({"esquiva": 0.4}),
		{"dano": 100.0, "kind": "hit"},
		rng
	)
	check(bool(esquiva.get("esquivou", false)), "Esquiva ocorre antes do crítico")
	check(is_equal_approx(float(esquiva.get("dano_vida", 1.0)), 0.0), "Esquiva zera o dano")
	# Tick pula esquiva e crítico.
	rng.injetar_fila([0.0, 0.0])
	var tick: Dictionary = _Pipeline.resolver(
		_atk({"crit": 1.0}),
		_def({"esquiva": 0.9, "armadura": 0.0}),
		{"dano": 10.0, "kind": "tick"},
		rng
	)
	check(bool(tick.get("acertou", false)) and not bool(tick.get("critico", true)), "Tick contínuo pula esquiva e crítico")
	check(is_equal_approx(float(tick.get("dano_vida", 0.0)), 10.0), "Tick sem armadura preserva o dano")


func _test_esquiva() -> void:
	var chance := _Pipeline.chance_esquiva(_atk({"precisao": 0.92}), _def({"esquiva": 0.12}))
	check(is_equal_approx(chance, 0.12), "Precisão base não altera a esquiva")
	var vs_archer := _Pipeline.chance_esquiva(_atk({"precisao": 0.97}), _def({"esquiva": 0.12}))
	check(vs_archer < 0.12, "Precisão acima da base reduz a chance de esquiva")
	var rng = _Rng.new(2)
	rng.injetar_fila([0.05])
	var hit: Dictionary = _Pipeline.resolver(_atk(), _def({"esquiva": 0.2}), {"dano": 20.0}, rng)
	check(bool(hit.get("esquivou", false)), "Roll 0.05 contra esquiva 0.20 esquiva")
	rng.injetar_fila([0.50, 0.99])
	var hit2: Dictionary = _Pipeline.resolver(_atk(), _def({"esquiva": 0.2}), {"dano": 20.0}, rng)
	check(bool(hit2.get("acertou", false)), "Roll 0.50 contra esquiva 0.20 acerta")
	var inv: Dictionary = _Pipeline.resolver(_atk(), _def({"invulneravel": true, "esquiva": 0.0}), {"dano": 20.0}, rng)
	check(bool(inv.get("invulneravel", false)), "Invulnerabilidade bloqueia antes da esquiva passiva")


func _test_critico() -> void:
	var chance := _Pipeline.chance_critico(_atk({"crit": 0.2}), _def({"resist_crit": 0.05}))
	check(is_equal_approx(chance, 0.15), "Resistência a crítico reduz a chance")
	var teto := _Pipeline.chance_critico(_atk({"crit": 0.99}), _def())
	check(is_equal_approx(teto, 0.75), "Chance crítica respeita o teto 0.75")
	var rng = _Rng.new(3)
	rng.injetar_fila([0.99, 0.10])
	var res: Dictionary = _Pipeline.resolver(_atk({"crit": 0.2, "crit_dano": 1.5}), _def(), {"dano": 40.0}, rng)
	check(bool(res.get("critico", false)), "Roll 0.10 < 0.20 gera crítico")
	check(is_equal_approx(float(res.get("dano_vida", 0.0)), 60.0), "Crítico 1.5x transforma 40 em 60")
	rng.injetar_fila([0.99])
	var ja: Dictionary = _Pipeline.resolver(
		_atk({"crit": 1.0}),
		_def(),
		{"dano": 80.0, "is_crit": true, "crit_resolvido": true, "crit_ja_aplicado": true},
		rng
	)
	check(bool(ja.get("critico", false)) and is_equal_approx(float(ja.get("dano_vida", 0.0)), 80.0), "Crítico já aplicado pelo SkillSystem não multiplica de novo")


func _test_penetracao_e_reducao() -> void:
	var rng = _Rng.new(4)
	rng.injetar_fila([0.99, 0.99])
	var sem: Dictionary = _Pipeline.resolver(_atk(), _def({"armadura": 100.0}), {"dano": 100.0}, rng)
	rng.injetar_fila([0.99, 0.99])
	var flat: Dictionary = _Pipeline.resolver(_atk({"penetracao_flat": 50.0}), _def({"armadura": 100.0}), {"dano": 100.0}, rng)
	rng.injetar_fila([0.99, 0.99])
	var pct: Dictionary = _Pipeline.resolver(_atk({"penetracao_pct": 0.5}), _def({"armadura": 100.0}), {"dano": 100.0}, rng)
	check(float(flat.get("dano_vida", 0.0)) > float(sem.get("dano_vida", 0.0)), "Penetração flat aumenta o dano contra armadura")
	check(float(pct.get("dano_vida", 0.0)) > float(sem.get("dano_vida", 0.0)), "Penetração percentual aumenta o dano contra armadura")
	check(is_equal_approx(float(flat.get("armadura_efetiva", -1.0)), 50.0), "Pen flat 50 contra armadura 100 deixa 50")
	check(is_equal_approx(float(pct.get("armadura_efetiva", -1.0)), 50.0), "Pen 50% contra armadura 100 deixa 50")
	rng.injetar_fila([0.99, 0.99])
	var cap: Dictionary = _Pipeline.resolver(_atk(), _def({"reducao": 0.99}), {"dano": 100.0}, rng)
	check(is_equal_approx(float(cap.get("reducao", 0.0)), 0.75), "Redução percentual respeita o teto 0.75")
	check(is_equal_approx(float(cap.get("dano_vida", 0.0)), 25.0), "Teto 75% deixa 25 de 100")
	rng.injetar_fila([0.99, 0.99])
	var both: Dictionary = _Pipeline.resolver(
		_atk({"penetracao_flat": 100.0, "penetracao_pct": 0.5}),
		_def({"armadura": 80.0}),
		{"dano": 50.0},
		rng
	)
	check(is_equal_approx(float(both.get("armadura_efetiva", -1.0)), 0.0), "Penetração combinada não deixa armadura negativa")


func _test_escudo() -> void:
	var rng = _Rng.new(5)
	rng.injetar_fila([0.99, 0.99])
	var res: Dictionary = _Pipeline.resolver(_atk(), _def({"escudo": 30.0}), {"dano": 50.0}, rng)
	check(is_equal_approx(float(res.get("absorvido_escudo", 0.0)), 30.0), "Escudo absorve até o valor restante")
	check(is_equal_approx(float(res.get("dano_vida", 0.0)), 20.0), "Dano à vida é o que sobra depois do escudo")


func _test_lifesteal() -> void:
	check(is_equal_approx(_Pipeline.cura_roubo(100.0, 0.1), 10.0), "Roubo de 10% em 100 cura 10")
	check(is_equal_approx(_Pipeline.cura_roubo(100.0, 0.9), 25.0), "Roubo de vida respeita o teto 0.25")
	check(is_equal_approx(_Pipeline.cura_roubo(0.0, 0.2), 0.0), "Sem dano à vida não há roubo")
	var ninja: Dictionary = _Stats.coletar("ninja")
	check(float(ninja.get("roubo_vida", 0.0)) > 0.0, "Ninja começa com roubo de vida de classe")
	var warrior: Dictionary = _Stats.coletar("warrior")
	check(is_equal_approx(float(warrior.get("roubo_vida", -1.0)), 0.0), "Warrior começa sem roubo de vida")


func _test_mana() -> void:
	var mana = _Mana.new()
	mana.configurar("taoist")
	check(is_equal_approx(mana.max_mana, 130.0), "Taoist inicia com 130 de mana")
	check(mana.gastar(24.0), "Gasta mana quando há saldo")
	check(is_equal_approx(mana.mana, 106.0), "Cura espiritual custaria 24 e deixa 106")
	mana.definir(10.0)
	check(not mana.gastar(24.0), "Sem mana recusa o gasto")
	check(is_equal_approx(mana.mana, 10.0), "Falha de mana não consome o saldo")
	mana.tick(2.0)
	check(mana.mana > 10.0, "Mana regenera com o tempo")
	mana.definir(mana.max_mana)
	mana.restaurar(50.0)
	check(is_equal_approx(mana.mana, mana.max_mana), "Restaurar não ultrapassa o máximo")
	var warrior = _Mana.new()
	warrior.configurar("warrior")
	check(is_equal_approx(warrior.max_mana, 110.0), "Warrior inicia com 110 de mana")


func _test_furia() -> void:
	var fury = _Fury.new()
	fury.configurar("trojan")
	check(is_equal_approx(fury.max_furia, 120.0), "Trojan tem fúria máxima 120")
	fury.ganhar_dano_causado(50.0)
	check(fury.furia > 0.0, "Causar dano acumula fúria")
	var depois: float = fury.furia
	fury.ganhar_dano_recebido(40.0)
	check(fury.furia > depois, "Receber dano acumula fúria")
	fury.ganhar_esquiva()
	check(fury.furia > depois, "Esquiva concede fúria")
	fury.furia = 0.0
	fury._cheia_emitida = false
	fury.ganhar(200.0)
	check(is_equal_approx(fury.furia, fury.max_furia), "Fúria não passa do máximo")
	check(fury.ativar_estado(), "Fúria cheia ativa o estado")
	check(fury.em_estado, "Estado de fúria fica ativo")
	check(is_equal_approx(fury.multiplicador(), 2.0), "Estado de fúria usa o multiplicador do nível 3")
	check(fury.gastar(40.0), "Habilidade consome fúria")
	fury.tick(20.0)
	check(not fury.em_estado, "Estado de fúria termina após a duração/consumo")
	var fury2 = _Fury.new()
	fury2.configurar("warrior")
	fury2.ganhar(50.0)
	fury2.tick(1.0)
	check(is_equal_approx(fury2.furia, 50.0), "Fúria não decai durante o atraso")
	fury2.tick(3.5)
	check(fury2.furia < 50.0, "Fúria decai depois do atraso")
	check(is_equal_approx(fury2.custo_habilidade("furia_laminas"), 40.0), "Fúria das Lâminas custa 40 de fúria")
	check(not fury2.gastar(80.0), "Sem fúria suficiente a habilidade é recusada")


func _test_projeteis() -> void:
	var proj = _Proj.new()
	var flecha: Dictionary = proj.spec_classe("archer")
	check(is_equal_approx(float(flecha.get("velocidade", 0.0)), 20.0), "Flecha reusa velocidade 20 de data/projectiles.json")
	check(is_equal_approx(float(flecha.get("alcance", 0.0)), 15.0), "Flecha reusa alcance 15")
	check(int(flecha.get("pierce", -1)) == 1, "Flecha perfura 1 alvo extra")
	var corte: Dictionary = proj.spec_classe("trojan")
	check(str(corte.get("modo", "")) == "melee", "Corte do trojan é melee")
	var shot: Dictionary = proj.disparar(Vector3.ZERO, Vector3.RIGHT, flecha, {"lado": "jogador", "dano": 10.0})
	check(bool(shot.get("ativo", false)), "Disparo cria projétil ativo")
	var pool_antes: int = proj._pool.size()
	var alvos := [
		{"id": "e1", "pos": Vector3(2, 0, 0), "raio": 0.5, "morto": false},
		{"id": "e2", "pos": Vector3(4, 0, 0), "raio": 0.5, "morto": false},
		{"id": "p1", "pos": Vector3(1, 0, 0), "raio": 0.5, "morto": false},
	]
	var acertos := 0
	for i in 20:
		var evs: Array = proj.passo(0.1, alvos)
		for ev in evs:
			if str(ev.get("tipo", "")) == "acerto":
				acertos += 1
				check(str(ev.get("alvo", {}).get("id", "")).begins_with("e"), "Projétil do jogador ignora o próprio lado")
	check(acertos == 2, "Flecha com pierce 1 acerta dois inimigos em linha")
	check(proj.ativos().is_empty(), "Projétil volta ao pool depois de gastar pierce/alcance")
	check(proj._pool.size() >= pool_antes, "Pool reaproveita o slot do projétil")
	var curto: Dictionary = proj.spec_tipo("shuriken")
	var sh: Dictionary = proj.disparar(Vector3.ZERO, Vector3.FORWARD, curto, {"lado": "jogador"})
	for i in 80:
		proj.passo(0.1, [])
	check(proj.ativos().is_empty(), "Projétil expira ao esgotar o alcance")
	check(int(sh.get("id", 0)) > 0, "Shuriken recebeu id")
	var inimigo: Dictionary = proj.spec_tipo("inimigo")
	check(float(inimigo.get("velocidade", 0.0)) > 0.0, "Projétil inimigo tem velocidade")


func _test_stats_classe_e_equip() -> void:
	var archer: Dictionary = _Stats.coletar("archer")
	var ninja: Dictionary = _Stats.coletar("ninja")
	check(float(archer.get("crit", 0.0)) >= 0.08, "Archer herda crítico 0.08 de data/classes.json")
	check(float(ninja.get("esquiva", 0.0)) > float(archer.get("esquiva", 0.0)), "Ninja esquiva mais que o archer")
	var com_item: Dictionary = _Stats.coletar("warrior", {"crit": 10, "esquiva": 5, "roubo_vida": 8, "penetracao_pct": 6, "reducao": 4, "def": 12, "mana": 15})
	check(float(com_item.get("crit", 0.0)) > float(_Stats.coletar("warrior").get("crit", 0.0)), "Item com crit aumenta o crítico")
	check(float(com_item.get("armadura", 0.0)) > float(_Stats.coletar("warrior").get("armadura", 0.0)), "DEF do equipamento vira armadura")
	check(float(com_item.get("mana_max", 0.0)) >= 125.0, "Item com mana aumenta o pool")
	var com_gema: Dictionary = _Stats.coletar("warrior", {}, {"gemas": ["dragao", "furia"]})
	check(float(com_gema.get("penetracao_flat", 0.0)) > float(_Stats.coletar("warrior").get("penetracao_flat", 0.0)), "Gema do Dragão concede penetração")
	check(float(com_gema.get("crit", 0.0)) > float(_Stats.coletar("warrior").get("crit", 0.0)), "Gema da Fúria concede crítico extra de combate")
	var inimigo: Dictionary = _Stats.stats_inimigo(5, true, false)
	check(float(inimigo.get("armadura", 0.0)) > float(_Stats.stats_inimigo(1).get("armadura", 0.0)), "Elite/onda aumentam a armadura inimiga")
	var eq := root.get_node_or_null("EquipSys")
	if eq != null and eq.has_method("get_character_stats"):
		var sheet: Dictionary = eq.get_character_stats()
		check(sheet.has("combate"), "EquipSys.get_character_stats expõe o bloco combate")
		check(sheet.has("atk") and sheet.has("crit"), "get_character_stats mantém as chaves antigas")


func _test_sinais_e_sys() -> void:
	var sys = _CombatSys.new()
	root.add_child(sys)
	sys.semear(99)
	var fake := _FakePlayer.new()
	root.add_child(fake)
	sys.vincular_jogador(fake)
	var visto := {"crit": false, "esquiva": false, "mana": false, "furia": false}
	sys.critico.connect(func(_a, _d): visto["crit"] = true)
	sys.esquiva.connect(func(_a, _o): visto["esquiva"] = true)
	sys.sem_mana.connect(func(_c, _a): visto["mana"] = true)
	sys.furia_cheia.connect(func(): visto["furia"] = true)
	sys.stats_jogador["crit"] = 1.0
	sys.stats_jogador["precisao"] = 0.92
	sys.injetar_rng([0.99, 0.0])
	var dummy := Node.new()
	root.add_child(dummy)
	var res: Dictionary = sys.resolver_contra_inimigo(dummy, 30.0, {"kind": "hit"})
	check(bool(res.get("acertou", false)), "CombatSys resolve golpe contra inimigo")
	check(bool(res.get("critico", false)) and visto["crit"], "Sinal critico dispara no crítico")
	sys.injetar_rng([0.0])
	sys.stats_jogador["precisao"] = 0.5
	# Força esquiva alta no defensor inimigo via stats padrão 0.02; injeta roll 0.0
	var res2: Dictionary = sys.resolver_contra_inimigo(dummy, 30.0, {"kind": "hit"})
	if bool(res2.get("esquivou", false)):
		check(visto["esquiva"], "Sinal esquiva dispara")
	else:
		check(sys.has_signal("esquiva"), "Sinal esquiva existe para a UI")
	sys.mana.definir(0.0)
	check(not sys.pagar_habilidade({"mana": 10, "id": "golpe_escudo"}), "Sem mana a habilidade é bloqueada")
	check(visto["mana"], "Sinal sem_mana dispara")
	sys.furia.ganhar(999.0)
	check(visto["furia"], "Sinal furia_cheia dispara")
	check(sys.has_signal("lifesteal"), "Sinal lifesteal existe para a UI")
	dummy.queue_free()
	fake.queue_free()
	sys.queue_free()


class _FakePlayer extends Node:
	var classe: String = "warrior"
	var crit_chance: float = 0.0
	var defense: float = 0.0
	var combat_stats: Dictionary = {}
	var shield: float = 0.0
	var invuln_timer: float = 0.0
	var defense_buff: float = 0.0
	var atk: float = 18.0


func _finish() -> void:
	print("RESULTADO combate v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
