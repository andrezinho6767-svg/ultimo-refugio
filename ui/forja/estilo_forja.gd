extends RefCounted
class_name EstiloForja
## Cores, caixas e utilitários compartilhados pela interface da Forja.

const OURO := Color(0.85, 0.66, 0.36)
const OURO_CLARO := Color(1.0, 0.83, 0.49)
const BRONZE := Color(0.40, 0.29, 0.18)
const TEXTO := Color(0.88, 0.83, 0.74)
const TEXTO_SUAVE := Color(0.62, 0.57, 0.51)
const LARANJA := Color(0.98, 0.51, 0.19)
const VERDE := Color(0.48, 0.79, 0.43)
const VERMELHO := Color(0.91, 0.36, 0.30)
const MAGIA := Color(0.65, 0.43, 0.90)

static var _brilho: GradientTexture2D


static func caixa(fundo: Color, borda: Color, espessura: int = 1, raio: int = 6,
		sombra: int = 0, cor_sombra: Color = Color(0, 0, 0, 0.6), margem: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(espessura)
	s.set_corner_radius_all(raio)
	s.corner_detail = 8
	s.shadow_size = sombra
	s.shadow_color = cor_sombra
	s.set_content_margin_all(margem)
	s.anti_aliasing = true
	return s


static func textura_brilho() -> GradientTexture2D:
	if _brilho == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.55))
		_brilho = GradientTexture2D.new()
		_brilho.gradient = g
		_brilho.width = 64
		_brilho.height = 64
		_brilho.fill = GradientTexture2D.FILL_RADIAL
		_brilho.fill_from = Vector2(0.5, 0.5)
		_brilho.fill_to = Vector2(1.0, 0.5)
	return _brilho


static func cheio(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func retangulo(c: Control, pos: Vector2, tam: Vector2) -> void:
	c.position = pos
	c.size = tam


static func rotulo(texto: String, tamanho: int = 16, cor: Color = TEXTO,
		titulo: bool = false, alinhamento: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = alinhamento
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if titulo:
		l.theme_type_variation = &"TituloForja"
	return l


static func textura_ret(tex: Texture2D, esticar: TextureRect.StretchMode = TextureRect.STRETCH_SCALE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = esticar
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cheio(t)
	t.visible = tex != null
	return t


static func numero(v: Variant) -> String:
	if v is int or v is float:
		var f: float = float(v)
		if absf(f - roundf(f)) < 0.001:
			return str(int(roundf(f)))
		var s: String = "%.2f" % f
		while s.ends_with("0"):
			s = s.left(-1)
		return s.replace(".", ",")
	return str(v)


static func hex(c: Color) -> String:
	return c.to_html(false)


static func escapar(s: String) -> String:
	return s.replace("[", "[lb]")


static func valor_stat(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).get("valor", 0)
	return v


static func sufixo_stat(item: Dictionary, chave: Variant) -> String:
	var stats: Dictionary = item.get("stats", {})
	if stats.has(chave) and stats[chave] is Dictionary:
		return str((stats[chave] as Dictionary).get("sufixo", ""))
	var sufixos: Dictionary = item.get("sufixos", {})
	return str(sufixos.get(chave, ""))


static func custo_resumo(custo: Dictionary) -> String:
	if custo.is_empty():
		return "Gratuito"
	var partes: PackedStringArray = []
	for k: Variant in custo:
		partes.append("%s %s" % [numero(custo[k]), str(k)])
	return " · ".join(partes)


static func cor_raridade(item: Dictionary) -> Color:
	var c: Variant = item.get("cor_raridade", null)
	if c is Color:
		return c as Color
	if c is String and Color.html_is_valid(str(c)):
		return Color.html(str(c))
	var r: String = str(item.get("raridade", "comum")).to_lower()
	match r:
		"incomum", "uncommon":
			return Color(0.31, 0.78, 0.34)
		"raro", "rara", "rare":
			return Color(0.25, 0.53, 0.95)
		"épico", "epico", "épica", "epica", "epic":
			return Color(0.69, 0.36, 0.94)
		"lendário", "lendario", "lendária", "lendaria", "legendary":
			return Color(1.0, 0.53, 0.16)
		"mítico", "mitico", "mítica", "mitica", "mythic":
			return Color(0.91, 0.29, 0.40)
		_:
			return Color(0.80, 0.77, 0.70)
