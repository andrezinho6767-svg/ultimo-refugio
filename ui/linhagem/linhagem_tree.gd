extends Control
## Desenha as conexões da Árvore da Linhagem.

const Catalog := preload("res://ui/linhagem/linhagem_catalog.gd")
const ThemeKit := preload("res://ui/theme/panel_theme.gd")

var host: Node = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	for row in Catalog.NOS:
		var pai := str(row.get("pai", ""))
		if pai == "":
			continue
		var a := _point(pai)
		var b := _point(str(row.get("id", "")))
		var unlocked := Catalog.level_of(host, pai) > 0
		draw_line(a, b, ThemeKit.GOLD_BRIGHT if unlocked else Color(0.45, 0.42, 0.36, 0.55), 3.0, true)


func _point(id: String) -> Vector2:
	var row := Catalog.node_by_id(id)
	var pos: Vector2 = row.get("pos", Vector2(0.5, 0.5))
	return Vector2(pos.x * size.x, pos.y * size.y)
