extends Button
class_name BotaoUpgradeForja
## Um botão por upgrade. Bloqueados continuam focáveis para leitura dos detalhes.

enum Estado { DISPONIVEL, SEM_RECURSOS, BLOQUEADO, MAXIMIZADO }

var upgrade: UpgradeForja
var estado: Estado = Estado.DISPONIVEL
var selecionado: bool = false
var textura_fundo: Texture2D

var _icone: IconeForja
var _moldura_icone: Panel
var _nome: Label
var _nivel: Label
var _custo: Label
var _arte: TextureRect
var _trilhos: Control
var _hover: bool = false
var _pressionado: bool = false
var _destaque: float = 0.0
var _tween: Tween
var _tween_destaque: Tween
var _tempo: float = 0.0
var fase: float = 0.0
var deslocamento_visual: float = 0.0
var _visual: Control
var _fundo_visual: Control
var _borda_visual: Control
var _estilo_corpo: StyleBoxFlat
var _estilo_brilho: StyleBoxFlat
var _estilo_sombra: StyleBoxFlat
var _cor_borda: Color = EstiloForja.OURO
var reduzir_movimento: bool = false:
	set(v):
		reduzir_movimento = v
		if is_node_ready():
			if v:
				scale = Vector2.ONE
			_atualizar_flutuacao(0.0)


func _ready() -> void:
	text = ""
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = false

	_visual = Control.new()
	_visual.name = "VisualFlutuante"
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)

	_fundo_visual = Control.new()
	_fundo_visual.name = "FundoFlutuante"
	_fundo_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_fundo_visual)
	_fundo_visual.draw.connect(_desenhar_fundo_visual)

	_arte = EstiloForja.textura_ret(textura_fundo)
	_visual.add_child(_arte)

	_moldura_icone = Panel.new()
	_moldura_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_moldura_icone)

	_icone = IconeForja.new()
	_visual.add_child(_icone)

	_nome = EstiloForja.rotulo("", 16, EstiloForja.TEXTO)
	_nome.add_theme_font_override("font", preload("res://ui/forja/fontes/AlegreyaSans-Bold.ttf"))
	_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	_visual.add_child(_nome)

	_nivel = EstiloForja.rotulo("", 15, EstiloForja.OURO, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_nivel.add_theme_font_override("font", preload("res://ui/forja/fontes/AlegreyaSans-Bold.ttf"))
	_visual.add_child(_nivel)

	_trilhos = Control.new()
	_trilhos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_trilhos)
	_trilhos.draw.connect(_desenhar_trilhos)

	_custo = EstiloForja.rotulo("", 14, EstiloForja.OURO, false, HORIZONTAL_ALIGNMENT_CENTER)
	_custo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_visual.add_child(_custo)


	_borda_visual = Control.new()
	_borda_visual.name = "BordasOrnamentadas"
	_borda_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_borda_visual)
	_borda_visual.draw.connect(_desenhar_bordas)

	mouse_entered.connect(_ao_entrar)
	mouse_exited.connect(_ao_sair)
	focus_entered.connect(_animar)
	focus_exited.connect(_animar)
	button_down.connect(_ao_pressionar)
	button_up.connect(_ao_soltar)
	resized.connect(_organizar)
	_organizar()
	_atualizar_visual()


func configurar(u: UpgradeForja, novo_estado: Estado, esta_selecionado: bool) -> void:
	upgrade = u
	estado = novo_estado
	selecionado = esta_selecionado
	if is_node_ready():
		_atualizar_visual()


func cor_estado() -> Color:
	match estado:
		Estado.MAXIMIZADO:
			return Color(1.0, 0.76, 0.30)
		Estado.DISPONIVEL:
			return EstiloForja.LARANJA
		_:
			return Color(0.32, 0.30, 0.31)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not reduzir_movimento:
		_tempo += delta
	_atualizar_flutuacao(delta)
	if estado == Estado.MAXIMIZADO and _trilhos and not reduzir_movimento:
		_trilhos.queue_redraw()


func _atualizar_flutuacao(_delta: float) -> void:
	if _visual == null:
		return
	var novo: float = 0.0
	if not reduzir_movimento:
		var k: float = clampf(minf(size.x / 150.0, size.y / 88.0), 0.55, 1.35)
		novo = sin(_tempo * 1.65 + fase) * 2.6 * k
		novo -= 4.5 * _destaque * k
		if _pressionado:
			novo += 4.0 * k
	if not is_equal_approx(novo, deslocamento_visual):
		deslocamento_visual = novo
		_visual.position = Vector2(0.0, deslocamento_visual)
		queue_redraw()


func _draw() -> void:
	# A sombra projetada permanece quase fixa, reforçando a sensação de suspensão.
	if _estilo_sombra != null:
		var k: float = clampf(minf(size.x / 150.0, size.y / 88.0), 0.55, 1.35)
		var elevacao: float = 3.0 if _pressionado else (8.0 + 5.0 * _destaque)
		var r := Rect2(Vector2(1.0, elevacao * k + deslocamento_visual * 0.25), size)
		_estilo_sombra.draw(get_canvas_item(), r)


func _desenhar_fundo_visual() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if _estilo_brilho != null:
		_estilo_brilho.draw(_fundo_visual.get_canvas_item(), r)
	if _estilo_corpo != null:
		_estilo_corpo.draw(_fundo_visual.get_canvas_item(), r)


func _losango_borda(p: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -ry), p + Vector2(rx, 0), p + Vector2(0, ry), p + Vector2(-rx, 0)])
	_borda_visual.draw_colored_polygon(pts, cor)
	pts.append(pts[0])
	_borda_visual.draw_polyline(pts, Color(0.05, 0.035, 0.025, 0.95), 1.0, true)


func _desenhar_bordas() -> void:
	if upgrade == null:
		return
	var w: float = size.x
	var h: float = size.y
	var k: float = clampf(minf(w / 150.0, h / 88.0), 0.55, 1.35)
	var c: Color = _cor_borda
	var escuro := Color(0.07, 0.045, 0.03, 0.95)
	var d: Control = _borda_visual

	# Filete interno, separado da borda externa por um sulco escuro.
	var i: float = 4.5 * k
	d.draw_rect(Rect2(Vector2(i, i), Vector2(w - 2*i, h - 2*i)), escuro, false, 2.0)
	d.draw_rect(Rect2(Vector2(i + 1.0, i + 1.0), Vector2(w - 2*i - 2.0, h - 2*i - 2.0)),
		Color(c.r, c.g, c.b, 0.78), false, 1.0, true)

	var cantos: Array[Vector2] = [Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
	var dirs: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for n in 4:
		var p: Vector2 = cantos[n]
		var v: Vector2 = dirs[n]
		var braco: float = 17.0 * k
		var pts := PackedVector2Array([
			p + Vector2(v.x * braco, -v.y * 1.5),
			p - v * 1.5,
			p + Vector2(-v.x * 1.5, v.y * braco)
		])
		d.draw_polyline(pts, escuro, 5.0 * k, true)
		d.draw_polyline(pts, c.lightened(0.12), 2.4 * k, true)
		_losango_borda(p + v * 1.0, 4.5 * k, 4.5 * k, c.lightened(0.18))
		d.draw_circle(p + v * 1.0, 1.3 * k, escuro)

	for p: Vector2 in [Vector2(w * 0.5, 0), Vector2(w * 0.5, h)]:
		var l: float = 15.0 * k
		d.draw_line(p - Vector2(l, 0), p + Vector2(l, 0), c.lightened(0.1), 2.5 * k, true)
		_losango_borda(p, 5.0 * k, 3.5 * k, c.lightened(0.15))

	if has_focus():
		var foco := EstiloForja.caixa(Color(0, 0, 0, 0), Color(1.0, 0.91, 0.70, 0.72), 1, 6)
		foco.draw_center = false
		foco.draw(d.get_canvas_item(), Rect2(Vector2(-3.5, -3.5), size + Vector2(7, 7)))


func _ao_entrar() -> void:
	_hover = true
	_animar()


func _ao_sair() -> void:
	_hover = false
	_pressionado = false
	_animar()


func _ao_pressionar() -> void:
	_pressionado = true
	_animar()


func _ao_soltar() -> void:
	_pressionado = false
	_animar()


func _animar() -> void:
	if not is_inside_tree():
		return
	pivot_offset = size * 0.5
	var ativo: bool = _hover or has_focus()
	var alvo: float = 1.0
	if reduzir_movimento:
		alvo = 1.0
	elif _pressionado:
		alvo = 0.95
	elif ativo:
		alvo = 1.055
	z_index = 2 if ativo else (1 if selecionado else 0)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE * alvo, 0.07 if _pressionado else 0.14)
	if _tween_destaque and _tween_destaque.is_valid():
		_tween_destaque.kill()
	_tween_destaque = create_tween()
	_tween_destaque.tween_method(_definir_destaque, _destaque, 1.0 if ativo else 0.0, 0.14)


func _definir_destaque(v: float) -> void:
	_destaque = v
	_aplicar_estilos()


func _organizar() -> void:
	if _icone == null:
		return
	pivot_offset = size * 0.5
	var w: float = size.x
	var h: float = size.y
	var k: float = clampf(minf(w / 150.0, h / 88.0), 0.55, 1.35)
	var pad: float = 10.0 * k
	var ic: float = minf(40.0 * k, h * 0.47)
	_visual.size = size
	_fundo_visual.size = size
	_borda_visual.size = size
	_fundo_visual.queue_redraw()
	_borda_visual.queue_redraw()
	var topo: float = 10.0 * k
	EstiloForja.retangulo(_moldura_icone, Vector2(pad, topo), Vector2(ic, ic))
	EstiloForja.retangulo(_icone, Vector2(pad + 4.0 * k, topo + 4.0 * k), Vector2(ic - 8.0 * k, ic - 8.0 * k))

	var x: float = pad + ic + 7.0 * k
	var largura: float = maxf(10.0, w - x - pad)
	EstiloForja.retangulo(_nome, Vector2(x, topo - 2.0 * k), Vector2(largura, 23.0 * k))
	_nome.add_theme_font_size_override("font_size", maxi(10, int(round(16.0 * k))))

	var nivel_w: float = 28.0 * k
	EstiloForja.retangulo(_nivel, Vector2(w - pad - nivel_w, topo + 23.0 * k), Vector2(nivel_w, 19.0 * k))
	_nivel.add_theme_font_size_override("font_size", maxi(10, int(round(14.0 * k))))
	EstiloForja.retangulo(_trilhos, Vector2.ZERO, size)

	var custo_y: float = h - 29.0 * k
	EstiloForja.retangulo(_custo, Vector2(5.0 * k, custo_y), Vector2(w - 10.0 * k, 25.0 * k))
	_ajustar_fonte_custo(k)
	_ajustar_fonte_nome(k)


func _ajustar_fonte_nome(k: float) -> void:
	if _nome == null:
		return
	var fonte: Font = _nome.get_theme_font("font")
	var fs: int = maxi(10, int(round(16.0 * k)))
	if fonte:
		while fs > 10 and fonte.get_string_size(_nome.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > _nome.size.x:
			fs -= 1
	_nome.add_theme_font_size_override("font_size", fs)


func _ajustar_fonte_custo(k: float) -> void:
	if _custo == null:
		return
	var fonte: Font = _custo.get_theme_font("font")
	var fs: int = maxi(10, int(round(14.0 * k)))
	if fonte:
		while fs > 9 and fonte.get_string_size(_custo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > _custo.size.x:
			fs -= 1
	_custo.add_theme_font_size_override("font_size", fs)


func _atualizar_visual() -> void:
	if upgrade == null or _icone == null:
		return
	var apagado: bool = estado == Estado.SEM_RECURSOS or estado == Estado.BLOQUEADO
	_nome.text = upgrade.nome
	_icone.simbolo = upgrade.simbolo
	_icone.textura = upgrade.icone
	_icone.apagado = apagado
	_icone.cor = cor_estado()
	if estado == Estado.DISPONIVEL:
		_icone.cor = _cor_simbolo(upgrade.simbolo)
	_nivel.text = "+%d" % upgrade.nivel
	_nome.add_theme_color_override("font_color", Color(0.53, 0.51, 0.50) if apagado else EstiloForja.TEXTO)
	_nivel.add_theme_color_override("font_color", Color(0.48, 0.46, 0.45) if apagado else EstiloForja.OURO_CLARO)

	match estado:
		Estado.MAXIMIZADO:
			_custo.text = "NÍVEL MÁXIMO"
			_custo.add_theme_color_override("font_color", Color(1.0, 0.79, 0.35))
		Estado.BLOQUEADO:
			_custo.text = "BLOQUEADO"
			_custo.add_theme_color_override("font_color", Color(0.53, 0.51, 0.50))
		Estado.SEM_RECURSOS:
			_custo.text = EstiloForja.custo_resumo(upgrade.custo)
			_custo.add_theme_color_override("font_color", Color(0.76, 0.43, 0.37))
		_:
			_custo.text = EstiloForja.custo_resumo(upgrade.custo)
			_custo.add_theme_color_override("font_color", Color(0.91, 0.74, 0.46))

	var situacao: String = ""
	match estado:
		Estado.MAXIMIZADO:
			situacao = "Nível máximo"
		Estado.BLOQUEADO:
			situacao = upgrade.motivo_bloqueio if not upgrade.motivo_bloqueio.is_empty() else "Bloqueado"
		Estado.SEM_RECURSOS:
			situacao = "Recursos insuficientes"
		_:
			situacao = "Disponível"
	tooltip_text = "%s  +%d/%d\n%s\n%s" % [upgrade.nome, upgrade.nivel, upgrade.nivel_max, situacao, EstiloForja.custo_resumo(upgrade.custo)]

	if textura_fundo != null:
		_arte.texture = textura_fundo
		_arte.visible = true
		_arte.modulate = Color(0.45, 0.45, 0.45) if apagado else Color.WHITE
	else:
		_arte.visible = false
	z_index = 2 if (_hover or has_focus()) else (1 if selecionado else 0)
	_aplicar_estilos()
	_organizar()
	_trilhos.queue_redraw()


func _cor_simbolo(s: String) -> Color:
	match s:
		"espada":
			return Color(0.76, 0.75, 0.78)
		"chama":
			return Color(0.98, 0.43, 0.13)
		"cristal", "estrela":
			return Color(0.65, 0.43, 0.94)
		"coracao", "gota":
			return Color(0.84, 0.23, 0.29)
		"escudo":
			return Color(0.35, 0.52, 0.66)
		"raio":
			return Color(0.91, 0.73, 0.30)
		"olho", "asa":
			return Color(0.36, 0.72, 0.67)
		_:
			return EstiloForja.OURO


func _aplicar_estilos() -> void:
	if upgrade == null or _moldura_icone == null:
		return
	var apagado: bool = estado == Estado.SEM_RECURSOS or estado == Estado.BLOQUEADO
	var fundo := Color(0.14, 0.088, 0.060, 1.0)
	var borda := Color(0.80, 0.55, 0.28)
	if apagado:
		fundo = Color(0.085, 0.078, 0.083, 1.0)
		borda = Color(0.43, 0.35, 0.28)
	elif estado == Estado.MAXIMIZADO:
		fundo = Color(0.17, 0.12, 0.052, 1.0)
		borda = Color(1.0, 0.78, 0.34)

	var destaque: float = maxf(_destaque, 0.75 if selecionado else 0.0)
	var realce: Color = Color(0.73, 0.65, 0.55) if apagado else Color(1.0, 0.85, 0.52)
	borda = borda.lerp(realce, destaque if not selecionado else maxf(0.85, _destaque))
	fundo = fundo.lightened(0.07 * _destaque)
	_cor_borda = borda

	var brilho: Color = cor_estado()
	var brilho_tam: int = 0
	var brilho_alfa: float = 0.0
	if estado == Estado.MAXIMIZADO:
		brilho_tam = int(13.0 + 9.0 * destaque)
		brilho_alfa = 0.34 + 0.25 * destaque
	elif not apagado:
		brilho_tam = int(10.0 + 12.0 * destaque)
		brilho_alfa = 0.22 + 0.36 * destaque
	else:
		brilho = Color(0.70, 0.62, 0.53)
		brilho_tam = int(5.0 + 9.0 * destaque)
		brilho_alfa = 0.05 + 0.20 * destaque

	_estilo_brilho = EstiloForja.caixa(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 5,
		brilho_tam, Color(brilho.r, brilho.g, brilho.b, brilho_alfa))
	# O brilho é desenhado atrás de um corpo opaco.
	_estilo_brilho.bg_color = fundo
	_estilo_corpo = EstiloForja.caixa(fundo.darkened(0.2) if _pressionado else fundo, borda, 3, 4)

	_estilo_sombra = EstiloForja.caixa(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0), 0, 8,
		13, Color(0.0, 0.0, 0.0, 0.92))
	_estilo_sombra.bg_color = Color(0.0, 0.0, 0.0, 0.72)

	var vazio := StyleBoxEmpty.new()
	for nome_estado: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(nome_estado, vazio)

	_moldura_icone.add_theme_stylebox_override("panel", EstiloForja.caixa(
		Color(0.045, 0.038, 0.045, 0.95),
		Color(borda.r, borda.g, borda.b, 0.75), 1, 5))
	queue_redraw()
	_fundo_visual.queue_redraw()
	_borda_visual.queue_redraw()


func _desenhar_trilhos() -> void:
	if upgrade == null or _icone == null:
		return
	var w: float = size.x
	var h: float = size.y
	var k: float = clampf(minf(w / 150.0, h / 88.0), 0.55, 1.35)
	var pad: float = 10.0 * k
	var inicio: float = _nome.position.x
	var fim: float = _nivel.position.x - 3.0 * k
	var y: float = _nivel.position.y + _nivel.size.y * 0.55
	var c: Color = cor_estado()
	var total: int = clampi(upgrade.nivel_max, 1, 10)
	var disponivel: float = maxf(1.0, fim - inicio)
	var passo: float = disponivel / float(total)
	var largura: float = maxf(1.5, minf(passo - 2.5 * k, 12.0 * k))
	for i in total:
		var cheio: bool
		if upgrade.nivel_max <= 10:
			cheio = i < upgrade.nivel
		else:
			cheio = float(i) < 10.0 * float(upgrade.nivel) / float(maxi(upgrade.nivel_max, 1))
		var pc: Color = c if cheio else Color(0.25, 0.22, 0.21)
		if cheio and estado == Estado.MAXIMIZADO:
			pc = pc.lerp(Color(1.0, 0.94, 0.65), 0.25 + 0.25 * sin(_tempo * 2.4))
		_trilhos.draw_rect(Rect2(Vector2(inicio + float(i) * passo, y - 3.0 * k), Vector2(largura, 6.0 * k)), pc)

	var sy: float = h - 30.0 * k
	var lc: Color = Color(c.r, c.g, c.b, 0.28 if estado == Estado.DISPONIVEL or estado == Estado.MAXIMIZADO else 0.35)
	_trilhos.draw_line(Vector2(pad, sy), Vector2(w - pad, sy), lc, 1.0)
