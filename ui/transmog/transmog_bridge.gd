extends Node
## Ponte de UI da Transmogrificação. Não grava save e não edita sistemas.
##
## Contrato para o time de sistemas:
## - Ouça o sinal transmog_changed(classe, estilo) em /root/VisualThemeBoot/TransmogBridge
## - Leia o estado com estilo_atual() -> {classe, estilo, titulo, tint}
## - Para persistir, grave classe/estilo no save e, ao carregar, chame aplicar(classe)
## - Esta ponte só guarda a escolha da sessão atual

signal transmog_changed(classe: String, estilo: String)

const Palette := preload("res://ui/theme/class_palette.gd")

var classe: String = ""
var estilo: String = ""


func _ready() -> void:
	name = "TransmogBridge"


func aplicar(nova_classe: String) -> Dictionary:
	var key := nova_classe.to_lower()
	var style := Palette.style_of(key)
	classe = key
	estilo = str(style.get("titulo", key))
	Palette.preview_class = key
	transmog_changed.emit(classe, estilo)
	var boot := get_node_or_null("/root/VisualThemeBoot/HeroTintBoot")
	if boot != null and boot.has_method("apply_now"):
		boot.call("apply_now", key)
	return estilo_atual()


func estilo_atual() -> Dictionary:
	var key := classe if classe != "" else Palette.current_class(self)
	var style := Palette.style_of(key)
	return {
		"classe": key,
		"estilo": str(style.get("titulo", key)),
		"titulo": str(style.get("titulo", key)),
		"tint": style.get("tint", Color.WHITE),
		"descricao": str(style.get("descricao", "")),
	}


static func find(host: Node) -> Node:
	if host == null:
		return null
	var bridge := host.get_node_or_null("/root/VisualThemeBoot/TransmogBridge")
	if bridge != null:
		return bridge
	var tree := host.get_tree()
	if tree == null:
		return null
	var boot := tree.root.get_node_or_null("VisualThemeBoot")
	if boot == null:
		return null
	return boot.get_node_or_null("TransmogBridge")
