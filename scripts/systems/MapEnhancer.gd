extends Node
# MapEnhancer (autoload) — carrega o mapa visual KayKit e os efeitos suaves SE existirem.
# Os pacotes res://kaykit/ e res://posproc/ não acompanham o projeto base; antes o load()
# de arquivos ausentes gerava erros em toda cena. Agora só carrega se o recurso existir,
# e aplica o mapa em cada cena (antes rodava uma única vez, ainda no menu principal).

const MAPA_KAYKIT := "res://kaykit/scripts/mapa_visual_kaykit.gd"
const EFEITOS := "res://posproc/scenes/efeitos_suaves_mapa.tscn"

var _last_scene: Node = null


func _ready() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_apply_to_current_scene()


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != null and scene != _last_scene:
		_apply_to_current_scene()


func _apply_to_current_scene() -> void:
	var scene := get_tree().current_scene
	if scene == null or scene == _last_scene:
		return
	_last_scene = scene
	if ResourceLoader.exists(MAPA_KAYKIT):
		var mapa_script = load(MAPA_KAYKIT)
		if mapa_script:
			var mapa = mapa_script.new()
			mapa.name = "MapaVisualKayKit"
			scene.add_child(mapa)
	if ResourceLoader.exists(EFEITOS):
		var efeitos = load(EFEITOS)
		if efeitos:
			scene.add_child(efeitos.instantiate())
