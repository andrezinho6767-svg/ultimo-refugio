extends Control
class_name SlotHabilidade
## Skin de slot de habilidade com moldura dourada e varredura radial de recarga (shader).
## A lógica da SkillBar continua sendo do jogo; este slot é só visual.
##
##   slot.definir_icone(textura)
##   slot.definir_simbolo("⚔")
##   slot.definir_tecla("1 / Q")
##   slot.definir_recarga(restante, total)   # mesmo formato de cooldown_changed(slot, restante, total)
##   slot.pronto()                          # clarão quando fica disponível
##
## Para aplicar a skin na SkillBar existente: SkinSkillBar.aplicar(barra).

signal recarga_terminou

@export var tecla: String = ""
@export var simbolo: String = ""
@export var icone: Texture2D

var fracao: float = 0.0

var _icone_rect: TextureRect
var _simbolo: Label
var _desenho: IconeHabilidade
var _placa_tecla: Control
@export var tipo_padrao: String = "espada"
var _tecla: Label
var _tempo: Label
var _overlay: ColorRect
var _mat: ShaderMaterial
var _brilho_pronto: float = 0.0

const SH := preload("res://ui/hud/shaders/recarga_radial.gdshader")
const FONTE := preload("res://ui/forja/fontes/Cinzel.ttf")


func _ready() -> void:
	custom_minimum_size = Vector2(72, 72)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icone_rect = TextureRect.new()
	_icone_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icone_rect)
	_simbolo = EstiloForja.rotulo(simbolo, 30, EstiloForja.OURO_CLARO, true, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_simbolo)
	_desenho = IconeHabilidade.new()
	add_child(_desenho)
	# Placa da tecla desenhada acima da varredura.
	_placa_tecla = Control.new()
	_placa_tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placa_tecla.draw.connect(_desenhar_placa)
	_mat = ShaderMaterial.new()
	_mat.shader = SH
	_overlay = ColorRect.new()
	_overlay.material = _mat
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_tempo = EstiloForja.rotulo("", 26, Color(1, 0.95, 0.85), true, HORIZONTAL_ALIGNMENT_CENTER)
	_tempo.add_theme_constant_override("outline_size", 6)
	_tempo.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_tempo)
	_tecla = EstiloForja.rotulo(tecla, 11, Color(1, 0.9, 0.6), false, HORIZONTAL_ALIGNMENT_CENTER)
	_tecla.add_theme_constant_override("outline_size", 4)
	_tecla.add_theme_color_override("font_outline_color", Color.BLACK)
	_tecla.add_theme_font_size_override("font_size", 13)
	_tecla.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	add_child(_placa_tecla)
	add_child(_tecla)
	_icone_rect.texture = icone
	_atualizar_icone()
	resized.connect(_organizar)
	_organizar()
	_atualizar_overlay()


func _organizar() -> void:
	var s := size
	_simbolo.position = Vector2.ZERO
	_simbolo.size = s
	_overlay.position = Vector2(4, 4)
	_overlay.size = s - Vector2(8, 8)
	_tempo.position = Vector2.ZERO
	_tempo.size = s
	_icone_rect.position = Vector2(15, 10)
	_icone_rect.size = s - Vector2(30, 32)
	_desenho.position = _icone_rect.position
	_desenho.size = _icone_rect.size
	_placa_tecla.position = Vector2.ZERO
	_placa_tecla.size = s
	_placa_tecla.queue_redraw()
	var largura := _largura_tecla()
	_tecla.position = Vector2(s.x - largura - 5, s.y - 23)
	_tecla.size = Vector2(largura, 17)
	pivot_offset = s * 0.5
	queue_redraw()


func _losango(p: Vector2, r: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), c)


func _draw() -> void:
	var s := size
	var ouro := EstiloForja.OURO
	# sombra
	draw_rect(Rect2(Vector2(2, 5), s), Color(0, 0, 0, 0.45))
	# corpo
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.09, 0.06, 0.05, 0.95))
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.03, 0.02), false, 4.0)
	draw_rect(Rect2(Vector2(2, 2), s - Vector2(4, 4)), ouro, false, 2.0)
	draw_rect(Rect2(Vector2(5, 5), s - Vector2(10, 10)), Color(0.40, 0.29, 0.18, 0.9), false, 1.0)
	var cantos: Array[Vector2] = [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
	for p in cantos:
		_losango(p, 5.0, Color(0.06, 0.04, 0.03))
		_losango(p, 3.2, EstiloForja.OURO_CLARO)
	for p: Vector2 in [Vector2(s.x * 0.5, 0), Vector2(s.x * 0.5, s.y), Vector2(0, s.y * 0.5), Vector2(s.x, s.y * 0.5)]:
		_losango(p, 3.0, ouro)


func _largura_tecla() -> float:
	var fonte: Font = _tecla.get_theme_font("font") if _tecla != null else ThemeDB.fallback_font
	return maxf(18.0, fonte.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0)


func _desenhar_placa() -> void:
	if tecla == "":
		return
	var largura := _largura_tecla()
	var placa := EstiloForja.caixa(Color(0.045, 0.03, 0.025, 0.95), EstiloForja.BRONZE, 1, 3)
	placa.draw(_placa_tecla.get_canvas_item(), Rect2(Vector2(size.x - largura - 5, size.y - 23), Vector2(largura, 17)))


func _atualizar_icone() -> void:
	if _desenho == null:
		return
	_simbolo.visible = false
	_desenho.tipo = IconeHabilidade.tipo_de(simbolo, tipo_padrao)
	_desenho.visible = icone == null


## Ícone procedural: espada, chama, escudo, cura, veneno, raio ou arco.
func definir_tipo_icone(tipo: String) -> void:
	definir_simbolo(tipo)


func definir_icone(t: Texture2D) -> void:
	icone = t
	if _icone_rect:
		_icone_rect.texture = t
		_atualizar_icone()


func definir_simbolo(s: String) -> void:
	simbolo = s
	if _simbolo:
		_simbolo.text = s
		_atualizar_icone()


func definir_tecla(t: String) -> void:
	tecla = t
	if _tecla:
		_tecla.text = t
		_organizar()


## restante/total em segundos. restante <= 0 deixa o slot pronto.
func definir_recarga(restante: float, total: float) -> void:
	var antes := fracao
	fracao = clampf(restante / total, 0.0, 1.0) if total > 0.0 else 0.0
	if _tempo:
		if restante > 0.0:
			_tempo.text = ("%.1f" % restante) if restante < 1.0 else str(ceili(restante))
		else:
			_tempo.text = ""
	if _desenho != null:
		_desenho.modulate = Color(0.45, 0.45, 0.45, 1.0) if fracao > 0.0 else Color.WHITE
	if _icone_rect != null:
		_icone_rect.modulate = Color(0.45, 0.45, 0.45, 1.0) if fracao > 0.0 else Color.WHITE
	_atualizar_overlay()
	if antes > 0.0 and fracao <= 0.0:
		pronto()
		recarga_terminou.emit()


func pronto() -> void:
	if _mat == null:
		return
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("brilho_pronto", v), 1.0, 0.0, 0.4)
	var tw2 := create_tween()
	scale = Vector2.ONE * 1.12
	tw2.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _atualizar_overlay() -> void:
	if _mat:
		_mat.set_shader_parameter("progresso", fracao)
