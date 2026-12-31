extends RefCounted
class_name SkinSkillBar
## Aplica a skin dourada + varredura radial (shader) na SkillBar existente do jogo,
## sem alterar a lógica dela.
##
##   SkinSkillBar.aplicar(barra)   # barra = SkillBar (HBoxContainer com 3 Buttons)
##
## Para cada Button filho (em qualquer VBox intermediário):
##   - troca os StyleBoxes por moldura bronze/dourada;
##   - esconde o overlay de cooldown desenhado em código (_draw) e coloca por cima
##     um ColorRect com o shader recarga_radial;
##   - a cada frame copia a "fracao" do overlay original para o shader.

const SH := preload("res://ui/hud/shaders/recarga_radial.gdshader")
const FONTE := preload("res://ui/forja/fontes/Cinzel.ttf")


static func aplicar(barra: Node) -> int:
	if barra == null:
		return 0
	var botoes: Array[Node] = barra.find_children("*", "Button", true, false)
	var n := 0
	for b in botoes:
		_estilizar_botao(b as Button)
		n += 1
	return n


static func _caixa(fundo: Color, borda: Color) -> StyleBoxFlat:
	var s := EstiloForja.caixa(fundo, borda, 2, 4, 6, Color(0, 0, 0, 0.55), 4)
	return s


static func _estilizar_botao(b: Button) -> void:
	if b == null or b.has_meta(&"_skin_skill"):
		return
	b.set_meta(&"_skin_skill", true)
	b.add_theme_stylebox_override("normal", _caixa(Color(0.09, 0.06, 0.05, 0.95), EstiloForja.OURO))
	b.add_theme_stylebox_override("hover", _caixa(Color(0.16, 0.10, 0.07, 0.95), EstiloForja.OURO_CLARO))
	b.add_theme_stylebox_override("pressed", _caixa(Color(0.24, 0.11, 0.05, 0.95), EstiloForja.OURO_CLARO))
	b.add_theme_stylebox_override("disabled", _caixa(Color(0.07, 0.055, 0.05, 0.95), EstiloForja.BRONZE))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", FONTE)
	b.add_theme_color_override("font_color", EstiloForja.OURO_CLARO)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.48, 0.40))

	# Ornamentos de canto desenhados por cima.
	var orn := Control.new()
	orn.name = "OrnamentoSlot"
	orn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(orn)
	orn.draw.connect(func() -> void:
		var s := orn.size
		var cantos: Array[Vector2] = [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
		for p in cantos:
			orn.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(5, 0), p + Vector2(0, 5), p + Vector2(-5, 0)]), Color(0.06, 0.04, 0.03))
			orn.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3.2), p + Vector2(3.2, 0), p + Vector2(0, 3.2), p + Vector2(-3.2, 0)]), EstiloForja.OURO_CLARO)
	)

	# Overlay original: Control com propriedade "fracao".
	var original: Control = null
	for c in b.get_children():
		if c is Control and "fracao" in c:
			original = c as Control
			break
	var mat := ShaderMaterial.new()
	mat.shader = SH
	var rect := ColorRect.new()
	rect.name = "RecargaRadial"
	rect.material = mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(rect)
	if original != null:
		original.modulate.a = 0.0
		var sinc := _Sincronizador.new()
		sinc.origem = original
		sinc.material_alvo = mat
		rect.add_child(sinc)
	# Mantém o texto de tempo e a tecla acima da varredura.
	for c in b.get_children():
		if c is Label:
			b.move_child(c, -1)


class _Sincronizador:
	extends Node
	var origem: Control
	var material_alvo: ShaderMaterial
	var _ultima: float = -1.0

	func _process(_delta: float) -> void:
		if origem == null or not is_instance_valid(origem) or material_alvo == null:
			return
		var f := float(origem.get("fracao"))
		if not is_equal_approx(f, _ultima):
			if _ultima > 0.0 and f <= 0.0:
				var tw := create_tween()
				tw.tween_method(func(v: float) -> void: material_alvo.set_shader_parameter("brilho_pronto", v), 1.0, 0.0, 0.4)
			_ultima = f
			material_alvo.set_shader_parameter("progresso", f)
