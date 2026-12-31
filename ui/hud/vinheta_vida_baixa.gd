extends ColorRect
class_name VinhetaVidaBaixa
## Vinheta vermelha pulsante quando a vida está baixa.
##
##   vinheta.definir_vida(atual, maximo)
##   vinheta.definir_fracao(0.2)

## Abaixo desta fração a vinheta começa a aparecer.
@export var limite: float = 0.35
@export var intensidade_maxima: float = 0.9

var _mat: ShaderMaterial
var _fracao: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://ui/hud/shaders/vinheta_vida_baixa.gdshader")
	material = _mat
	resized.connect(_atualizar_aspecto)
	_atualizar_aspecto()
	_aplicar()


func _atualizar_aspecto() -> void:
	if _mat and size.y > 0.0:
		_mat.set_shader_parameter("aspecto", size.x / size.y)


func definir_vida(atual: float, maximo: float) -> void:
	definir_fracao(atual / maximo if maximo > 0.0 else 0.0)


func definir_fracao(f: float) -> void:
	_fracao = clampf(f, 0.0, 1.0)
	_aplicar()


func _aplicar() -> void:
	if _mat == null:
		return
	var i := 0.0
	if _fracao < limite:
		i = (1.0 - _fracao / maxf(limite, 0.001)) * intensidade_maxima
	_mat.set_shader_parameter("intensidade", i)
