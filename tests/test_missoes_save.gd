extends SceneTree
# Round-trip de save.missoes_v99 via SaveManager.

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
	var mis: Node = load("res://scripts/systems/MissoesManager.gd").obter()
	check(save != null and mis != null, "MissoesManager disponível")
	if save == null or mis == null:
		_finish()
		return
	var orig := ""
	var tinha := FileAccess.file_exists(save.SAVE_PATH)
	if tinha:
		var f := FileAccess.open(save.SAVE_PATH, FileAccess.READ)
		if f != null:
			orig = f.get_as_text()
			f.close()

	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	mis.configurar(save, eco, root.get_node_or_null("ForgeSys"), false)
	mis.reset_estado()
	mis.registrar_evento("kills", 12)
	mis.registrar_evento("forja", 1)
	save.store()
	mis.reset_estado()
	save.load_save()
	check(int(mis.diarias.get("kills", {}).get("progresso", 0)) == 12, "Round-trip preserva progresso de kills")
	check(save.save_data.get("missoes_v99", {}) is Dictionary, "Save contém missoes_v99")

	var f2 := FileAccess.open(save.SAVE_PATH, FileAccess.WRITE)
	if f2 != null:
		f2.store_string(JSON.stringify({"versao": 3, "classe": "warrior"}))
		f2.close()
	save.load_save()
	check(save.save_data.get("missoes_v99", {}) is Dictionary, "Save antigo inicializa missoes_v99")
	check(int(mis.diarias.get("kills", {}).get("progresso", -1)) == 0, "Save antigo zera progresso diário")

	if tinha:
		var fw := FileAccess.open(save.SAVE_PATH, FileAccess.WRITE)
		if fw != null:
			fw.store_string(orig)
			fw.close()
		save.load_save()
	_finish()


func _finish() -> void:
	print("RESULTADO MISSOES SAVE: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
