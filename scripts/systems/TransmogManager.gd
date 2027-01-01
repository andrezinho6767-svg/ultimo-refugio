extends Node
## Transmogrificação — persistência do estilo visual por slot.
## O mapa v99 não lista estilos; os IDs abaixo são o conjunto conhecido do sistema.
## Sem autoload: TransmogManager.obter().
##
## Persistência: save.transmog_estilo (Dictionary slot -> estilo).
## Contrato da UI (#44/#45): grava classe/estilo da TransmogBridge e, ao carregar,
## chama bridge.aplicar(classe). A UI não escreve o save.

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
var _ponte_ligada: bool = false


func _ready() -> void:
	_instancia = self
	ligar_ponte()


static func obter() -> Node:
	if _instancia != null and is_instance_valid(_instancia):
		_instancia.ligar_ponte()
		return _instancia
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("TransmogManager")
		if n != null and n.get_script() == load(_SELF_PATH):
			_instancia = n
			_instancia.ligar_ponte()
			return _instancia
	_instancia = load(_SELF_PATH).new()
	_instancia.name = "TransmogManager"
	if t != null and t.root != null and _instancia.get_parent() == null:
		if t.root.is_inside_tree():
			t.root.add_child.call_deferred(_instancia)
		else:
			t.root.add_child.call_deferred(_instancia)
	_instancia.ligar_ponte()
	return _instancia


func configurar(save_ref: Node = null) -> void:
	_save_override = save_ref
	ligar_ponte()


func ligar_ponte() -> void:
	var t := Engine.get_main_loop() as SceneTree
	if t != null and not t.node_added.is_connected(_on_node_added):
		t.node_added.connect(_on_node_added)
	var bridge := _bridge()
	if bridge == null or not bridge.has_signal("transmog_changed"):
		_ponte_ligada = false
		return
	conectar_emissor(bridge)
	_ponte_ligada = true


func conectar_emissor(emissor: Node) -> void:
	if emissor == null or not emissor.has_signal("transmog_changed"):
		return
	if not emissor.transmog_changed.is_connected(_on_bridge_transmog):
		emissor.transmog_changed.connect(_on_bridge_transmog)


func _on_node_added(node: Node) -> void:
	if node == null:
		return
	if node.has_signal("transmog_changed"):
		conectar_emissor(node)
	if str(node.name) == "TransmogBridge" or str(node.name) == "VisualThemeBoot":
		ligar_ponte()


func _bridge() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	if t == null or t.root == null:
		return null
	var direto := t.root.get_node_or_null("VisualThemeBoot/TransmogBridge")
	if direto != null:
		return direto
	if t.current_scene != null:
		var local := t.current_scene.get_node_or_null("VisualThemeBoot/TransmogBridge")
		if local != null:
			return local
	var achados := t.root.find_children("TransmogBridge", "", true, false)
	for n in achados:
		if n != null and n.has_signal("transmog_changed"):
			return n
	return null


func _on_bridge_transmog(classe: String, estilo: String) -> void:
	gravar_escolha_visual(classe, estilo)


func gravar_escolha_visual(classe: String, estilo: String) -> Dictionary:
	var save := _save()
	if save == null or not (save.get("save_data") is Dictionary):
		return {"ok": false, "motivo": "sem_save"}
	var bloco := serialize()
	bloco["classe"] = classe.strip_edges().to_lower()
	bloco["estilo"] = estilo
	save.save_data["transmog_estilo"] = bloco
	if save.has_method("store"):
		save.store()
	return {"ok": true, "classe": bloco["classe"], "estilo": estilo}


func aplicar_no_visual() -> void:
	ligar_ponte()
	var bloco := serialize()
	var classe := str(bloco.get("classe", "")).strip_edges().to_lower()
	if classe == "":
		return
	var bridge := _bridge()
	if bridge != null and bridge.has_method("aplicar"):
		bridge.call("aplicar", classe)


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
		if key == "classe" or key == "estilo" or key == "titulo":
			out[key] = str((raw as Dictionary)[slot])
			continue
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
