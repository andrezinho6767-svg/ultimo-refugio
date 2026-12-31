extends SceneTree
# Testes da ArvoreLinhagem — valores da seção 8.2.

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
	var arvore: Node = load("res://scripts/systems/ArvoreLinhagem.gd").obter()
	check(save != null and eco != null and arvore != null, "Autoloads e ArvoreLinhagem disponíveis")
	if save == null or eco == null or arvore == null:
		_finish()
		return

	var orig: Dictionary = save.save_data.duplicate(true)
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eco.set_auto_store(false)
	eco.reset_economy()
	arvore.configurar(save, eco)
	arvore.set_auto_store(false)
	arvore.reset_estado()

	var lista: Array = arvore.listar_nos()
	check(lista.size() == 10, "Exatamente 10 nós na Árvore da Linhagem")
	check(arvore.pb_custo_base == 5, "PB_CUSTO_BASE == 5")

	var esperado := {
		"raiz": {"nome": "Sobrevivente", "pai": "", "max": 10, "ganho": 0.02, "atributo": "hp"},
		"forca": {"nome": "Força", "pai": "raiz", "max": 10, "ganho": 0.03, "atributo": "dmg"},
		"vigor": {"nome": "Vigor", "pai": "raiz", "max": 10, "ganho": 0.04, "atributo": "hp"},
		"agil": {"nome": "Agilidade", "pai": "raiz", "max": 10, "ganho": 0.02, "atributo": "v"},
		"olho": {"nome": "Precisão", "pai": "forca", "max": 10, "ganho": 0.01, "atributo": "crit"},
		"furia": {"nome": "Fúria", "pai": "forca", "max": 10, "ganho": 0.05, "atributo": "critx"},
		"cura": {"nome": "Cura", "pai": "vigor", "max": 5, "ganho": 0.4, "atributo": "regen"},
		"pele": {"nome": "Fortaleza", "pai": "vigor", "max": 10, "ganho": 0.03, "atributo": "hp"},
		"passo": {"nome": "Passo leve", "pai": "agil", "max": 5, "ganho": 0.02, "atributo": "v"},
		"mira": {"nome": "Golpe certo", "pai": "agil", "max": 10, "ganho": 0.02, "atributo": "dmg"},
	}
	var soma_max := 0
	for id in esperado:
		var def: Dictionary = arvore.no_def(id)
		var esp: Dictionary = esperado[id]
		soma_max += int(def.get("max", 0))
		var ok_no := (
			str(def.get("nome", "")) == str(esp["nome"])
			and str(def.get("pai", "")) == str(esp["pai"])
			and int(def.get("max", 0)) == int(esp["max"])
			and absf(float(def.get("ganho", 0.0)) - float(esp["ganho"])) < 0.0001
			and str(def.get("atributo", "")) == str(esp["atributo"])
		)
		check(ok_no, "Definição exata do nó " + id)
	check(soma_max == 90, "Soma dos níveis máximos dos 10 nós == 90")

	check(arvore.custo_proximo("raiz") == 5, "Custo 0->1 == 5 PB")
	var r_sem: Dictionary = arvore.upar("raiz")
	check(not bool(r_sem.get("ok", true)) and str(r_sem.get("motivo", "")) == "faltam_pb", "Recusa upar sem PB")

	eco.add("pb", 500, "teste_arvore")
	var r_filho: Dictionary = arvore.upar("forca")
	check(not bool(r_filho.get("ok", true)) and str(r_filho.get("motivo", "")) == "pai_nao_desbloqueado", "Recusa upar filho sem pai nível >= 1")

	var pb0: int = eco.get_balance("pb")
	check(bool(arvore.upar("raiz").get("ok", false)), "Upar raiz 0->1 (5 PB)")
	check(arvore.custo_proximo("raiz") == 10, "Custo 1->2 == 10 PB")
	check(bool(arvore.upar("raiz").get("ok", false)), "Upar raiz 1->2 (10 PB)")
	check(arvore.custo_proximo("raiz") == 15, "Custo 2->3 == 15 PB")
	check(bool(arvore.upar("raiz").get("ok", false)), "Upar raiz 2->3 (15 PB)")
	check(eco.get_balance("pb") == pb0 - 30, "Debitou exatamente 30 PB (5+10+15)")

	check(bool(arvore.upar("forca").get("ok", false)), "forca liberado após raiz >= 1")
	check(bool(arvore.upar("vigor").get("ok", false)), "vigor liberado após raiz >= 1")
	check(bool(arvore.upar("cura").get("ok", false)), "cura liberado após vigor >= 1")
	for _i in range(4):
		check(bool(arvore.upar("cura").get("ok", false)), "Upar cura até nível 5")
	check(arvore.nivel("cura") == 5, "cura atingiu nível máximo 5")
	var r_max: Dictionary = arvore.upar("cura")
	check(not bool(r_max.get("ok", true)) and str(r_max.get("motivo", "")) == "nivel_maximo", "Recusa upar além do máximo")

	var b: Dictionary = arvore.bonus_total()
	check(absf(float(b.get("hp", 0.0)) - 0.10) < 0.0001, "Bônus hp acumulado == +10% (0.10)")
	check(absf(float(b.get("dmg", 0.0)) - 0.03) < 0.0001, "Bônus dmg acumulado == +3% (0.03)")
	check(absf(float(b.get("regen", 0.0)) - 2.0) < 0.0001, "Bônus regen acumulado == +2.0")
	check(arvore.total_niveis() == 10, "total_niveis() == 10")

	arvore.deserialize({"raiz": 99, "cura": 12, "fake": 5, "agil": "x"}, save)
	check(arvore.nivel("raiz") == 10 and arvore.nivel("cura") == 5 and arvore.nivel("agil") == 0, "Deserialize limita níveis ao máximo e descarta inválidos")
	check(not arvore.niveis().has("fake"), "Deserialize descarta IDs inexistentes")
	arvore.deserialize(12345, save)
	check(arvore.niveis().is_empty(), "Deserialize tolera payload corrompido")

	save.save_data = orig
	eco.reload_from_save()
	eco.set_auto_store(true)
	arvore.set_auto_store(true)
	_finish()


func _finish() -> void:
	print("RESULTADO UNIT ARVORE LINHAGEM: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
