extends SceneTree
# SistemasIntegracao — kill, vitória, arena, chefe e persistência.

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
	var sist: Node = load("res://scripts/systems/SistemasIntegracao.gd").obter()
	var meta: Node = load("res://scripts/systems/MetamorfoseManager.gd").obter()
	var missoes: Node = load("res://scripts/systems/MissoesManager.gd").obter()
	check(save != null and eco != null and sist != null, "SistemasIntegracao disponível")
	if save == null or eco == null or sist == null:
		_finish()
		return
	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	eco.set_auto_store(false)
	eco.reset_economy()
	sist.configurar(save, eco)
	sist.reset_estado()
	meta.configurar(save)
	meta.reset_estado()
	missoes.configurar(save, eco, root.get_node_or_null("ForgeSys"), false)
	missoes.reset_estado()

	sist.on_kill(3, save)
	check(absf(meta.furia - 15.0) < 0.01, "3 kills geram 15 de fúria")
	check(int(missoes.diarias.get("kills", {}).get("progresso", 0)) == 3, "3 kills avançam missão diária")
	var pb0: int = eco.get_balance("pb")
	sist.on_vitoria(save)
	check(eco.get_balance("pb") == pb0 + 2, "Vitória credita 2 PB")
	sist.on_arena_vitoria(save)
	check(eco.get_balance("pb") == pb0 + 7, "Arena credita 5 PB")
	var chefe: Dictionary = sist.on_chefe_derrotado(save)
	check(int(chefe.get("pb_ganho", 0)) >= 100, "Chefe credita pelo menos 100 PB")
	var bonus: Dictionary = sist.aplicar_todos_bonus(save)
	check(bonus is Dictionary, "aplicar_todos_bonus devolve dicionário")
	var blob: Dictionary = sist.serialize()
	check(int(blob.get("eventos", {}).get("kills", 0)) == 3, "serialize guarda kills")
	sist.reset_estado()
	sist.deserialize(blob)
	check(int(sist.serialize().get("eventos", {}).get("vitorias", 0)) == 1, "deserialize restaura eventos")
	sist.deserialize(12)
	check(int(sist.serialize().get("eventos", {}).get("kills", -1)) == 0, "deserialize malformado zera eventos")
	eco.set_auto_store(true)
	_finish()


func _finish() -> void:
	print("RESULTADO SISTEMAS INTEGRACAO: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
