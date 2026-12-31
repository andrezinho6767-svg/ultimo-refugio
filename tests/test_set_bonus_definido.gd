extends SceneTree
# SetBonusDefinido — regra 2.4 e persistência.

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
	var sd: Node = load("res://scripts/systems/SetBonusDefinido.gd").obter()
	check(save != null and sd != null, "SetBonusDefinido disponível")
	sd.configurar(save)
	sd.reset_estado()
	var eq := {
		"arma": {"r": 5, "evo": 1},
		"armadura": {"r": 5, "evo": 1},
		"botas": {"r": 5, "evo": 1},
		"anel": {"r": 3, "evo": 0},
		"colar": {"r": 3, "evo": 0},
	}
	var res: Dictionary = sd.calcular_estado(eq, save)
	check(int(res.get("produto", 0)) == 18 and int(res.get("raridade", 0)) == 6 and int(res.get("tier", 0)) == 3, "Maior produto 3×6=18 vence 5×3=15")
	var stats: Dictionary = sd.aplicar_em_stats({"atk": 100, "def": 10, "vida": 50}, eq, save)
	check(float(stats.get("atk", 0)) > 100.0, "Bônus de set altera atk")
	var blob: Dictionary = sd.serialize(save)
	sd.reset_estado()
	sd.deserialize(blob, save)
	check(sd.estado_atual() is Dictionary, "Deserialize aceita bloco salvo")
	sd.deserialize("ruim", save)
	check(sd.estado_atual() is Dictionary, "Deserialize malformado não quebra")
	print("RESULTADO SET BONUS DEFINIDO: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
