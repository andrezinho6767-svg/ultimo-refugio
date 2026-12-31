extends SceneTree
# Garante parse e carga dos autoloads ForgeSys e LoteriaManager.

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


func _checar_script(path: String) -> bool:
	var scr: Variant = load(path)
	if scr == null:
		return false
	if scr is GDScript:
		return (scr as GDScript).can_instantiate()
	return true


func _run() -> void:
	check(_checar_script("res://scripts/systems/ForgeManager.gd"), "ForgeManager.gd parseia e instancia")
	check(_checar_script("res://scripts/systems/LoteriaManager.gd"), "LoteriaManager.gd parseia e instancia")
	var forge := root.get_node_or_null("ForgeSys")
	var lot := root.get_node_or_null("LoteriaManager")
	check(forge != null, "Autoload ForgeSys carregou")
	check(lot != null, "Autoload LoteriaManager carregou")
	check(forge != null and forge.get_script() == load("res://scripts/systems/ForgeManager.gd"), "ForgeSys usa ForgeManager.gd")
	check(lot != null and lot.get_script() == load("res://scripts/systems/LoteriaManager.gd"), "LoteriaManager autoload usa o script correto")
	print("RESULTADO PARSE FORJA LOTERIA: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
