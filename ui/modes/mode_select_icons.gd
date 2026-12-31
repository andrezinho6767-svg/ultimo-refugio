extends Node
## Coloca a arte dos modos na tela de seleção. Não altera scripts de sistema.

const Icons := preload("res://ui/icons/IconCatalog.gd")

const NOMES := {
	"Campanha": "campanha",
	"Torre do Abismo": "torre",
	"Arena": "arena",
	"Sobrevivência": "sobrevivencia",
	"Chefes": "chefes",
	"Ascensão": "ascensao",
	"Acampamento": "campanha",
	"Titã": "titan",
	"Titã Imortal": "titan",
}


func _ready() -> void:
	name = "ModeSelectIcons"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(_delta: float) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var scene := tree.current_scene
	if scene.scene_file_path != "res://scenes/ui/ModeSelect.tscn" and scene.name != "ModeSelect":
		return
	_decorate(scene)
	_ensure_titan(scene)


func _ensure_titan(scene: Node) -> void:
	if scene.get_node_or_null("ModoTitan") != null:
		return
	var voltar: Button = null
	var ultimo_y := 80.0
	for child in scene.get_children():
		if child is Button:
			var btn := child as Button
			if btn.text == "Voltar":
				voltar = btn
			elif btn.position.y >= ultimo_y:
				ultimo_y = btn.position.y
	var titan := Button.new()
	titan.name = "ModoTitan"
	titan.text = "Titã Imortal"
	titan.position = Vector2(40, ultimo_y + 60.0)
	titan.custom_minimum_size = Vector2(340, 56)
	titan.pressed.connect(func() -> void:
		var flow := scene.get_node_or_null("/root/GameFlow")
		if flow != null:
			flow.set("current_mode", "titan")
		scene.get_tree().change_scene_to_file("res://scenes/combat/Combat.tscn")
	)
	scene.add_child(titan)
	if voltar != null:
		voltar.position.y = titan.position.y + 70.0


func _decorate(scene: Node) -> void:
	for child in scene.get_children():
		if not (child is Button):
			continue
		var btn := child as Button
		if btn.get_meta("modo_icone", false):
			continue
		var mode_id := str(NOMES.get(btn.text, ""))
		if mode_id == "":
			continue
		var tex := Icons.texture_for_mode(mode_id)
		if tex == null:
			continue
		btn.icon = tex
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 36)
		btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 340.0), maxf(btn.custom_minimum_size.y, 56.0))
		btn.set_meta("modo_icone", true)
