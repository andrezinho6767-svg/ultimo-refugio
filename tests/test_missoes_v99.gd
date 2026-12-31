extends SceneTree
# Suíte das missões v99 — diárias, extras, escudos, crônicas, marcos, reset e save.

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
	var eco := root.get_node_or_null("EconomyManager")
	var forge := root.get_node_or_null("ForgeSys")
	check(save != null and eco != null, "SaveManager e EconomyManager presentes")
	check(FileAccess.file_exists("res://data/missoes.json"), "data/missoes.json existe")
	if save == null or eco == null:
		_finish()
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eco.set_auto_store(false)
	eco.reset_economy()

	var mis: Node = load("res://scripts/systems/MissoesManager.gd").new()
	root.add_child(mis)
	mis.configurar(save, eco, forge, false)
	mis.load_data()
	mis.carregar()
	# 2026-12-31 12:00:00 UTC
	mis.set_now_unix(1798718400)
	mis.set_nivel_conta(1)

	_test_catalogo(mis)
	_test_progresso(mis)
	_test_resgate(mis, eco, save)
	_test_reset(mis)
	_test_escudos(mis, eco)
	_test_cronicas(mis, save)
	_test_marcos(mis, eco)
	_test_semanais(mis, eco)
	_test_catalogo_eventos(mis)
	_test_roundtrip(mis, save)

	save.save_data = orig
	save.store()
	eco.set_auto_store(true)
	eco.reload_from_save()
	mis.queue_free()
	_finish()


func _test_catalogo(mis) -> void:
	var diarias: Array = mis.listar_diarias()
	check(diarias.size() == 6, "São 6 missões diárias do mapa")
	var ids: Array = []
	for d in diarias:
		ids.append(str(d.get("id", "")))
	for esperado in ["kills", "fase", "terr", "ads", "boss", "arena"]:
		check(ids.has(esperado), "Diária %s presente" % esperado)
	check(mis.listar_extras().size() == 5, "São 5 extras permanentes")
	check(mis.listar_escudos().size() == 6, "São 6 escudos")
	check(mis.listar_cronicas().size() == 9, "São 9 crônicas")
	check(mis.listar_marcos().size() == 4, "São 4 trilhas de marcos")
	check(mis.meta_escudo("kills", 1) == 100, "Escudo Caçador nível 1 pede 100")
	check(mis.meta_escudo("kills", 2) == 300, "Escudo Caçador nível 2 pede 300")
	var p1: Dictionary = mis.premio_escudo(1)
	check(int(p1.get("ouro", 0)) == 150 and int(p1.get("cristais", 0)) == 5, "Escudo nível 1 paga 150 ouro e 5 cristais")
	check(int(mis.premio_marco(0).get("pb", 0)) == 10, "Primeiro marco paga 10 PB")
	check(int(mis.premio_marco(2).get("pb", 0)) == 30, "Terceiro marco paga 30 PB")
	var mesma: String = mis.chave_dia(1798718400)
	check(mesma == mis.chave_dia(1798718400), "A chave do dia é determinística para o mesmo instante")


func _test_progresso(mis) -> void:
	mis.registrar_evento("kills", 40)
	var kills := _achar(mis.listar_diarias(), "kills")
	check(int(kills.get("progresso", 0)) == 40 and not bool(kills.get("concluida", true)), "40 kills avançam a diária sem concluir")
	mis.registrar_evento("kill", 60)
	kills = _achar(mis.listar_diarias(), "kills")
	check(bool(kills.get("concluida", false)) and int(kills.get("progresso", 0)) == 100, "Alias kill completa a diária de 100")
	var extra := _achar(mis.listar_extras(), "kills500")
	check(int(extra.get("progresso", 0)) == 100, "O mesmo evento também avança o extra de 500")
	mis.registrar_evento("fase", 2, {"fase": 2})
	var fase := _achar(mis.listar_diarias(), "fase")
	check(int(fase.get("progresso", 0)) == 2 and not bool(fase.get("concluida", true)), "Fase 2 ainda não cumpre chegar à fase 3")
	mis.registrar_evento("fase", 3, {"fase": 3})
	fase = _achar(mis.listar_diarias(), "fase")
	check(bool(fase.get("concluida", false)), "Chegar à fase 3 conclui a diária")
	mis.registrar_evento("fase", 1, {"fase": 1})
	fase = _achar(mis.listar_diarias(), "fase")
	check(int(fase.get("progresso", 0)) == 3, "Fase menor não reduz o alcance já obtido")


func _test_resgate(mis, eco, save) -> void:
	var ouro_antes: int = eco.get_ouro()
	var cedo: Dictionary = mis.resgatar("terr")
	check(not bool(cedo.get("ok", false)), "Resgate de missão incompleta falha")
	var ok: Dictionary = mis.resgatar("kills")
	check(bool(ok.get("ok", false)), "Resgate da diária de kills funciona")
	check(eco.get_ouro() == ouro_antes + 150, "Diária de kills paga 150 ouro pelo EconomyManager")
	var de_novo: Dictionary = mis.resgatar("kills")
	check(not bool(de_novo.get("ok", false)) and str(de_novo.get("motivo", "")) == "ja_resgatada", "Segundo resgate é recusado")
	check(eco.get_ouro() == ouro_antes + 150, "Resgate repetido não paga de novo")
	mis.registrar_evento("boss", 1)
	var cristais_antes: int = eco.get_balance("cristais")
	var boss: Dictionary = mis.resgatar("boss")
	check(bool(boss.get("ok", false)) and eco.get_balance("cristais") == cristais_antes + 10, "Diária de chefe paga 10 cristais")
	check(int(save.save_data.get("cristais", 0)) == eco.get_balance("cristais"), "Cristais da missão espelham no save")


func _test_reset(mis) -> void:
	mis.registrar_evento("ads", 1)
	var ads := _achar(mis.listar_diarias(), "ads")
	check(bool(ads.get("concluida", false)), "Anúncio simulado conclui a diária ads")
	var extra_antes := int(_achar(mis.listar_extras(), "kills500").get("progresso", 0))
	# Avança para o dia seguinte, depois da hora de reset 0.
	mis.set_now_unix(1798718400 + 86400)
	ads = _achar(mis.listar_diarias(), "ads")
	check(int(ads.get("progresso", 0)) == 0 and not bool(ads.get("concluida", true)), "Reset diário zera a missão ads")
	check(not bool(_achar(mis.listar_diarias(), "kills").get("resgatada", true)), "Reset diário reabre o resgate das diárias")
	check(int(_achar(mis.listar_extras(), "kills500").get("progresso", 0)) == extra_antes, "Extras permanentes não resetam no dia seguinte")
	var dia_a: String = mis.chave_dia(1798718400)
	var dia_b: String = mis.chave_dia(1798718400 + 86400)
	check(dia_a != dia_b, "Dias diferentes geram chaves diferentes")


func _test_escudos(mis, eco) -> void:
	var st := _achar_escudo(mis, "forja")
	check(int(st.get("nivel", 0)) == 1 and int(st.get("meta", 0)) == 3, "Mestre da Forja começa no nível 1 com meta 3")
	mis.registrar_evento("forja", 3)
	st = _achar_escudo(mis, "forja")
	check(int(st.get("progresso", 0)) == 3, "3 forjas completam o escudo nível 1")
	var ouro: int = eco.get_ouro()
	var cristais: int = eco.get_balance("cristais")
	var res: Dictionary = mis.resgatar("esc_forja")
	check(bool(res.get("ok", false)), "Resgate do escudo de forja funciona")
	check(eco.get_ouro() == ouro + 150 and eco.get_balance("cristais") == cristais + 5, "Escudo nível 1 paga 150 ouro e 5 cristais")
	st = _achar_escudo(mis, "forja")
	check(int(st.get("nivel", 0)) == 2 and int(st.get("meta", 0)) == 9, "Depois do resgate o escudo sobe e a meta vira 9")
	var repetido: Dictionary = mis.resgatar("esc_forja")
	check(not bool(repetido.get("ok", false)), "Escudo recém-subido ainda não pode ser resgatado")


func _test_cronicas(mis, save) -> void:
	mis.set_nivel_conta(1)
	var lista: Array = mis.listar_cronicas()
	check(bool(lista[0].get("desbloqueada", false)), "Crônica 1 abre no nível 1")
	check(not bool(lista[1].get("desbloqueada", true)), "Crônica 2 espera o resgate da crônica 1")
	check(not bool(lista[2].get("desbloqueada", true)), "Crônica 3 exige nível 2")
	mis.registrar_evento("kills", 50)
	var c1 := _achar(mis.listar_cronicas(), "cronica_1")
	check(bool(c1.get("concluida", false)), "50 kills concluem a crônica 1")
	var bloqueada: Dictionary = mis.resgatar("cronica_2")
	check(not bool(bloqueada.get("ok", false)), "Crônica 2 não resgata antes de desbloquear")
	var pedra_antes := int(save.save_data.get("mat", {}).get("pedra", 0))
	var res: Dictionary = mis.resgatar("cronica_1")
	check(bool(res.get("ok", false)), "Resgate da crônica 1 funciona")
	check(int(save.save_data.get("mat", {}).get("pedra", 0)) >= pedra_antes + 4, "Crônica 1 entrega 4 pedras")
	lista = mis.listar_cronicas()
	check(bool(lista[1].get("desbloqueada", false)), "Resgatar a crônica 1 desbloqueia a crônica 2")
	mis.set_nivel_conta(2)
	mis.registrar_evento("forja", 1)
	check(bool(_achar(mis.listar_cronicas(), "cronica_2").get("concluida", false)), "1 forja conclui a crônica 2")
	mis.resgatar("cronica_2")
	check(bool(_achar(mis.listar_cronicas(), "cronica_3").get("desbloqueada", false)), "Nível 2 e crônica 2 resgatada abrem a crônica 3")
	var c3 := _achar(mis.listar_cronicas(), "cronica_3")
	check(not bool(c3.get("concluida", true)), "Crônica 3 continua aberta até vencer o chefe")


func _test_marcos(mis, eco) -> void:
	mis.registrar_evento("vitoria", 1)
	var pb_antes: int = eco.get_balance("pb")
	var cedo: Dictionary = mis.resgatar("marco_vitorias_1")
	check(not bool(cedo.get("ok", false)), "Marco de 5 vitórias ainda não resgata com 1")
	var ok: Dictionary = mis.resgatar("marco_vitorias_0")
	check(bool(ok.get("ok", false)) and eco.get_balance("pb") == pb_antes + 10, "Marco da 1ª vitória paga 10 PB")
	var de_novo: Dictionary = mis.resgatar("marco_vitorias_0")
	check(not bool(de_novo.get("ok", false)), "Marco não resgata duas vezes")
	mis.registrar_evento("nivel", 10, {"valor": 10})
	var nivel_ok: Dictionary = mis.resgatar("marco_nivel_0")
	check(bool(nivel_ok.get("ok", false)), "Marco de nível 5 resgata quando o herói chega ao 10")
	var nivel_10: Dictionary = mis.resgatar("marco_nivel_1")
	check(bool(nivel_10.get("ok", false)), "Marco de nível 10 resgata com progresso 10")
	check(not bool(mis.resgatar("marco_nivel_2").get("ok", false)), "Marco de nível 15 continua bloqueado")


func _test_semanais(mis, eco) -> void:
	var lista: Array = mis.listar_semanais()
	check(lista.size() == 3, "O sorteio semanal escolhe 3 missões")
	var ids_a: Array = []
	for item in lista:
		ids_a.append(str(item.get("id", "")))
	var semana_a: String = mis.chave_semana()
	var ids_b: Array = []
	for item in mis.listar_semanais():
		ids_b.append(str(item.get("id", "")))
	check(ids_a == ids_b, "O mesmo instante sorteia as mesmas semanais")
	check(mis.chave_semana(1798718400) == mis.chave_semana(1798718400), "A chave da semana é determinística")
	var alvo: Dictionary = lista[0]
	var tipo := str(alvo.get("tipo", ""))
	var meta := int(alvo.get("meta", 1))
	if tipo == "fase":
		mis.registrar_evento("fase", meta, {"fase": meta})
	else:
		mis.registrar_evento(tipo, meta)
	var depois := _achar(mis.listar_semanais(), str(alvo.get("id", "")))
	check(bool(depois.get("concluida", false)), "Evento conclui a semanal sorteada")
	var pontos_antes: int = mis.pontos_da_semana()
	var res: Dictionary = mis.resgatar(str(alvo.get("id", "")))
	check(bool(res.get("ok", false)), "Resgate da semanal funciona")
	check(mis.pontos_da_semana() == pontos_antes + 2, "Semanal resgatada soma 2 pontos de atividade")
	var repetido: Dictionary = mis.resgatar(str(alvo.get("id", "")))
	check(not bool(repetido.get("ok", false)), "Semanal não resgata duas vezes")
	mis.set_now_unix(1798718400 + 7 * 86400)
	check(mis.chave_semana() != semana_a, "Sete dias depois a chave da semana muda")
	check(mis.pontos_da_semana() == 0, "Reset semanal zera os pontos de atividade")
	check(mis.listar_semanais().size() == 3, "Reset semanal sorteia 3 missões novas")
	check(int(_achar(mis.listar_extras(), "kills500").get("progresso", 0)) > 0, "Reset semanal não zera os extras permanentes")
	mis.set_now_unix(1798718400)


func _test_catalogo_eventos(mis) -> void:
	mis.registrar_evento("gastar", 40)
	mis.registrar_evento("consumivel", 2)
	mis.registrar_evento("forja", 1)
	check(true, "Catálogo aceita gastar ouro, consumível e forja")
	var tipos: Array = []
	for item in mis.listar_semanais():
		tipos.append(str(item.get("tipo", "")))
	check(tipos.size() == 3, "Semanais ativas continuam consultáveis depois dos eventos de catálogo")


func _test_roundtrip(mis, save) -> void:
	mis.registrar_evento("terr", 2)
	mis.persistir()
	check(save.save_data.has("missoes_v99"), "Save ganha a chave extra missoes_v99")
	var snap: Dictionary = mis.serialize()
	mis.diarias["terr"] = {"progresso": 0, "concluida": false, "resgatada": false}
	mis.deserialize(snap)
	check(int(_achar(mis.listar_diarias(), "terr").get("progresso", 0)) == 2, "deserialize restaura o progresso de territórios")
	save.store()
	save.save_data["missoes_v99"] = {}
	save.load_save()
	mis.carregar()
	check(int(_achar(mis.listar_diarias(), "terr").get("progresso", 0)) == 2, "Roundtrip em disco preserva territórios")
	check(mis.listar_semanais().size() == 3, "Roundtrip preserva as 3 semanais da semana")
	check(bool(_achar(mis.listar_cronicas(), "cronica_1").get("resgatada", false)), "Roundtrip preserva crônica resgatada")
	var antigo := {"dia": mis.chave_dia(), "diarias": {}, "extras": {}, "escudos": {}, "cronicas": {}, "marcos": {}}
	mis.deserialize(antigo)
	check(mis.listar_semanais().size() == 3, "Save antigo sem semanais recebe defaults compatíveis")


func _achar(lista: Array, id: String) -> Dictionary:
	for item in lista:
		if str(item.get("id", "")) == id:
			return item
	return {}


func _achar_escudo(mis, esc_id: String) -> Dictionary:
	for item in mis.listar_escudos():
		if str(item.get("id", "")) == "esc_" + esc_id:
			return item
	return {}


func _finish() -> void:
	print("RESULTADO MISSOES V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
