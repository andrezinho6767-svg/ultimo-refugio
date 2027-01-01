extends RefCounted
## Dispara os efeitos visuais de raridade, grau, forja, caixa, jackpot e ranking.

const CLARAO := preload("res://shaders/clarao_resultado.gdshader")
const CAIXA := preload("res://shaders/abertura_caixa.gdshader")
const JACKPOT := preload("res://shaders/jackpot_festa.gdshader")
const RANKING := preload("res://shaders/subida_ranking.gdshader")
const RARIDADE := preload("res://shaders/brilho_raridade.gdshader")
const GRAU := preload("res://shaders/brilho_grau.gdshader")


static func material_raridade(cor: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = RARIDADE
	mat.set_shader_parameter("cor", cor)
	return mat


static func material_grau(grau: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GRAU
	var cores := [
		Color(0.62, 0.66, 0.72),
		Color(0.42, 0.78, 1.0),
		Color(0.72, 0.42, 1.0),
		Color(1.0, 0.78, 0.28),
	]
	mat.set_shader_parameter("cor", cores[clampi(grau, 0, 3)])
	mat.set_shader_parameter("grau", float(grau))
	return mat


static func clarao(host: Node, ok: bool) -> void:
	_tocar(host, CLARAO, {
		"cor": Color(1.0, 0.86, 0.38, 1.0) if ok else Color(1.0, 0.38, 0.32, 1.0),
		"sucesso": 1.0 if ok else 0.0,
	}, "VfxClarao", 0.55)


static func abrir_caixa(host: Node) -> void:
	_tocar(host, CAIXA, {"cor": Color(1.0, 0.84, 0.42, 1.0)}, "VfxCaixa", 0.70)


static func jackpot(host: Node) -> void:
	_tocar(host, JACKPOT, {}, "VfxJackpot", 0.90)


static func subir_ranking(host: Node) -> void:
	_tocar(host, RANKING, {}, "VfxRanking", 0.80)


static func _tocar(host: Node, shader: Shader, params: Dictionary, nome: String, duracao: float) -> void:
	if host == null or not host.is_inside_tree():
		return
	var antigo := host.find_child(nome, true, false)
	if antigo != null:
		antigo.queue_free()
	var camada := ColorRect.new()
	camada.name = nome
	camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.color = Color(1, 1, 1, 1)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for chave in params.keys():
		mat.set_shader_parameter(str(chave), params[chave])
	mat.set_shader_parameter("progresso", 0.0)
	camada.material = mat
	host.add_child(camada)
	var tw := camada.create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(mat):
			mat.set_shader_parameter("progresso", v)
	, 0.0, 1.0, duracao)
	tw.tween_callback(func() -> void:
		if is_instance_valid(camada):
			camada.queue_free()
	)
