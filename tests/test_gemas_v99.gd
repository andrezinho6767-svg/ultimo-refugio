extends SceneTree
# Valida o sistema completo de gemas v99: soquete, encaixe, remoção, troca,
# fusão 3→1 em lote até grau 5, bônus por tipo/grau, agregado e roundtrip.

const _GemaScript := preload("res://scripts/systems/GemaManager.gd")

var passes := 0
var fails := 0
var gema: Node = null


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
	check(save != null, "SaveManager autoload presente")
	check(forge != null, "ForgeSys autoload presente")
	check(FileAccess.file_exists("res://data/gemas.json"), "data/gemas.json existe")
	check(FileAccess.file_exists("res://scripts/systems/GemaManager.gd"), "GemaManager.gd existe")
	if save == null:
		_finish()
		return

	gema = _GemaScript.new()
	gema.name = "GemaSysTeste"
	root.add_child(gema)
	gema.load_data()
	if eco != null and eco.has_method("set_auto_store"):
		eco.set_auto_store(false)

	_test_catalogo()
	_test_abrir_soquete(save, forge)
	_test_encaixe_remocao_troca(save)
	_test_validacoes(save)
	_test_fusao(save)
	_test_bonus(save)
	_test_agregado_personagem(save)
	_test_saves_antigos(save)
	_test_roundtrip(save)
	_test_equipado(save)
	_finish()


func _fresh(save: Node) -> void:
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["ouro"] = 5000
	save.save_data["inv"] = [
		{
			"nome": "Espada de Teste",
			"slot": "arma",
			"stats": {"atk": 10},
			"stats_base": {"atk": 10},
			"forge": 0,
			"sockets": 0,
			"gems": [],
			"qualidade": 0,
			"raridade": "comum",
		},
		{
			"nome": "Peitoral de Teste",
			"slot": "armadura",
			"stats": {"def": 8, "vida": 20},
			"stats_base": {"def": 8, "vida": 20},
			"forge": 0,
			"sockets": 0,
			"gems": [],
		},
		{"nome": "Poção", "efeito": "cura", "valor": 50},
	]
	save.save_data["eq"] = {}
	save.save_data["mat"]["broca"] = 5
	save.save_data["gem"] = {
		"dragao": 9,
		"fenix": 3,
		"tartaruga": 3,
		"furia": 3,
	}
	gema.garantir_estado()
	if root.get_node_or_null("EconomyManager") != null:
		var eco := root.get_node_or_null("EconomyManager")
		if eco.has_method("reload_from_save"):
			eco.reload_from_save()


func _test_catalogo() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/gemas.json"))
	check(parsed is Dictionary, "data/gemas.json parseia")
	check(gema.tipos_base() == ["dragao", "fenix", "tartaruga", "furia"], "Quatro tipos base v99")
	check(gema.grau_max() == 5, "Grau máximo 5")
	check(gema.fusao_quantidade() == 3, "Fusão pede 3 gemas iguais")
	check(gema.max_soquetes() == 2, "Máximo de 2 soquetes")
	check(str(gema.parse_gema("dragao").get("key", "")) == "dragao", "Chave antiga dragao = grau 1")
	check(int(gema.parse_gema("dragao").get("grau", 0)) == 1, "dragao é grau 1")
	check(str(gema.parse_gema("dragao_maior").get("key", "")) == "dragao_maior", "dragao_maior é grau 2")
	check(int(gema.parse_gema("dragao_2").get("grau", 0)) == 2, "Alias dragao_2 resolve grau 2")
	check(str(gema.chave_armazenamento("fenix", 3)) == "fenix_3", "Grau 3 usa fenix_3")
	check(gema.todas_chaves().size() == 20, "Catálogo tem 4 tipos × 5 graus")
	var icone: Dictionary = gema.icone_gema("dragao")
	check(str(icone.get("arquivo", "")).contains("gema-dragao"), "Ícone do Dragão alinhado ao mapa de ícones")
	var icone2: Dictionary = gema.icone_gema("furia_maior")
	check(str(icone2.get("arquivo", "")).contains("gema-furia"), "Ícone da Fúria Maior alinhado")


func _test_abrir_soquete(save: Node, forge: Node) -> void:
	_fresh(save)
	var s1: Dictionary = gema.abrir_soquete(0)
	var s2: Dictionary = gema.abrir_soquete(0)
	var s3: Dictionary = gema.abrir_soquete(0)
	check(bool(s1.get("success", false)) and bool(s2.get("success", false)), "Abre 2 soquetes com Broca")
	check(not bool(s3.get("success", true)), "Terceiro soquete é recusado")
	check(str(s3.get("msg", "")).contains("Máximo"), "Mensagem clara no limite de soquetes")
	check(int(save.save_data.inv[0].get("sockets", 0)) == 2, "Item ficou com 2 soquetes")
	check(int(save.save_data.mat.get("broca", 0)) == 3, "Consumiu 2 Brocas")
	_fresh(save)
	save.save_data.mat["broca"] = 0
	var sem: Dictionary = gema.abrir_soquete(0)
	check(not bool(sem.get("success", true)), "Sem Broca não abre soquete")
	check(str(sem.get("msg", "")).contains("Broca"), "Mensagem de Broca insuficiente")
	check(int(save.save_data.inv[0].get("sockets", 0)) == 0, "Falha não altera soquetes")
	var pocao: Dictionary = gema.abrir_soquete(2)
	check(not bool(pocao.get("success", true)), "Consumível não recebe soquete")
	# Delegação: ForgeSys continua abrindo soquete no mesmo item.
	_fresh(save)
	save.save_data.mat["broca"] = 1
	var via_forge: Dictionary = forge.open_socket(0)
	check(bool(via_forge.get("success", false)), "ForgeSys.open_socket continua válido")
	check(int(save.save_data.inv[0].get("sockets", 0)) == 1, "ForgeSys abriu 1 soquete")


func _test_encaixe_remocao_troca(save: Node) -> void:
	_fresh(save)
	gema.abrir_soquete(0)
	gema.abrir_soquete(0)
	var e1: Dictionary = gema.encaixar(0, "dragao")
	var e2: Dictionary = gema.encaixar(0, "furia")
	var e3: Dictionary = gema.encaixar(0, "fenix")
	check(bool(e1.get("success", false)) and bool(e2.get("success", false)), "Encaixa 2 gemas")
	check(not bool(e3.get("success", true)), "Sem soquete livre recusa terceira gema")
	check(int(save.save_data.gem.get("dragao", 0)) == 8, "Consumiu Gema do Dragão")
	var gems: Array = save.save_data.inv[0].get("gems", [])
	check(gems.size() == 2 and str(gems[0]) == "dragao" and str(gems[1]) == "furia", "Gemas persistidas no item")
	var consulta: Dictionary = gema.consultar_soquetes(save.save_data.inv[0])
	check(int(consulta.get("livres", -1)) == 0 and int(consulta.get("ocupados", 0)) == 2, "Consulta mostra 2 soquetes ocupados")
	var rm: Dictionary = gema.remover(0, 0)
	check(bool(rm.get("success", false)), "Remove gema e devolve ao inventário")
	check(bool(rm.get("devolvida", false)), "Remoção padrão devolve a gema")
	check(int(save.save_data.gem.get("dragao", 0)) == 9, "Gema do Dragão voltou ao inventário")
	check(save.save_data.inv[0].get("gems", []).size() == 1, "Item ficou com 1 gema")
	var troca: Dictionary = gema.trocar(0, 0, "tartaruga")
	check(bool(troca.get("success", false)), "Troca a gema restante")
	check(str(save.save_data.inv[0].get("gems", [])[0]) == "tartaruga", "Soquete passou a ter Tartaruga")
	check(int(save.save_data.gem.get("furia", 0)) == 3, "Fúria devolvida na troca")
	check(int(save.save_data.gem.get("tartaruga", 0)) == 2, "Tartaruga consumida na troca")
	# Grau 2
	save.save_data.gem["dragao_maior"] = 1
	var maior: Dictionary = gema.encaixar(0, "dragao_maior")
	check(bool(maior.get("success", false)), "Encaixa Dragão Maior")
	check(str(save.save_data.inv[0].get("gems", [])[1]) == "dragao_maior", "Item guarda a chave graduada")
	var rm2: Dictionary = gema.remover(0, 1)
	check(bool(rm2.get("success", false)), "Remove gema graduada")
	check(int(save.save_data.gem.get("dragao_maior", 0)) == 1, "Gema graduada volta ao inventário")


func _test_validacoes(save: Node) -> void:
	_fresh(save)
	var sem_sock: Dictionary = gema.encaixar(0, "dragao")
	check(not bool(sem_sock.get("success", true)), "Sem soquete aberto recusa encaixe")
	check(str(sem_sock.get("msg", "")).contains("soquete"), "Mensagem de soquete ausente")
	gema.abrir_soquete(0)
	var invalida: Dictionary = gema.encaixar(0, "rubi")
	check(not bool(invalida.get("success", true)), "Gema inexistente é recusada")
	save.save_data.gem["dragao"] = 0
	var sem_gema: Dictionary = gema.encaixar(0, "dragao")
	check(not bool(sem_gema.get("success", true)), "Sem gema no inventário recusa encaixe")
	check(int(save.save_data.inv[0].get("gems", []).size()) == 0, "Falha de encaixe não altera o item")
	var vazia: Dictionary = gema.remover(0, 0)
	check(not bool(vazia.get("success", true)), "Remover sem gema é recusado")
	gema.abrir_soquete(0)
	save.save_data.gem["dragao"] = 2
	gema.encaixar(0, "dragao")
	var ocupado: Dictionary = gema.encaixar(0, "fenix", 0)
	check(not bool(ocupado.get("success", true)), "Soquete ocupado recusa segundo encaixe no mesmo índice")
	var troca_igual: Dictionary = gema.trocar(0, 0, "dragao")
	check(not bool(troca_igual.get("success", true)), "Troca pela mesma gema é recusada")
	var idx_ruim: Dictionary = gema.remover(0, 5)
	check(not bool(idx_ruim.get("success", true)), "Índice de soquete inválido é recusado")


func _test_fusao(save: Node) -> void:
	_fresh(save)
	check(int(gema.quantidade("dragao")) == 9, "Inventário inicia com 9 Dragões grau 1")
	var r: Dictionary = gema.fundir("dragao", 2)
	check(bool(r.get("success", false)), "Funde 6 Dragões grau 1 em 2 grau 2")
	check(int(gema.quantidade("dragao")) == 3, "Restam 3 Dragões grau 1")
	check(int(gema.quantidade("dragao_maior")) == 2, "Gerou 2 Dragões Maiores")
	var zero: Dictionary = gema.fundir("dragao_maior", 0)
	check(not bool(zero.get("success", true)), "Quantidade 0 é recusada")
	save.save_data.gem["dragao_maior"] = 3
	var g3: Dictionary = gema.fundir("dragao_maior", 1)
	check(bool(g3.get("success", false)), "3 Dragões Maiores viram 1 grau 3")
	check(int(gema.quantidade("dragao_3")) == 1, "Gerou Dragão grau 3")
	save.save_data.gem["dragao"] = 2
	var missing: Dictionary = gema.fundir("dragao", 1)
	check(not bool(missing.get("success", true)), "Menos de 3 gemas recusa a fusão")
	check(int(gema.quantidade("dragao")) == 2, "Fusão recusada não consome gemas")
	# Lote até grau 5: 81 grau 1 = 1 grau 5
	_fresh(save)
	save.save_data.gem["dragao"] = 81
	gema.garantir_estado()
	var lote: Dictionary = gema.fundir_ate_grau_max("dragao")
	check(bool(lote.get("success", false)), "Fusão em lote sobe até grau 5")
	check(int(gema.quantidade("dragao_5")) == 1, "81 Dragões grau 1 viram 1 Dragão grau 5")
	check(int(gema.quantidade("dragao")) == 0, "Lote consumiu os Dragões grau 1")
	var maxed: Dictionary = gema.fundir("dragao_5", 1)
	check(not bool(maxed.get("success", true)), "Grau 5 não funde")
	# Lote simples no mesmo grau
	_fresh(save)
	save.save_data.gem["fenix"] = 10
	var lote2: Dictionary = gema.fundir_lote("fenix")
	check(bool(lote2.get("success", false)) and int(lote2.get("produzidas", 0)) == 3, "Lote de Fênix gera o máximo possível")
	check(int(gema.quantidade("fenix")) == 1, "Restou 1 Fênix grau 1")
	check(int(gema.quantidade("fenix_maior")) == 3, "Gerou 3 Fênix Maiores")


func _test_bonus(save: Node) -> void:
	_fresh(save)
	var d1: Dictionary = gema.bonus_gema("dragao")
	var d2: Dictionary = gema.bonus_gema("dragao_maior")
	var d5: Dictionary = gema.bonus_gema("dragao_5")
	check(is_equal_approx(float(d1.get("bonus", 0.0)), 0.08), "Dragão grau 1 = 8% ATK")
	check(is_equal_approx(float(d2.get("bonus", 0.0)), 0.12), "Dragão grau 2 = 12% ATK")
	check(is_equal_approx(float(d5.get("bonus", 0.0)), 0.24), "Dragão grau 5 = 24% ATK")
	check(str(d1.get("stat", "")) == "atk", "Dragão aplica ATK")
	check(is_equal_approx(float(gema.bonus_gema("fenix").get("bonus", 0.0)), 0.10), "Fênix grau 1 = 10% ATK")
	check(str(gema.bonus_gema("tartaruga").get("stat", "")) == "def", "Tartaruga aplica DEF")
	check(is_equal_approx(float(gema.bonus_gema("furia").get("bonus", 0.0)), 0.05), "Fúria grau 1 = 5% CRIT")
	var c1: Dictionary = d1.get("combate", {})
	check(is_equal_approx(float(c1.get("penetracao_flat", 0.0)), 2.0), "Dragão grau 1: penetração flat 2")
	check(is_equal_approx(float(c1.get("penetracao_pct", 0.0)), 0.03), "Dragão grau 1: penetração 3%")
	var f1: Dictionary = gema.bonus_gema("fenix").get("combate", {})
	check(is_equal_approx(float(f1.get("mana", 0.0)), 10.0), "Fênix grau 1: +10 mana")
	var t1: Dictionary = gema.bonus_gema("tartaruga").get("combate", {})
	check(is_equal_approx(float(t1.get("reducao", 0.0)), 0.03), "Tartaruga grau 1: 3% redução")
	check(is_equal_approx(float(t1.get("armadura", 0.0)), 4.0), "Tartaruga grau 1: +4 armadura")
	var u1: Dictionary = gema.bonus_gema("furia").get("combate", {})
	check(is_equal_approx(float(u1.get("crit", 0.0)), 0.02), "Fúria grau 1: +2% crítico")
	check(is_equal_approx(float(u1.get("furia_ganho", 0.0)), 0.08), "Fúria grau 1: +8% ganho de fúria")
	var c2: Dictionary = d2.get("combate", {})
	check(is_equal_approx(float(c2.get("penetracao_flat", 0.0)), 2.5), "Dragão grau 2 escala combate em 1.25")
	gema.abrir_soquete(0)
	gema.abrir_soquete(0)
	gema.encaixar(0, "dragao")
	gema.encaixar(0, "furia")
	var item: Dictionary = save.save_data.inv[0]
	var efetivos: Dictionary = gema.stats_efetivos(item)
	check(int(efetivos.get("atk", 0)) == 11, "ATK 10 com Dragão grau 1 vira 11")
	var agregado: Dictionary = gema.bonus_item(item)
	check(is_equal_approx(float(agregado.get("stats", {}).get("atk", 0.0)), 0.08), "Agregado do item soma ATK do Dragão")
	check(is_equal_approx(float(agregado.get("combate", {}).get("furia_ganho", 0.0)), 0.08), "Agregado do item soma ganho de fúria")
	check(agregado.get("gems", []).size() == 2, "Agregado lista as 2 gemas")


func _test_agregado_personagem(save: Node) -> void:
	_fresh(save)
	gema.abrir_soquete(0)
	gema.encaixar(0, "dragao")
	gema.abrir_soquete(1)
	save.save_data.gem["tartaruga"] = 1
	gema.encaixar(1, "tartaruga")
	save.save_data.eq = {
		"arma": save.save_data.inv[0],
		"armadura": save.save_data.inv[1],
	}
	var pers: Dictionary = gema.bonus_personagem()
	check(pers.get("gems", []).size() == 2, "Personagem agrega gemas da arma e da armadura")
	check(is_equal_approx(float(pers.get("combate", {}).get("penetracao_flat", 0.0)), 2.0), "Personagem soma penetração do Dragão")
	check(is_equal_approx(float(pers.get("combate", {}).get("armadura", 0.0)), 4.0), "Personagem soma armadura da Tartaruga")
	check(float(pers.get("stats", {}).get("atk", 0.0)) >= 10.0, "Stats do personagem incluem ATK da arma")
	check(gema.listar_gems_personagem().has("dragao"), "Lista de gemas do personagem contém dragao")


func _test_saves_antigos(save: Node) -> void:
	save.save_data = {
		"versao": 3,
		"ouro": 500,
		"mat": {"pedra": 4, "broca": 1, "frag": 2},
		"gem": {"dragao": 2, "fenix": 1},
		"inv": [{"nome": "Espada Velha", "slot": "arma", "stats": {"atk": 9}, "forge": 0, "sockets": 1, "gems": ["dragao"]}],
		"eq": {},
	}
	save._sanitize()
	gema.garantir_estado()
	check(int(save.save_data.gem.get("dragao", 0)) == 2, "Save antigo preserva Dragão grau 1")
	check(int(save.save_data.gem.get("dragao_maior", -1)) == 0, "Save antigo ganha chave de grau 2 zerada")
	check(int(save.save_data.gem.get("furia", -1)) == 0, "Save antigo ganha Fúria zerada")
	check(str(save.save_data.inv[0].get("gems", [])[0]) == "dragao", "Item antigo mantém chave legada")
	check(int(gema.parse_gema(str(save.save_data.inv[0].get("gems", [])[0])).get("grau", 0)) == 1, "Chave antiga é lida como grau 1")
	var b: Dictionary = gema.bonus_gema("dragao")
	check(is_equal_approx(float(b.get("bonus", 0.0)), 0.08), "Bônus da chave antiga usa grau 1")
	save.save_data.inv[0]["gems"] = ["dragao_1"]
	gema.normalizar_item(save.save_data.inv[0])
	check(str(save.save_data.inv[0].get("gems", [])[0]) == "dragao", "Alias dragao_1 normaliza para a chave legada")


func _test_roundtrip(save: Node) -> void:
	_fresh(save)
	gema.abrir_soquete(0)
	save.save_data.gem["dragao"] = 3
	gema.fundir("dragao", 1)
	gema.encaixar(0, "dragao_maior")
	save.store()
	var snap_sockets := int(save.save_data.inv[0].get("sockets", 0))
	var snap_gems: Array = save.save_data.inv[0].get("gems", []).duplicate()
	var snap_maior := int(save.save_data.gem.get("dragao_maior", 0))
	var snap_dragao := int(save.save_data.gem.get("dragao", 0))
	var snap_broca := int(save.save_data.mat.get("broca", 0))
	save.save_data = save.DEFAULTS.duplicate(true)
	save.load_save()
	gema.garantir_estado()
	check(int(save.save_data.inv[0].get("sockets", -1)) == snap_sockets, "Roundtrip preserva soquetes")
	check(save.save_data.inv[0].get("gems", []) == snap_gems, "Roundtrip preserva gema graduada no item")
	check(int(save.save_data.gem.get("dragao_maior", -1)) == snap_maior, "Roundtrip preserva Dragão Maior no inventário")
	check(int(save.save_data.gem.get("dragao", -1)) == snap_dragao, "Roundtrip preserva Dragão grau 1")
	check(int(save.save_data.mat.get("broca", -1)) == snap_broca, "Roundtrip preserva Broca")


func _test_equipado(save: Node) -> void:
	_fresh(save)
	save.save_data.eq = {
		"arma": save.save_data.inv[0].duplicate(true),
	}
	save.save_data.mat["broca"] = 2
	var aberto: Dictionary = gema.abrir_soquete_eq("arma")
	check(bool(aberto.get("success", false)), "Abre soquete em item equipado")
	check(int(save.save_data.eq["arma"].get("sockets", 0)) == 1, "Item equipado ficou com 1 soquete")
	var enc: Dictionary = gema.encaixar_eq("arma", "fenix")
	check(bool(enc.get("success", false)), "Encaixa Fênix no item equipado")
	check(str(save.save_data.eq["arma"].get("gems", [])[0]) == "fenix", "Equipado guarda a Fênix")
	var rem: Dictionary = gema.remover_eq("arma", 0)
	check(bool(rem.get("success", false)), "Remove gema do item equipado")
	check(save.save_data.eq["arma"].get("gems", []).is_empty(), "Equipado ficou sem gema")


func _finish() -> void:
	print("RESULTADO gemas v99: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)
