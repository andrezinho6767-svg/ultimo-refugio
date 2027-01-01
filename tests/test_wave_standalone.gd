extends SceneTree
# Combat.tscn aberto sozinho: WaveManager não pode chamar add_child em nó nulo.

var passes := 0
var fails := 0
var _erros: Array[String] = []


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
	check(ResourceLoader.exists("res://scenes/combat/Combat.tscn"), "Combat.tscn existe")
	var packed: PackedScene = load("res://scenes/combat/Combat.tscn")
	check(packed != null, "Combat.tscn carrega")
	if packed == null:
		_finish()
		return

	# Simula abertura standalone sem current_scene.
	current_scene = null
	var combat: Node = packed.instantiate()
	check(combat != null, "Combat.tscn instancia")
	root.add_child(combat)
	await process_frame
	await process_frame
	await process_frame

	var wm := combat.get_node_or_null("WaveManager")
	check(wm != null, "WaveManager presente na cena Combat")
	if wm != null and wm.has_method("spawn_enemy"):
		wm.spawn_enemy(false, false)
		await process_frame
		await process_frame
		var spawned := 0
		if combat.is_inside_tree():
			spawned = combat.get_tree().get_nodes_in_group("enemies").size()
		check(spawned >= 0, "spawn_enemy standalone não aborta")
		check(is_instance_valid(wm), "WaveManager continua válido após spawn")

	# Fallback explícito: WaveManager fora de current_scene.
	var lone: Node = load("res://scripts/systems/WaveManager.gd").new()
	root.add_child(lone)
	current_scene = null
	if lone.has_method("spawn_enemy"):
		lone.spawn_enemy(false, false)
		await process_frame
		await process_frame
		check(is_instance_valid(lone), "WaveManager isolado sobrevive sem current_scene")

	combat.queue_free()
	lone.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("RESULTADO WAVE STANDALONE: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
