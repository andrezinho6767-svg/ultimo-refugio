extends SceneTree
## Confere o diff de atributos do tooltip de comparação.

const Tooltip := preload("res://scripts/ui/TooltipComparacao.gd")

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
	var melhor := {"stats": {"atk": 18, "def": 2}}
	var atual := {"stats": {"atk": 12, "def": 2}}
	var diffs: Array = Tooltip.diferencas(melhor, atual)
	var atk := _achar(diffs, "atk")
	var defesa := _achar(diffs, "def")
	check(str(atk.get("sentido", "")) == "melhor" and float(atk.get("delta", 0)) == 6.0, "Ataque maior conta como melhora")
	check(str(defesa.get("sentido", "")) == "igual", "Defesa igual fica cinza")
	var pior: Array = Tooltip.diferencas({"stats": {"atk": 8}}, atual)
	check(str(_achar(pior, "atk").get("sentido", "")) == "pior", "Ataque menor conta como piora")
	var vazio: Array = Tooltip.diferencas(melhor, {})
	check(str(_achar(vazio, "atk").get("sentido", "")) == "melhor" and float(_achar(vazio, "atk").get("delta", 0)) == 18.0, "Slot vazio trata o atributo como ganho")
	check(Tooltip.resumo(diffs).contains("Poder"), "Resumo mostra o poder total")
	check(Tooltip.bbcode(melhor, atual).contains("▲"), "BBCode da comparação marca a melhora")
	print("RESULT: %d pass, %d fail" % [passes, fails])
	quit(0 if fails == 0 else 1)


func _achar(diffs: Array, chave: String) -> Dictionary:
	for row in diffs:
		if row is Dictionary and str((row as Dictionary).get("chave", "")) == chave:
			return row
	return {}
