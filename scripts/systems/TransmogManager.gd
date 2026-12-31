extends Node
## Transmogrificação — persistência do estilo visual por slot.
## O mapa v99 não lista estilos; os IDs abaixo são o conjunto conhecido do sistema.
## Sem autoload: TransmogManager.obter().
##
## Persistência: save.transmog_estilo (Dictionary slot -> estilo).

signal transmog_mudou(slot: String, estilo: String)

const _SELF_PATH := "res://scripts/systems/TransmogManager.gd"
const ESTILO_PADRAO := "padrao"
const ESTILOS: Array[String] = ["padrao", "classico", "dourado", "sombrio", "celestial"]
const SLOTS: Array[String] = [
	"capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira", "botas",
	"acessorio", "asas", "montaria", "reliquia", "mascote", "cinto", "luvas",
	"orbe", "tomo", "totem",
]

static var _instancia = null
var _save_override: Node = null


static func obter() -> Node:
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("TransmogManager")
		if n != null and n.get_script() == load(_SELF_PATH):
			_instancia = n
			return _instancia
	_instancia = load(_SELF_PATH).new()
	return _instancia


func configurar(save_ref: Node = null) -> void:
	_save_override = save_ref


func estilos_conhecidos() -> Array:
	var out: Array = []
	for e in ESTILOS:
		out.append(e)
	return out


func slots_conhecidos() -> Array:
	var out: Array = []
	for s in SLOTS:
		out.append(s)
	return out


func estado_padrao() -> Dictionary:
	var out: Dictionary = {}
	for slot in SLOTS:
		out[slot] = ESTILO_PADRAO
	return out


func get_todos() -> Dictionary:
	return serialize()


func get_estilo(slot: String) -> String:
	var bloco := serialize()
	return str(bloco.get(slot, ESTILO_PADRAO))


func set_estilo(slot: String, estilo: String) -> Dictionary:
	if not SLOTS.has(slot):
		return {"ok": false, "motivo": "slot_invalido"}
	if not ESTILOS.has(estilo):
		return {"ok": false, "motivo": "estilo_invalido"}
	var save := _save()
	if save == null or not (save.get("save_data") is Dictionary):
		return {"ok": false, "motivo": "sem_save"}
	var bloco := serialize()
	bloco[slot] = estilo
	save.save_data["transmog_estilo"] = bloco
	transmog_mudou.emit(slot, estilo)
	if save.has_method("store"):
		save.store()
	return {"ok": true, "slot": slot, "estilo": estilo}


func serialize() -> Dictionary:
	var save := _save()
	var raw: Variant = {}
	if save != null and save.get("save_data") is Dictionary:
		raw = save.save_data.get("transmog_estilo", {})
	return _sanitizar(raw)


func deserialize(raw: Variant) -> void:
	var save := _save()
	if save == null or not (save.get("save_data") is Dictionary):
		return
	save.save_data["transmog_estilo"] = _sanitizar(raw)


func reset_estado() -> void:
	var save := _save()
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["transmog_estilo"] = estado_padrao()


func _sanitizar(raw: Variant) -> Dictionary:
	var out := estado_padrao()
	if raw is String:
		var estilo := str(raw)
		if ESTILOS.has(estilo):
			for slot in SLOTS:
				out[slot] = estilo
		return out
	if not (raw is Dictionary):
		return out
	for slot in raw:
		var key := str(slot)
		if not SLOTS.has(key):
			continue
		var estilo := str((raw as Dictionary)[slot])
		if ESTILOS.has(estilo):
			out[key] = estilo
	return out


func _save() -> Node:
	if _save_override != null:
		return _save_override
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null and t.root != null else null
