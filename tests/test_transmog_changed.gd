extends SceneTree
# O sinal transmog_changed grava save.transmog_estilo; o load restaura o estilo.

var passes := 0
var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


class EmissorTransmog:
	extends Node
	signal transmog_changed(classe: String, estilo: String)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	check(save != null, "SaveManager presente")
	if save == null:
		_finish()
		return

	var orig_txt := ""
	var tinha := FileAccess.file_exists(save.SAVE_PATH)
	if tinha:
		var f0 := FileAccess.open(save.SAVE_PATH, FileAccess.READ)
		if f0 != null:
			orig_txt = f0.get_as_text()
			f0.close()

	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()

	var transmog: Node = load("res://scripts/systems/TransmogManager.gd").obter()
	transmog.configurar(save)
	if save.has_method("_ligar_transmog_changed"):
		save._ligar_transmog_changed()

	var emissor := EmissorTransmog.new()
	emissor.name = "TransmogBridge"
	root.add_child(emissor)
	await process_frame
	if transmog.has_method("conectar_emissor"):
		transmog.conectar_emissor(emissor)
	if save.has_method("_conectar_sinal_transmog"):
		save._conectar_sinal_transmog(emissor)

	emissor.transmog_changed.emit("ninja", "Sombra Lunar")
	await process_frame
	var bloco: Dictionary = save.save_data.get("transmog_estilo", {})
	check(str(bloco.get("classe", "")) == "ninja", "transmog_changed grava a classe em save.transmog_estilo")
	check(str(bloco.get("estilo", "")) == "Sombra Lunar", "transmog_changed grava o estilo em save.transmog_estilo")

	save.store()
	save.save_data["transmog_estilo"] = {}
	transmog.reset_estado()
	save.load_save()
	var depois: Dictionary = save.save_data.get("transmog_estilo", {})
	check(str(depois.get("classe", "")) == "ninja", "Load restaura a classe do transmog")
	check(str(depois.get("estilo", "")) == "Sombra Lunar", "Load restaura o estilo do transmog")
	check(str(transmog.serialize().get("classe", "")) == "ninja", "TransmogManager lê a classe restaurada")
	check(str(transmog.serialize().get("estilo", "")) == "Sombra Lunar", "TransmogManager lê o estilo restaurado")

	# Ponte real da UI, quando o boot visual já estiver na árvore.
	var boot_script := load("res://ui/theme/visual_theme_boot.gd")
	if boot_script != null:
		boot_script.ensure(self)
		await process_frame
		var bridge := root.get_node_or_null("VisualThemeBoot/TransmogBridge")
		check(bridge != null and bridge.has_signal("transmog_changed"), "TransmogBridge real expõe transmog_changed")
		if bridge != null and bridge.has_method("aplicar"):
			bridge.aplicar("archer")
			await process_frame
			save.store()
			save.load_save()
			check(str(save.save_data.get("transmog_estilo", {}).get("classe", "")) == "archer", "Ponte real persiste a classe aplicada")

	if tinha:
		var fw := FileAccess.open(save.SAVE_PATH, FileAccess.WRITE)
		if fw != null:
			fw.store_string(orig_txt)
			fw.close()
		save.load_save()
	emissor.queue_free()
	_finish()


func _finish() -> void:
	print("RESULTADO TRANSMOG CHANGED: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
