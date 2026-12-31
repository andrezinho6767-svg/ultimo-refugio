extends SceneTree
# Metamorfose — seção 1.3 e persistência save.metamorfose.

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
	var meta: Node = load("res://scripts/systems/MetamorfoseManager.gd").obter()
	check(save != null and meta != null, "SaveManager e MetamorfoseManager disponíveis")
	if save == null or meta == null:
		_finish()
		return
	save.save_data = save.DEFAULTS.duplicate(true)
	save.save_data["classe"] = "warrior"
	meta.configurar(save)
	meta.reset_estado()
	check(absf(float(meta.FURIA_MAX) - 100.0) < 0.001, "Fúria máxima == 100")
	check(absf(float(meta.DURACAO_SEG) - 10.0) < 0.001, "Duração == 10 s")
	check(absf(float(meta.CURA_PCT) - 0.30) < 0.001, "Cura == 30%")
	check(absf(meta.calcular_cura(200.0) - 60.0) < 0.01, "Cura 30% de 200 == 60")
	meta.adicionar_furia(40.0)
	check(absf(meta.furia - 40.0) < 0.01, "adicionar_furia acumula")
	check(not bool(meta.ativar().get("ok", true)), "Não ativa com fúria < 100")
	save.save_data["eq"] = {"arma": {"classe": "warrior", "evo": 2}}
	meta.adicionar_furia(60.0)
	var res: Dictionary = meta.ativar(save)
	check(bool(res.get("ok", false)) and str(res.get("forma", {}).get("nome", "")) == "Fênix Ancestral", "evo 2 ativa Fênix Ancestral")
	check(absf(meta.mult_dano() - 2.5) < 0.001 and absf(meta.mult_vel() - 1.35) < 0.001, "Multiplicadores evo 2")
	var bloco: Dictionary = meta.serialize()
	meta.reset_estado()
	meta.deserialize(bloco)
	check(meta.ativa and absf(meta.mult_dano() - 2.5) < 0.001, "Deserialize restaura metamorfose ativa")
	meta.deserialize("ruim")
	check(not meta.ativa and absf(meta.furia) < 0.01, "Deserialize malformado volta ao padrão")
	_finish()


func _finish() -> void:
	print("RESULTADO METAMORFOSE: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
