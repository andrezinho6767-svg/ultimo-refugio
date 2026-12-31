extends Control
class_name ContadorCombo
## Contador de combo estilizado.
##
##   combo.show_combo(n)   # n <= 1 esconde
##   combo.esconder()
##
## Opcional: conecta sozinho a sinais comuns do autoload "Combo", se existirem:
## combo_changed(n), combo_updated(n) ou changed(n).

@export var conectar_autoload_combo: bool = true
@export var minimo_para_mostrar: int = 2
@export var tempo_visivel: float = 2.5

var _numero: Label
var _rotulo: Label
var _tw: Tween
var _timer: SceneTreeTimer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(180, 120)
	theme = load("res://ui/forja/tema_forja.tres")
	_numero = EstiloForja.rotulo("", 64, EstiloForja.OURO_CLARO, true, HORIZONTAL_ALIGNMENT_CENTER)
	_numero.add_theme_constant_override("outline_size", 12)
	_numero.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.0, 0.95))
	add_child(_numero)
	_rotulo = EstiloForja.rotulo("COMBO", 20, EstiloForja.LARANJA, true, HORIZONTAL_ALIGNMENT_CENTER)
	_rotulo.add_theme_constant_override("outline_size", 6)
	_rotulo.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.0, 0.9))
	add_child(_rotulo)
	resized.connect(_organizar)
	_organizar()
	modulate.a = 0.0
	draw.connect(func() -> void: pass)
	if conectar_autoload_combo:
		var combo := get_node_or_null("/root/Combo")
		if combo != null:
			for s in ["combo_changed", "combo_updated", "combo_alterado", "changed"]:
				if combo.has_signal(s):
					combo.connect(s, _ao_sinal_combo)
					break


func _organizar() -> void:
	var t := size
	if t.x < 10:
		t = custom_minimum_size
	_numero.position = Vector2(0, 0)
	_numero.size = Vector2(t.x, 78)
	_rotulo.position = Vector2(0, 76)
	_rotulo.size = Vector2(t.x, 28)
	pivot_offset = t * 0.5
	queue_redraw()


func _ao_sinal_combo(n: Variant, _extra: Variant = null) -> void:
	if n is int or n is float:
		show_combo(int(n))


func _draw() -> void:
	# traços ornamentais dos dois lados de "COMBO"
	var w := size.x if size.x > 10 else custom_minimum_size.x
	var y := 90.0
	var ouro := Color(EstiloForja.OURO.r, EstiloForja.OURO.g, EstiloForja.OURO.b, 0.85)
	draw_line(Vector2(w * 0.5 - 78, y), Vector2(w * 0.5 - 40, y), ouro, 1.5, true)
	draw_line(Vector2(w * 0.5 + 40, y), Vector2(w * 0.5 + 78, y), ouro, 1.5, true)
	for x: float in [w * 0.5 - 84, w * 0.5 + 84]:
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 4), Vector2(x + 4, y), Vector2(x, y + 4), Vector2(x - 4, y)]), ouro)


## Mostra o combo atual. Valores menores que minimo_para_mostrar escondem o contador.
func show_combo(n: int) -> void:
	if n < minimo_para_mostrar:
		esconder()
		return
	_numero.text = "%d" % n
	_rotulo.text = "COMBO"
	if n >= 50:
		_numero.add_theme_color_override("font_color", Color(1.0, 0.40, 0.22))
	elif n >= 20:
		_numero.add_theme_color_override("font_color", EstiloForja.LARANJA)
	else:
		_numero.add_theme_color_override("font_color", EstiloForja.OURO_CLARO)
	modulate.a = 1.0
	if _tw != null and _tw.is_valid():
		_tw.kill()
	scale = Vector2.ONE * 1.35
	rotation = deg_to_rad(randf_range(-4.0, 4.0))
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "rotation", 0.0, 0.18)
	if tempo_visivel > 0.0:
		var marca := Time.get_ticks_msec()
		set_meta(&"_marca", marca)
		get_tree().create_timer(tempo_visivel).timeout.connect(func() -> void:
			if is_instance_valid(self) and int(get_meta(&"_marca", 0)) == marca:
				esconder())


func esconder() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
