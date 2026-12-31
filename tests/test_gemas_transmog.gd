extends SceneTree
# Round-trip de save.gemas_por_grau e save.transmog_estilo, inclusive save antigo.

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


func _gravar_raw(path: String, txt: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	var forge := root.get_node_or_null("ForgeSys")
	check(save != null and forge != null, "SaveManager e ForgeSys presentes")
	if save == null or forge == null:
		_finish()
		return

	var orig_txt := ""
	var tinha := FileAccess.file_exists(save.SAVE_PATH)
	if tinha:
		var f0 := FileAccess.open(save.SAVE_PATH, FileAccess.READ)
		if f0 != null:
			orig_txt = f0.get_as_text()
			f0.close()

	var transmog: Node = load("res://scripts/systems/TransmogManager.gd").obter()
	transmog.configurar(save)

	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	save.save_data["gem"] = {"dragao": 2, "fenix": 1, "tartaruga": 0, "furia": 4}
	save.save_data["gemas_por_grau"] = {}
	forge.deserialize_gemas_por_grau({})
	var bloco: Dictionary = forge.get_gemas_por_grau()
	check(int(bloco.get("dragao", {}).get("0", -1)) == 2, "Save antigo migra dragao para grau 0")
	check(int(bloco.get("furia", {}).get("0", -1)) == 4, "Save antigo migra furia para grau 0")
	check(int(bloco.get("fenix", {}).get("1", -1)) == 0, "Grau 1 começa zerado na migração")
	check(forge.get_gema_por_grau("dragao", 0) == 2, "Getter público lê gema por grau")

	save.save_data["gemas_por_grau"] = {
		"dragao": {"0": 1, "1": 2, "2": 3},
		"fenix": {"0": 0, "1": 1, "2": 0},
		"tartaruga": {"0": 5, "1": 0, "2": 1},
		"furia": {"0": 0, "1": 0, "2": 2},
	}
	forge.deserialize_gemas_por_grau(save.save_data["gemas_por_grau"])
	transmog.set_estilo("arma", "dourado")
	transmog.set_estilo("capacete", "celestial")
	save.store()

	transmog.reset_estado()
	forge.deserialize_gemas_por_grau({"dragao": {"0": 0, "1": 0, "2": 0}})
	save.load_save()
	var depois: Dictionary = forge.get_gemas_por_grau()
	check(int(depois.get("dragao", {}).get("1", 0)) == 2 and int(depois.get("dragao", {}).get("2", 0)) == 3, "Round-trip preserva gemas_por_grau")
	check(transmog.get_estilo("arma") == "dourado" and transmog.get_estilo("capacete") == "celestial", "Round-trip preserva transmog_estilo")

	var antigo := {"versao": 3, "classe": "warrior", "gem": {"dragao": 3, "fenix": 0, "tartaruga": 1, "furia": 0}}
	_gravar_raw(save.SAVE_PATH, JSON.stringify(antigo))
	save.load_save()
	check(save.save_data.has("gemas_por_grau"), "Save antigo ganha chave gemas_por_grau")
	check(int(forge.get_gema_por_grau("dragao", 0)) == 3, "Save antigo sem gemas_por_grau migra save.gem")
	check(transmog.get_estilo("arma") == "padrao", "Save antigo recebe transmog padrão")

	_gravar_raw(save.SAVE_PATH, JSON.stringify({
		"versao": 4,
		"gemas_por_grau": "ruim",
		"transmog_estilo": ["x"],
		"gem": {"dragao": 1, "fenix": 0, "tartaruga": 0, "furia": 0},
	}))
	save.load_save()
	check(save.save_data["gemas_por_grau"] is Dictionary, "gemas_por_grau malformado cai para dicionário")
	check(transmog.get_estilo("arma") == "padrao", "transmog malformado cai para padrão")
	check(not bool(transmog.set_estilo("arma", "inexistente").get("ok", true)), "Estilo desconhecido é recusado")
	check(not bool(transmog.set_estilo("slot_fake", "padrao").get("ok", true)), "Slot desconhecido é recusado")

	if tinha:
		_gravar_raw(save.SAVE_PATH, orig_txt)
		save.load_save()
	_finish()


func _finish() -> void:
	print("RESULTADO GEMAS TRANSMOG: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
