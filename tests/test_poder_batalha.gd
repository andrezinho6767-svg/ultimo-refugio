extends SceneTree
# Testes do PoderBatalha — valores da seção 8.1.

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
	var trajes: Node = load("res://scripts/systems/TrajesManager.gd").obter()
	var poder: Node = load("res://scripts/systems/PoderBatalha.gd").obter()
	check(save != null and eco != null and poder != null, "Autoloads e PoderBatalha disponíveis")
	if save == null or eco == null or poder == null:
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
	trajes.configurar(save, eco)
	trajes.set_auto_store(false)
	trajes.reset_estado()
	poder.configurar(save, eco, arvore, trajes)
	poder.set_auto_store(false)
	poder.reset_estado()

	var pesos: Dictionary = poder.config.get("pesos", {})
	check(int(pesos.get("mais", 0)) == 65, "PB_PESO_MAIS == 65")
	check(int(pesos.get("qualidade", 0)) == 10, "PB_PESO_QUALIDADE == 10")
	check(int(pesos.get("grau_gema", 0)) == 7, "PB_PESO_GRAU_GEMA == 7")
	check(int(pesos.get("nivel", 0)) == 6, "PB_PESO_NIVEL == 6")
	check(int(pesos.get("arvore", 0)) == 4, "PB_PESO_ARVORE == 4")
	check(int(pesos.get("bonus", 0)) == 8, "PB_PESO_BONUS == 8")
	var soma_pesos := 0
	for v in pesos.values():
		soma_pesos += int(v)
	check(soma_pesos == 100, "Soma dos pesos == 100")
	check(int(poder.config.get("teto", 0)) == 50000000, "Teto == 50.000.000")
	check(int(poder.config.get("nivel_max", 0)) == 100, "PB_NIVEL_MAX == 100")
	check(int(poder.config.get("arvore_max", 0)) == 90, "PB_ARVORE_MAX == 90")
	check(int(poder.config.get("bonus_referencia", 0)) == 2000, "PB_BONUS_REFERENCIA == 2000")

	save.save_data["nivel"] = 1
	save.save_data["eq"] = {}
	save.save_data["arvore_linhagem"] = {}
	var p_min: int = poder.calcular(save)
	var esp_min := int(round(1.0 + 49999999.0 * (6.0 * (1.0 / 100.0)) / 100.0))
	check(p_min == esp_min, "Poder base nível 1 sem equipamento bate com a fórmula (%d == %d)" % [p_min, esp_min])

	check(poder.pb_ganho_vitoria() == 2, "PB_VITORIA == 2")
	check(poder.pb_ganho_arena() == 5, "PB_ARENA == 5")
	check(poder.pb_ganho_chefe(1) == 100, "PB_CHEFE_MIN == 100 no poder 1")
	check(poder.pb_ganho_chefe(50000000) == 2000, "PB_CHEFE_MAX == 2000 no poder 50M")
	var pb_mid: int = poder.pb_ganho_chefe(25000000)
	check(pb_mid > 100 and pb_mid < 2000, "Curva de PB de chefe interpola (%d)" % pb_mid)

	poder.set_dia_override("2026-12-31")
	eco.spend("cristais", eco.get_balance("cristais"), "zerar")
	check(not bool(poder.comprar_caixa_batalha(save).get("ok", true)), "Caixa de Batalha recusa sem cristais")
	eco.add("cristais", 100, "teste_caixa")
	var pb_antes: int = eco.get_balance("pb")
	for i in range(3):
		var r_cx: Dictionary = poder.comprar_caixa_batalha(save)
		check(bool(r_cx.get("ok", false)) and int(r_cx.get("pb_ganho", 0)) == 10, "Caixa de Batalha compra #%d entrega 10 PB" % (i + 1))
	check(eco.get_balance("pb") == pb_antes + 30, "3 caixas entregaram 30 PB")
	check(eco.get_balance("cristais") == 40, "3 caixas custaram exatamente 60 cristais")
	var r_lim: Dictionary = poder.comprar_caixa_batalha(save)
	check(not bool(r_lim.get("ok", true)) and str(r_lim.get("motivo", "")) == "limite_diario", "4ª compra no mesmo dia bloqueada")

	poder.deserialize(-50, save)
	check(poder.poder_atual() >= 1, "Deserialize recalcula quando valor <= 0")
	poder.deserialize(999999999, save)
	check(poder.poder_atual() == 50000000, "Deserialize limita poder ao teto 50.000.000")
	poder.deserialize("lixo", save)
	check(poder.poder_atual() >= 1 and poder.poder_atual() <= 50000000, "Deserialize tolera valor não numérico")

	save.save_data = orig
	eco.reload_from_save()
	eco.set_auto_store(true)
	arvore.set_auto_store(true)
	trajes.set_auto_store(true)
	poder.set_auto_store(true)
	_finish()


func _finish() -> void:
	print("RESULTADO UNIT PODER BATALHA: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
