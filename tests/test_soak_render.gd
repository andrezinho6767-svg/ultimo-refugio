extends SceneTree
# Teste de estabilidade prolongada (soak) renderizado em X11/OpenGL3 — combate contínuo
# com trocas periódicas de cena (Combate <-> Lobby), monitorando contagem de nós,
# nós órfãos, memória estática (OS.get_static_memory_usage) e FPS (início/meio/fim).

var soak_seconds: float = 610.0
var target_switches: int = 16
var ticks: int = 0
var switches: int = 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--secs="):
			soak_seconds = float(arg.substr(7))
		elif arg.begins_with("--switches="):
			target_switches = int(arg.substr(11))
	call_deferred("_run")

func _run() -> void:
	var save := root.get_node("SaveManager")
	save.save_data["tutorial_visto"] = true
	save.save_data["nivel"] = 5
	save.save_data["ouro"] = 500
	save.store()
	var flow := root.get_node("GameFlow")
	flow.start_endless()
	change_scene_to_file("res://scenes/combat/Combat.tscn")
	for _i in 10:
		await process_frame

	var switch_interval_ms := maxi(5000, int((soak_seconds * 1000.0) / float(maxi(1, target_switches + 1))))
	var t0 := Time.get_ticks_msec()
	var last_switch := t0
	var mid_ms := int(soak_seconds * 500.0)
	var mid_captured := false
	var base_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var base_mem := float(OS.get_static_memory_usage())
	var base_fps := float(Engine.get_frames_per_second())
	var mid_nodes := base_nodes
	var mid_orphans := base_orphans
	var mid_mem := base_mem
	var mid_fps := base_fps
	var max_orphans := base_orphans
	var samples: Array[String] = []

	while (Time.get_ticks_msec() - t0) < int(soak_seconds * 1000.0) or switches < target_switches:
		await process_frame
		ticks += 1
		var elapsed_ms := Time.get_ticks_msec() - t0
		if not mid_captured and elapsed_ms >= mid_ms:
			mid_captured = true
			mid_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			mid_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			mid_mem = float(OS.get_static_memory_usage())
			mid_fps = float(Engine.get_frames_per_second())

		var players := get_nodes_in_group("player")
		if not players.is_empty() and is_instance_valid(players[0]):
			var p = players[0]
			if "health" in p and p.health < p.max_health * 0.6:
				p.health = p.max_health
			if ticks % 10 == 0 and p.has_method("basic_attack"):
				p.basic_attack()
			if ticks % 24 == 0 and p.has_method("use_class_skill"):
				p.use_class_skill(ticks % 3)
			if ticks % 36 == 0 and p.has_method("dodge"):
				p.dodge()
			if ticks % 60 == 0 and root.has_node("Consumables"):
				root.get_node("Consumables").use_mana_potion()

		if Time.get_ticks_msec() - last_switch >= switch_interval_ms:
			switches += 1
			paused = false
			change_scene_to_file("res://scenes/lobby/Lobby.tscn")
			for _j in 4:
				await process_frame
			change_scene_to_file("res://scenes/combat/Combat.tscn")
			for _j in 6:
				await process_frame
			last_switch = Time.get_ticks_msec()
			var nc := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var orph := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			var mem_mb := float(OS.get_static_memory_usage()) / 1048576.0
			var fps := float(Engine.get_frames_per_second())
			max_orphans = maxi(max_orphans, orph)
			samples.append("sw%d:t=%.0fs,nodes=%d,orph=%d,mem=%.1fMB,fps=%.0f" % [switches, float(Time.get_ticks_msec() - t0) / 1000.0, nc, orph, mem_mb, fps])

		if (Time.get_ticks_msec() - t0) > int((soak_seconds + 60.0) * 1000.0):
			break

	var final_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var final_mem := float(OS.get_static_memory_usage())
	var final_fps := float(Engine.get_frames_per_second())
	var dur := (Time.get_ticks_msec() - t0) / 1000.0
	var mem_growth_mb := (final_mem - base_mem) / 1048576.0
	var node_growth := final_nodes - base_nodes
	var orphan_growth := final_orphans - base_orphans
	print("SOAK_SAMPLES: " + " | ".join(samples))
	print("SOAK_TIMELINE: START(nodes=%d,orph=%d,mem=%.1fMB,fps=%.0f) -> MID(nodes=%d,orph=%d,mem=%.1fMB,fps=%.0f) -> END(nodes=%d,orph=%d,mem=%.1fMB,fps=%.0f)" % [
		base_nodes, base_orphans, base_mem / 1048576.0, base_fps,
		mid_nodes, mid_orphans, mid_mem / 1048576.0, mid_fps,
		final_nodes, final_orphans, final_mem / 1048576.0, final_fps
	])
	print("SOAK_METRICS: base_nodes=%d final_nodes=%d (delta=%d) base_orphans=%d final_orphans=%d (delta=%d max=%d) mem_delta=%.2fMB" % [
		base_nodes, final_nodes, node_growth, base_orphans, final_orphans, orphan_growth, max_orphans, mem_growth_mb
	])
	if orphan_growth > 40 or node_growth > 250 or mem_growth_mb > 180.0:
		print("SOAK_FAIL: crescimento anormal detectado")
		quit(1)
		return
	print("SOAK_OK: %.1fs, %d frames, %d scene_switches, orphans_delta=%d, mem_delta=%.2fMB" % [
		dur, ticks, switches, orphan_growth, mem_growth_mb
	])
	quit(0)
