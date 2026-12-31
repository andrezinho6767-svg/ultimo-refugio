extends Control
class_name PainelForja
## Interface desacoplada da Forja. Consulte README_INTEGRACAO.md.

signal upgrade_selecionado(id: String)
signal upgrade_confirmado(id: String)
signal fechado

@export_group("Disposição radial")
@export_range(40.0, 800.0, 1.0, "or_greater") var raio: float = 240.0:
	set(v):
		raio = v
		_aplicar_config_radial()
@export_range(-360.0, 360.0, 1.0) var angulo_inicial: float = -90.0:
	set(v):
		angulo_inicial = v
		_aplicar_config_radial()
## Ativado: amplia o círculo para aproveitar a área central.
## Desativado: usa "raio" como limite (em pixels lógicos, base 1280x720).
@export var ajustar_raio_automaticamente: bool = true:
	set(v):
		ajustar_raio_automaticamente = v
		_aplicar_config_radial()
@export_range(1.0, 1.6, 0.01) var proporcao_horizontal: float = 1.0:
	set(v):
		proporcao_horizontal = v
		_aplicar_config_radial()
@export var tamanho_botao: Vector2 = Vector2(154, 88):
	set(v):
		tamanho_botao = v
		_aplicar_config_radial()

@export_group("Comportamento")
@export var ocultar_ao_iniciar: bool = false
@export var girar_preview_3d: bool = true
@export var velocidade_runas: float = 0.09
## Desativa flutuação, rotação contínua, brasas e tremores.
@export var reduzir_movimento: bool = false:
	set(v):
		reduzir_movimento = v
		_aplicar_movimento()

@export_group("Arte pintada (opcional)")
@export var textura_fundo_painel: Texture2D:
	set(v):
		textura_fundo_painel = v
		_aplicar_arte()
@export var textura_fundo_lateral: Texture2D:
	set(v):
		textura_fundo_lateral = v
		_aplicar_arte()
@export var textura_anel_runas: Texture2D:
	set(v):
		textura_anel_runas = v
		_aplicar_arte()
@export var textura_moldura_central: Texture2D:
	set(v):
		textura_moldura_central = v
		_aplicar_arte()
@export var textura_botao_upgrade: Texture2D:
	set(v):
		textura_botao_upgrade = v
		_aplicar_arte()
@export var textura_botao_forjar: Texture2D:
	set(v):
		textura_botao_forjar = v
		_aplicar_arte()
@export var textura_icone_item_padrao: Texture2D:
	set(v):
		textura_icone_item_padrao = v
		_aplicar_arte()

const TEMA: Theme = preload("res://ui/forja/tema_forja.tres")
const CENA_BOTAO: PackedScene = preload("res://ui/forja/botao_upgrade_forja.tscn")

var _construido: bool = false
var _janela: Control
var _painel_fundo: Panel
var _fundo: ColorRect
var _arena: Control
var _radial: ContainerRadialForja
var _central: Control
var _anel: ColorRect
var _aro: ColorRect
var _icone_item: IconeForja
var _selo_item: Panel
var _selo_texto: Label
var _esquerda: Panel
var _direita: Panel
var _artes_laterais: Array[TextureRect] = []
var _lista_item: VBoxContainer
var _lista_detalhe: VBoxContainer
var _rolagem_item: ScrollContainer
var _rolagem_detalhe: ScrollContainer
var _confirmar: Button
var _arte_confirmar: TextureRect
var _fechar: Button
var _titulo: Label
var _subtitulo: Label
var _mensagem: Label
var _fundo_mensagem: Panel
var _dica: Label
var _dica_direita: Label
var _rodape: RodapeForja
var _flash: ColorRect
var _particulas: CPUParticles2D
var _brasas: CPUParticles2D
var _ornamento: MolduraForja

var _preview_container: SubViewportContainer
var _viewport: SubViewport
var _pivot_3d: Node3D
var _camera: Camera3D
var _modelo_atual: Variant = null
var _modelo_no: Node3D

var _item: Dictionary = {}
var _upgrades: Array[UpgradeForja] = []
var _botoes: Array[BotaoUpgradeForja] = []
var _recursos: Dictionary = {}
var _tem_recursos: bool = false
var _selecionado: String = ""
var _pendente: bool = false
var _id_pendente: String = ""
var _aberto: bool = false
var _sinais_internos: bool = false
var _foco_anterior: WeakRef

var _tween_item: Tween
var _tween_confirmar: Tween
var _tween_feedback: Tween
var _tween_mensagem: Tween
var _tween_abertura: Tween
var _brilho_central: float = 0.0
var _tempo_flutuacao: float = 0.0
var _eixo_analogico: int = 0


func _ready() -> void:
	_construir()
	if ocultar_ao_iniciar and not _aberto:
		visible = false
		_ativo_preview(false)
	else:
		_ativo_preview(true)
	if _aberto:
		_focar_inicial.call_deferred()
		_configurar_foco()


func _construir() -> void:
	if _construido:
		return
	_construido = true
	if theme == null:
		theme = TEMA
	mouse_filter = Control.MOUSE_FILTER_STOP
	if process_mode == Node.PROCESS_MODE_INHERIT:
		process_mode = Node.PROCESS_MODE_ALWAYS

	var escurecer := ColorRect.new()
	escurecer.name = "Escurecimento"
	escurecer.color = Color(0.015, 0.012, 0.02, 0.78)
	escurecer.mouse_filter = Control.MOUSE_FILTER_STOP
	EstiloForja.cheio(escurecer)
	add_child(escurecer)

	_janela = Control.new()
	_janela.name = "Janela"
	_janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_janela)

	_painel_fundo = Panel.new()
	_painel_fundo.name = "Fundo"
	_painel_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel_fundo.add_theme_stylebox_override("panel", EstiloForja.caixa(
		Color(0.055, 0.045, 0.05), Color(0.57, 0.40, 0.22), 2, 10, 28, Color(0, 0, 0, 0.85)))
	EstiloForja.cheio(_painel_fundo)
	_janela.add_child(_painel_fundo)

	_fundo = _criar_shader_rect("FundoProcedural", preload("res://ui/forja/shaders/fundo_forja.gdshader"))
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundo.offset_left = 3
	_fundo.offset_top = 3
	_fundo.offset_right = -3
	_fundo.offset_bottom = -3
	_janela.add_child(_fundo)

	_brasas = _criar_particulas(26, false)
	_brasas.name = "BrasasAmbiente"
	_brasas.lifetime = 4.5
	_brasas.preprocess = 4.0
	_brasas.explosiveness = 0.0
	_brasas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_brasas.direction = Vector2(0, -1)
	_brasas.spread = 30.0
	_brasas.gravity = Vector2(0, -5)
	_brasas.initial_velocity_min = 15.0
	_brasas.initial_velocity_max = 45.0
	_brasas.scale_amount_min = 0.035
	_brasas.scale_amount_max = 0.10
	_brasas.color = Color(1.0, 0.48, 0.15, 0.65)
	_janela.add_child(_brasas)

	_titulo = EstiloForja.rotulo("FORJA", 28, EstiloForja.OURO, true, HORIZONTAL_ALIGNMENT_CENTER)
	_titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_titulo.add_theme_constant_override("shadow_offset_x", 0)
	_titulo.add_theme_constant_override("shadow_offset_y", 2)
	_janela.add_child(_titulo)

	_subtitulo = EstiloForja.rotulo("ÚLTIMO REFÚGIO", 13, EstiloForja.TEXTO_SUAVE, true)
	_janela.add_child(_subtitulo)

	_fechar = Button.new()
	_fechar.name = "Fechar"
	_fechar.text = "×"
	_fechar.tooltip_text = "Fechar (Esc / B)"
	_fechar.add_theme_font_size_override("font_size", 28)
	_fechar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fechar.pressed.connect(fechar)
	_janela.add_child(_fechar)

	var cabecalho := Control.new()
	cabecalho.name = "LinhaCabecalho"
	cabecalho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_janela.add_child(cabecalho)
	cabecalho.draw.connect(func() -> void:
		var y: float = cabecalho.size.y * 0.5
		var w: float = cabecalho.size.x
		var ouro := Color(0.78, 0.56, 0.29, 0.9)
		cabecalho.draw_line(Vector2(20, y), Vector2(w - 20, y), ouro, 1.0, true)
		cabecalho.draw_line(Vector2(34, y + 3), Vector2(w - 34, y + 3), Color(0.45, 0.30, 0.17, 0.7), 1.0, true)
		for fracao: float in [0.08, 0.25, 0.38, 0.5, 0.62, 0.75, 0.92]:
			var c := Vector2(w * fracao, y)
			var r: float = 5.0 if fracao == 0.5 else 3.0
			cabecalho.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r-2, 0), c + Vector2(0, -r-1),
				c + Vector2(r+2, 0), c + Vector2(0, r+1)
			]), Color(0.06, 0.04, 0.035))
			cabecalho.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r, 0), c + Vector2(0, -r+1),
				c + Vector2(r, 0), c + Vector2(0, r-1)
			]), ouro)
		# Flancos do título, acima da linha divisória.
		for lado: float in [-1.0, 1.0]:
			var origem := Vector2(w * 0.5 + lado * 66.0, y - 23.0)
			for k in 3:
				var pontos := PackedVector2Array()
				for j in 13:
					var t: float = float(j) / 12.0
					var xx: float = t * (76.0 - float(k) * 15.0)
					var yy: float = sin(t * TAU) * (5.0 - float(k) * 1.5) if k == 0 else 0.0
					if k == 1:
						yy = -sin(t * PI) * 7.0
					elif k == 2:
						yy = sin(t * PI) * 7.0
					pontos.append(origem + Vector2(lado * (8.0 + xx), yy))
				cabecalho.draw_polyline(pontos, Color(ouro.r, ouro.g, ouro.b, 0.8 - float(k)*0.2), 1.2, true)
			var d := origem
			cabecalho.draw_colored_polygon(PackedVector2Array([
				d + Vector2(0, -5), d + Vector2(5, 0), d + Vector2(0, 5), d + Vector2(-5, 0)
			]), ouro)
	)

	_arena = Control.new()
	_arena.name = "Arena"
	_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_janela.add_child(_arena)

	_radial = ContainerRadialForja.new()
	_radial.name = "UpgradesRadiais"
	EstiloForja.cheio(_radial)
	_arena.add_child(_radial)
	_radial.layout_alterado.connect(_organizar_central)
	_aplicar_config_radial()

	_central = Control.new()
	_central.name = "ItemCentral"
	_central.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.add_child(_central)

	_anel = _criar_shader_rect("AnelRunas", preload("res://ui/forja/shaders/anel_runas.gdshader"))
	EstiloForja.cheio(_anel)
	_central.add_child(_anel)

	_aro = _criar_shader_rect("MolduraItem", preload("res://ui/forja/shaders/aro_item.gdshader"))
	_central.add_child(_aro)

	_preview_container = SubViewportContainer.new()
	_preview_container.name = "Preview3D"
	_preview_container.stretch = true
	_preview_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_container.visible = false
	_central.add_child(_preview_container)

	_viewport = SubViewport.new()
	_viewport.name = "SubViewport"
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.size = Vector2i(256, 256)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_preview_container.add_child(_viewport)

	var mundo := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.67, 0.78)
	env.ambient_light_energy = 1.3
	mundo.environment = env
	_viewport.add_child(mundo)

	_camera = Camera3D.new()
	_camera.fov = 35.0
	_camera.position = Vector3(0, 0, 4.1)
	_camera.current = true
	_viewport.add_child(_camera)

	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-30, -35, 0)
	luz.light_color = Color(1.0, 0.85, 0.68)
	luz.light_energy = 1.6
	_viewport.add_child(luz)
	var luz2 := DirectionalLight3D.new()
	luz2.rotation_degrees = Vector3(-15, 145, 0)
	luz2.light_color = Color(0.62, 0.43, 1.0)
	luz2.light_energy = 1.3
	_viewport.add_child(luz2)

	_pivot_3d = Node3D.new()
	_viewport.add_child(_pivot_3d)

	_icone_item = IconeForja.new()
	_icone_item.name = "IconeItem"
	_central.add_child(_icone_item)

	_selo_item = Panel.new()
	_selo_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selo_item.add_theme_stylebox_override("panel", EstiloForja.caixa(
		Color(0.09, 0.06, 0.05, 0.98), EstiloForja.OURO, 1, 10, 5, Color(0, 0, 0, 0.7)))
	_central.add_child(_selo_item)
	_selo_texto = EstiloForja.rotulo("", 15, EstiloForja.OURO_CLARO, true, HORIZONTAL_ALIGNMENT_CENTER)
	EstiloForja.cheio(_selo_texto)
	_selo_item.add_child(_selo_texto)

	_particulas = _criar_particulas(48, true)
	_particulas.name = "ParticulasResultado"
	_arena.add_child(_particulas)

	_esquerda = _criar_lateral("PainelItem")
	_direita = _criar_lateral("PainelUpgrade")
	_rolagem_item = _criar_rolagem(_esquerda)
	_rolagem_detalhe = _criar_rolagem(_direita)
	_lista_item = _rolagem_item.get_child(0) as VBoxContainer
	_lista_detalhe = _rolagem_detalhe.get_child(0) as VBoxContainer

	_confirmar = Button.new()
	_confirmar.name = "Confirmar"
	_confirmar.text = "FORJAR"
	_confirmar.theme_type_variation = &"BotaoForjar"
	_confirmar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_confirmar.pressed.connect(_ao_confirmar)
	_confirmar.button_down.connect(func() -> void: _animar_confirmar(0.96))
	_confirmar.button_up.connect(func() -> void: _animar_confirmar(1.0))
	_confirmar.mouse_entered.connect(func() -> void: _animar_confirmar(1.025))
	_confirmar.mouse_exited.connect(func() -> void: _animar_confirmar(1.0))
	_confirmar.resized.connect(func() -> void: _confirmar.pivot_offset = _confirmar.size * 0.5)
	_direita.add_child(_confirmar)

	_arte_confirmar = EstiloForja.textura_ret(null)
	_arte_confirmar.show_behind_parent = true
	_confirmar.add_child(_arte_confirmar)

	_rodape = RodapeForja.new()
	_rodape.name = "RodapeOrnamentado"
	_janela.add_child(_rodape)

	_mensagem = EstiloForja.rotulo("", 18, EstiloForja.OURO_CLARO, false, HORIZONTAL_ALIGNMENT_CENTER)
	_mensagem.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	_mensagem.add_theme_constant_override("outline_size", 3)
	_mensagem.add_theme_font_size_override("font_size", 16)
	_fundo_mensagem = Panel.new()
	_fundo_mensagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo_mensagem.add_theme_stylebox_override("panel", EstiloForja.caixa(
		Color(0.105, 0.070, 0.052, 1.0), Color(0, 0, 0, 0), 0, 2))
	_fundo_mensagem.visible = false
	_janela.add_child(_fundo_mensagem)
	_janela.add_child(_mensagem)

	_dica = EstiloForja.rotulo("← →  Navegar    ·    LB / RB ou Q / E  Alternar", 15,
		Color(0.87, 0.79, 0.65), false, HORIZONTAL_ALIGNMENT_CENTER)
	_rodape.add_child(_dica)
	_dica_direita = EstiloForja.rotulo("X / F  Ir para Forjar    ·    Esc / B  Fechar", 15,
		Color(0.87, 0.79, 0.65), false, HORIZONTAL_ALIGNMENT_CENTER)
	_rodape.add_child(_dica_direita)

	_ornamento = MolduraForja.new()
	_ornamento.name = "Ornamentos"
	EstiloForja.cheio(_ornamento)
	_janela.add_child(_ornamento)

	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	EstiloForja.cheio(_flash)
	_janela.add_child(_flash)

	resized.connect(_organizar)
	visibility_changed.connect(_ao_mudar_visibilidade)
	_aplicar_arte()
	_organizar()
	_atualizar_tudo()


func _criar_shader_rect(nome_no: String, shader: Shader) -> ColorRect:
	var r := ColorRect.new()
	r.name = nome_no
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = shader
	r.material = m
	return r


func _criar_lateral(nome_no: String) -> Panel:
	var p := Panel.new()
	p.name = nome_no
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.clip_contents = true
	p.add_theme_stylebox_override("panel", EstiloForja.caixa(
		Color(0.065, 0.055, 0.062, 0.91), Color(0.43, 0.30, 0.18), 1, 7, 12, Color(0, 0, 0, 0.45)))
	_janela.add_child(p)
	var arte := EstiloForja.textura_ret(textura_fundo_lateral)
	p.add_child(arte)
	_artes_laterais.append(arte)
	var borda := MolduraForja.new()
	borda.secundaria = true
	EstiloForja.cheio(borda)
	p.add_child(borda)
	return p


func _criar_rolagem(p: Panel) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	s.focus_mode = Control.FOCUS_NONE
	p.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	s.add_child(v)
	return s


func _criar_particulas(quantidade: int, unico: bool) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = quantidade
	p.texture = EstiloForja.textura_brilho()
	p.local_coords = true
	p.one_shot = unico
	p.emitting = not unico
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	if unico:
		p.lifetime = 0.95
		p.explosiveness = 0.92
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 35.0
		p.direction = Vector2.UP
		p.spread = 180.0
		p.gravity = Vector2(0, 180)
		p.initial_velocity_min = 100.0
		p.initial_velocity_max = 280.0
		p.damping_min = 40.0
		p.damping_max = 90.0
		p.scale_amount_min = 0.10
		p.scale_amount_max = 0.30
	return p


# ---------------------------------------------------------------- API pública

## Abre o painel. upgrades aceita Array de UpgradeForja, Array de Dictionary
## ou uma mistura dos dois. item_data["recursos"] é opcional.
func abrir(item_data: Dictionary, upgrades: Array) -> void:
	_construir()
	if not _aberto and is_inside_tree():
		var anterior: Control = get_viewport().gui_get_focus_owner()
		if anterior != null and not is_ancestor_of(anterior):
			_foco_anterior = weakref(anterior)
		else:
			_foco_anterior = null

	_item = item_data.duplicate()
	_upgrades = _converter_lista(upgrades)
	_tem_recursos = item_data.has("recursos") and item_data["recursos"] is Dictionary
	_recursos = (item_data["recursos"] as Dictionary).duplicate() if _tem_recursos else {}
	_pendente = false
	_id_pendente = ""
	_selecionado = ""
	if not _upgrades.is_empty():
		_selecionado = _upgrades[0].id

	_aberto = true
	visible = true
	_mensagem.text = ""
	_limpar_feedback()
	_sincronizar_modelo_item()
	_reconstruir_botoes(true)
	_atualizar_tudo()
	_organizar()
	_rolagem_item.scroll_vertical = 0
	_rolagem_detalhe.scroll_vertical = 0

	if _tween_abertura and _tween_abertura.is_valid():
		_tween_abertura.kill()
	_janela.modulate.a = 0.0
	_tween_abertura = create_tween()
	_tween_abertura.tween_property(_janela, "modulate:a", 1.0, 0.18)

	if is_inside_tree():
		_focar_inicial.call_deferred()
	if not _selecionado.is_empty():
		upgrade_selecionado.emit(_selecionado)


## Atualização parcial enviada pela lógica do jogo.
## Chaves aceitas:
##   "item": Dictionary completo do item (saldo só muda se "recursos" vier abaixo)
##   "upgrades": Array completo, substitui a lista
##   "upgrade": UpgradeForja completo ou Dictionary parcial com "id"
##   "recursos": Dictionary com o saldo atual
##   "resultado": {"sucesso": bool, "mensagem": String}
##   "liberar": true para desbloquear a confirmação sem animação
func atualizar_estado(estado: Dictionary) -> void:
	_construir()
	if estado.has("item") and estado["item"] is Dictionary:
		_item = (estado["item"] as Dictionary).duplicate()
		_sincronizar_modelo_item()

	if estado.has("recursos") and estado["recursos"] is Dictionary:
		_recursos = (estado["recursos"] as Dictionary).duplicate()
		_tem_recursos = true

	if estado.has("upgrades") and estado["upgrades"] is Array:
		_upgrades = _converter_lista(estado["upgrades"] as Array)
		_reconstruir_botoes(false)

	if estado.has("upgrade"):
		var dado: Variant = estado["upgrade"]
		var id_up: String = ""
		if dado is UpgradeForja:
			id_up = (dado as UpgradeForja).id
		elif dado is Dictionary:
			id_up = str((dado as Dictionary).get("id", ""))
		var idx: int = _indice(id_up)
		if idx >= 0:
			if dado is Dictionary:
				_upgrades[idx].aplicar(dado as Dictionary)
			else:
				_upgrades[idx] = UpgradeForja.de_variante(dado)
		elif not id_up.is_empty():
			var novo: UpgradeForja = UpgradeForja.de_variante(dado)
			if novo != null:
				_upgrades.append(novo)
				_reconstruir_botoes(false)

	if _indice(_selecionado) < 0:
		_selecionado = _upgrades[0].id if not _upgrades.is_empty() else ""
		if _aberto and not _selecionado.is_empty():
			upgrade_selecionado.emit(_selecionado)

	if estado.has("resultado") or bool(estado.get("liberar", false)):
		_pendente = false
		_id_pendente = ""

	_atualizar_tudo()
	_configurar_foco()
	_restaurar_foco_se_necessario()

	if estado.has("resultado") and estado["resultado"] is Dictionary:
		var res: Dictionary = estado["resultado"] as Dictionary
		mostrar_resultado(bool(res.get("sucesso", false)), str(res.get("mensagem", "")))


func mostrar_resultado(sucesso: bool, mensagem: String = "") -> void:
	_construir()
	_pendente = false
	_id_pendente = ""
	_atualizar_tudo()
	_configurar_foco()
	_restaurar_foco_se_necessario()
	if not visible:
		return

	var texto: String = mensagem
	if texto.is_empty():
		texto = "Aprimoramento concluído!" if sucesso else "A forja falhou."
	var cor: Color = Color(1.0, 0.66, 0.28) if sucesso else EstiloForja.VERMELHO
	_mensagem.text = texto
	_mensagem.add_theme_color_override("font_color", cor.lightened(0.2))
	_mensagem.modulate.a = 1.0

	if _tween_mensagem and _tween_mensagem.is_valid():
		_tween_mensagem.kill()
	_tween_mensagem = create_tween()
	_tween_mensagem.tween_interval(2.3)
	_tween_mensagem.tween_property(_mensagem, "modulate:a", 0.0, 0.6)

	_limpar_feedback()
	_particulas.position = _arena.size * 0.5
	_particulas.color = cor
	_particulas.restart()
	_particulas.emitting = true

	_flash.color = Color(cor.r, cor.g, cor.b, 0.22 if sucesso else 0.17)
	_tween_feedback = create_tween().set_parallel(true)
	_tween_feedback.tween_property(_flash, "color:a", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	_tween_feedback.tween_method(_definir_brilho, 1.0, 0.0, 0.65)
	_tween_feedback.tween_method(_tremer, 1.0, 0.0, 0.42 if not sucesso else 0.25)

	if _tween_item and _tween_item.is_valid():
		_tween_item.kill()
	var miolo: Control = _preview_container if _preview_container.visible else _icone_item
	miolo.pivot_offset = miolo.size * 0.5
	miolo.scale = Vector2.ONE * (1.16 if sucesso else 0.94)
	_tween_item = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_item.tween_property(miolo, "scale", Vector2.ONE, 0.4)


func fechar() -> void:
	if not _construido:
		visible = false
		return
	if not _aberto and not visible:
		return
	_aberto = false
	_pendente = false
	_id_pendente = ""
	visible = false
	_limpar_feedback()
	if _foco_anterior != null:
		var anterior: Variant = _foco_anterior.get_ref()
		if anterior is Control and is_instance_valid(anterior):
			var c := anterior as Control
			if c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE:
				c.grab_focus()
	_foco_anterior = null
	fechado.emit()


func selecionar(id: String) -> void:
	if _indice(id) < 0:
		return
	var mudou: bool = _selecionado != id
	_selecionado = id
	if _construido:
		_atualizar_botoes()
		_preencher_item()
		_preencher_detalhes()
		_configurar_foco()
	if mudou:
		if _construido:
			_rolagem_detalhe.scroll_vertical = 0
		upgrade_selecionado.emit(id)


func obter_upgrade_selecionado() -> String:
	return _selecionado


func esta_aguardando_resultado() -> bool:
	return _pendente


## Aceita PackedScene, Node3D ou null (volta ao ícone 2D).
## O painel assume a propriedade do Node3D recebido e o libera ao trocar o item.
func definir_preview_3d(modelo: Variant) -> void:
	_construir()
	if modelo is Node3D and _modelo_no != null and modelo == _modelo_no:
		return
	_limpar_modelo()
	_modelo_atual = modelo
	var no: Node3D = null
	if modelo is PackedScene:
		var inst: Node = (modelo as PackedScene).instantiate()
		if inst is Node3D:
			no = inst as Node3D
		else:
			push_warning("Forja: a cena de preview precisa ter raiz Node3D.")
			inst.free()
	elif modelo is Node3D:
		no = modelo as Node3D
	elif modelo != null:
		push_warning("Forja: preview 3D aceita apenas PackedScene, Node3D ou null.")

	if no != null:
		var ajuste := Node3D.new()
		ajuste.name = "Ajuste"
		_pivot_3d.add_child(ajuste)
		if no.get_parent() != null:
			no.get_parent().remove_child(no)
		ajuste.add_child(no)
		_modelo_no = no
		var limites: Array[AABB] = []
		_coletar_aabb(no, Transform3D.IDENTITY, limites, true)
		var caixa := AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
		if not limites.is_empty():
			caixa = limites[0]
			for i in range(1, limites.size()):
				caixa = caixa.merge(limites[i])
		var centro: Vector3 = caixa.get_center()
		var raio_modelo: float = maxf(caixa.size.length() * 0.5, 0.001)
		var escala: float = 1.35 / raio_modelo
		ajuste.scale = Vector3.ONE * escala
		ajuste.position = -centro * escala
		_pivot_3d.rotation = Vector3.ZERO
		_camera.position = Vector3(0, 0, 4.1)

	_preview_container.visible = no != null
	_icone_item.visible = no == null
	_ativo_preview(visible)


## Permite adicionar iluminação ou uma cena própria ao preview.
## Ao usar diretamente, torne o pai "Preview3D" visível e ative o SubViewport.
func obter_viewport_preview() -> SubViewport:
	_construir()
	return _viewport


func obter_container_radial() -> ContainerRadialForja:
	_construir()
	return _radial


# ---------------------------------------------------------------- internos

func _converter_lista(dados: Array) -> Array[UpgradeForja]:
	var lista: Array[UpgradeForja] = []
	var usados: Dictionary = {}
	for dado: Variant in dados:
		var u: UpgradeForja = UpgradeForja.de_variante(dado)
		if u == null:
			continue
		if u.id.is_empty():
			push_warning("Forja: upgrade com id vazio foi ignorado.")
			continue
		if usados.has(u.id):
			push_warning("Forja: id de upgrade duplicado ignorado: " + u.id)
			continue
		usados[u.id] = true
		lista.append(u)
	return lista


func _indice(id: String) -> int:
	for i in _upgrades.size():
		if _upgrades[i].id == id:
			return i
	return -1


func _atual() -> UpgradeForja:
	var i: int = _indice(_selecionado)
	return _upgrades[i] if i >= 0 else null


func _falta_recurso(chave: Variant, quantidade: Variant) -> bool:
	if not _tem_recursos:
		return false
	return float(_recursos.get(chave, 0)) < float(quantidade)


func _estado(u: UpgradeForja) -> BotaoUpgradeForja.Estado:
	if u.maximizado():
		return BotaoUpgradeForja.Estado.MAXIMIZADO
	if u.bloqueado:
		return BotaoUpgradeForja.Estado.BLOQUEADO
	if u.sem_recursos:
		return BotaoUpgradeForja.Estado.SEM_RECURSOS
	for k: Variant in u.custo:
		if _falta_recurso(k, u.custo[k]):
			return BotaoUpgradeForja.Estado.SEM_RECURSOS
	return BotaoUpgradeForja.Estado.DISPONIVEL


func _reconstruir_botoes(forcar: bool) -> void:
	var iguais: bool = not forcar and _botoes.size() == _upgrades.size()
	if iguais:
		for i in _botoes.size():
			if _botoes[i].upgrade == null or _botoes[i].upgrade.id != _upgrades[i].id:
				iguais = false
				break
	if iguais:
		_atualizar_botoes()
		return

	_sinais_internos = true
	for b in _botoes:
		_radial.remove_child(b)
		b.queue_free()
	_botoes.clear()
	for i in _upgrades.size():
		var u: UpgradeForja = _upgrades[i]
		var b := CENA_BOTAO.instantiate() as BotaoUpgradeForja
		b.name = "Upgrade_%d" % i
		b.textura_fundo = textura_botao_upgrade
		b.fase = float(i) * 2.15
		b.reduzir_movimento = reduzir_movimento
		_radial.add_child(b)
		b.configurar(u, _estado(u), u.id == _selecionado)
		var id_botao: String = u.id
		b.pressed.connect(func() -> void: _ao_pressionar_upgrade(id_botao))
		b.focus_entered.connect(func() -> void:
			if not _sinais_internos:
				selecionar(id_botao)
			_radial.queue_redraw()
		)
		_botoes.append(b)
	_sinais_internos = false
	_radial.queue_sort()
	_configurar_foco()


func _atualizar_botoes() -> void:
	for i in mini(_botoes.size(), _upgrades.size()):
		var u: UpgradeForja = _upgrades[i]
		_botoes[i].configurar(u, _estado(u), u.id == _selecionado)
	if _radial:
		_radial.queue_redraw()


func _atualizar_tudo() -> void:
	if not _construido or _lista_detalhe == null:
		return
	_atualizar_botoes()
	var raridade: Color = EstiloForja.cor_raridade(_item)
	(_aro.material as ShaderMaterial).set_shader_parameter("cor_raridade", raridade)
	(_anel.material as ShaderMaterial).set_shader_parameter("cor_magia", raridade)

	var tex: Variant = _item.get("icone", null)
	_icone_item.textura = tex as Texture2D if tex is Texture2D else textura_icone_item_padrao
	_icone_item.simbolo = str(_item.get("simbolo", "espada"))
	_icone_item.cor = raridade.lerp(Color(0.90, 0.87, 0.92), 0.30)
	_selo_item.visible = _item.has("nivel")
	_selo_texto.text = "+%d" % int(_item.get("nivel", 0))
	_preencher_item()
	_preencher_detalhes()


func _limpar_lista(v: VBoxContainer) -> void:
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()


func _paragrafo(texto: String, tamanho: int = 16, cor: Color = EstiloForja.TEXTO) -> Label:
	var l := EstiloForja.rotulo(texto, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _secao(v: VBoxContainer, texto: String) -> void:
	var l := EstiloForja.rotulo(texto, 13, EstiloForja.OURO, true)
	l.custom_minimum_size.y = 22
	v.add_child(l)
	var linha := HSeparator.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(linha)


func _linha(v: VBoxContainer, esquerda: String, direita: String,
		cor_esquerda: Color = EstiloForja.TEXTO, cor_direita: Color = EstiloForja.TEXTO,
		tamanho: int = 16, destaque: bool = false) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := EstiloForja.caixa(
		Color(0.30, 0.16, 0.07, 0.40) if destaque else Color(1, 1, 1, 0.025),
		Color(0, 0, 0, 0), 0, 3)
	bg.content_margin_left = 7
	bg.content_margin_right = 7
	bg.content_margin_top = 4
	bg.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", bg)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	var a := EstiloForja.rotulo(esquerda, tamanho, cor_esquerda)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b := EstiloForja.rotulo(direita, tamanho, cor_direita, false, HORIZONTAL_ALIGNMENT_RIGHT)
	h.add_child(a)
	h.add_child(b)
	v.add_child(p)


func _espaco(v: VBoxContainer, altura: float = 6.0) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = altura
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)


func _preencher_item() -> void:
	_limpar_lista(_lista_item)
	if _item.is_empty():
		_lista_item.add_child(_paragrafo("Nenhum item selecionado.", 16, EstiloForja.TEXTO_SUAVE))
		return
	var raridade: Color = EstiloForja.cor_raridade(_item)
	var tipo: String = str(_item.get("tipo", ""))
	var nome_raridade: String = str(_item.get("raridade", "Comum"))
	if not nome_raridade.is_empty():
		nome_raridade = nome_raridade.left(1).to_upper() + nome_raridade.substr(1)

	_lista_item.add_child(EstiloForja.rotulo("EQUIPAMENTO", 13, EstiloForja.OURO, true))
	var nome := _paragrafo(str(_item.get("nome", "Item")), 25, raridade)
	nome.theme_type_variation = &"TituloForja"
	_lista_item.add_child(nome)

	var sub: String = nome_raridade if tipo.is_empty() else nome_raridade + "  ·  " + tipo
	_lista_item.add_child(_paragrafo(sub, 15, raridade.lerp(EstiloForja.TEXTO, 0.25)))

	var descricao: String = str(_item.get("descricao", ""))
	if not descricao.is_empty():
		_lista_item.add_child(_paragrafo(descricao, 15, EstiloForja.TEXTO_SUAVE))

	_espaco(_lista_item, 4)
	_secao(_lista_item, "ATRIBUTOS ATUAIS")
	var stats: Dictionary = _item.get("stats", {})
	var u: UpgradeForja = _atual()
	for k: Variant in stats:
		var afetado: bool = u != null and not u.maximizado() and u.deltas_stats.has(k)
		_linha(_lista_item, str(k),
			EstiloForja.numero(EstiloForja.valor_stat(stats[k])) + EstiloForja.sufixo_stat(_item, k),
			EstiloForja.OURO_CLARO if afetado else EstiloForja.TEXTO,
			EstiloForja.OURO_CLARO if afetado else Color(0.95, 0.91, 0.83), 16, afetado)

	if _tem_recursos:
		_espaco(_lista_item, 4)
		_secao(_lista_item, "SEUS RECURSOS")
		for k: Variant in _recursos:
			var falta: bool = u != null and not u.maximizado() and u.custo.has(k) and _falta_recurso(k, u.custo[k])
			_linha(_lista_item, str(k), EstiloForja.numero(_recursos[k]),
				EstiloForja.TEXTO_SUAVE, EstiloForja.VERMELHO if falta else EstiloForja.OURO_CLARO, 15)


func _preencher_detalhes() -> void:
	if _lista_detalhe == null:
		return
	var rolagem: int = _rolagem_detalhe.scroll_vertical
	_limpar_lista(_lista_detalhe)
	var u: UpgradeForja = _atual()
	if u == null:
		_lista_detalhe.add_child(_paragrafo("Este item não possui aprimoramentos.", 16, EstiloForja.TEXTO_SUAVE))
		_confirmar.disabled = true
		_confirmar.text = "FORJAR"
		return

	var e: BotaoUpgradeForja.Estado = _estado(u)
	_lista_detalhe.add_child(EstiloForja.rotulo("APRIMORAMENTO", 13, EstiloForja.OURO, true))

	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_theme_constant_override("separation", 10)
	var ic := IconeForja.new()
	ic.custom_minimum_size = Vector2(44, 44)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.simbolo = u.simbolo
	ic.textura = u.icone
	var idx: int = _indice(u.id)
	if idx >= 0 and idx < _botoes.size():
		ic.cor = _botoes[idx].cor_estado() if e != BotaoUpgradeForja.Estado.DISPONIVEL else Color(0.93, 0.62, 0.30)
	ic.apagado = e == BotaoUpgradeForja.Estado.BLOQUEADO or e == BotaoUpgradeForja.Estado.SEM_RECURSOS
	topo.add_child(ic)

	var nomes := VBoxContainer.new()
	nomes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nomes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomes.add_theme_constant_override("separation", 0)
	var titulo := _paragrafo(u.nome, 22, Color(1.0, 0.80, 0.38) if e == BotaoUpgradeForja.Estado.MAXIMIZADO else Color(0.94, 0.84, 0.65))
	titulo.theme_type_variation = &"TituloForja"
	nomes.add_child(titulo)
	var nivel_txt: String = "Nível máximo  +%d" % u.nivel if u.maximizado() else "Nível +%d  →  +%d    (máx. %d)" % [u.nivel, u.nivel + 1, u.nivel_max]
	nomes.add_child(_paragrafo(nivel_txt, 15, EstiloForja.TEXTO_SUAVE))
	topo.add_child(nomes)
	_lista_detalhe.add_child(topo)

	if not u.descricao.is_empty():
		_lista_detalhe.add_child(_paragrafo(u.descricao, 16, EstiloForja.TEXTO))

	_espaco(_lista_detalhe, 2)
	_secao(_lista_detalhe, "PRÉVIA DO APRIMORAMENTO")
	var stats: Dictionary = _item.get("stats", {})
	if u.maximizado():
		_lista_detalhe.add_child(_paragrafo("Este aprimoramento atingiu o nível máximo.", 16, EstiloForja.OURO_CLARO))
	elif u.deltas_stats.is_empty():
		_lista_detalhe.add_child(_paragrafo("Sem alteração de atributos.", 15, EstiloForja.TEXTO_SUAVE))
	else:
		for k: Variant in u.deltas_stats:
			var atual: Variant = EstiloForja.valor_stat(stats.get(k, 0))
			var delta: Variant = u.deltas_stats[k]
			var suf: String = EstiloForja.sufixo_stat(_item, k)
			var antes: String = EstiloForja.numero(atual) + suf
			var depois: String = ""
			var cor: Color = EstiloForja.VERDE
			if (atual is int or atual is float) and (delta is int or delta is float):
				depois = EstiloForja.numero(float(atual) + float(delta)) + suf
				if float(delta) < 0.0:
					cor = EstiloForja.VERMELHO
			else:
				depois = str(delta)
			_linha(_lista_detalhe, str(k), antes + "  →  " + depois, EstiloForja.TEXTO, cor, 16, true)

	_espaco(_lista_detalhe, 2)
	_secao(_lista_detalhe, "CUSTO  (SALDO / NECESSÁRIO)" if _tem_recursos and not u.maximizado() and not u.custo.is_empty() else "CUSTO")
	if u.maximizado():
		_lista_detalhe.add_child(_paragrafo("—", 16, EstiloForja.TEXTO_SUAVE))
	elif u.custo.is_empty():
		_lista_detalhe.add_child(_paragrafo("Gratuito", 16, EstiloForja.VERDE))
	else:
		for k: Variant in u.custo:
			var falta: bool = _falta_recurso(k, u.custo[k])
			var valor: String = EstiloForja.numero(u.custo[k])
			if _tem_recursos:
				valor = "%s / %s" % [EstiloForja.numero(_recursos.get(k, 0)), valor]
			_linha(_lista_detalhe, str(k), valor, EstiloForja.TEXTO,
				EstiloForja.VERMELHO if falta else EstiloForja.OURO_CLARO, 16)

	var aviso: String = ""
	var cor_aviso: Color = EstiloForja.TEXTO_SUAVE
	match e:
		BotaoUpgradeForja.Estado.BLOQUEADO:
			aviso = u.motivo_bloqueio if not u.motivo_bloqueio.is_empty() else "Aprimoramento bloqueado."
			cor_aviso = Color(0.75, 0.65, 0.60)
		BotaoUpgradeForja.Estado.SEM_RECURSOS:
			aviso = "Recursos insuficientes para este aprimoramento."
			cor_aviso = EstiloForja.VERMELHO
		_:
			pass
	var chance: Variant = _item.get("chance_sucesso", null)
	if not u.maximizado() and chance != null:
		_lista_detalhe.add_child(_paragrafo("Chance de sucesso: %s%%" % EstiloForja.numero(chance), 15, EstiloForja.TEXTO_SUAVE))
	if not aviso.is_empty():
		_lista_detalhe.add_child(_paragrafo(aviso, 15, cor_aviso))

	_confirmar.disabled = _pendente or e != BotaoUpgradeForja.Estado.DISPONIVEL
	if _pendente:
		_confirmar.text = "FORJANDO..."
	elif e == BotaoUpgradeForja.Estado.MAXIMIZADO:
		_confirmar.text = "NÍVEL MÁXIMO"
	elif e == BotaoUpgradeForja.Estado.BLOQUEADO:
		_confirmar.text = "BLOQUEADO"
	elif e == BotaoUpgradeForja.Estado.SEM_RECURSOS:
		_confirmar.text = "SEM RECURSOS"
	else:
		_confirmar.text = "FORJAR"
	_arte_confirmar.modulate = Color(0.4, 0.4, 0.4) if _confirmar.disabled else Color.WHITE
	_rolagem_detalhe.set_deferred("scroll_vertical", rolagem)
	_configurar_foco()


func _ao_pressionar_upgrade(id: String) -> void:
	var ja_selecionado: bool = _selecionado == id
	selecionar(id)
	# Um segundo clique mantém a seleção; a confirmação é sempre explícita.
	if ja_selecionado:
		_configurar_foco()


func _ao_confirmar() -> void:
	if _pendente or not _aberto:
		return
	var u: UpgradeForja = _atual()
	if u == null or _estado(u) != BotaoUpgradeForja.Estado.DISPONIVEL:
		return
	if upgrade_confirmado.get_connections().is_empty():
		mostrar_resultado(false, "Nenhuma lógica de forja conectada.")
		push_warning("Forja: conecte o sinal upgrade_confirmado à lógica do jogo.")
		return
	_pendente = true
	_id_pendente = u.id
	_atualizar_tudo()
	upgrade_confirmado.emit(u.id)
	_configurar_foco()
	_restaurar_foco_se_necessario()


func _animar_confirmar(alvo: float) -> void:
	if _confirmar.disabled and alvo != 1.0:
		return
	if _tween_confirmar and _tween_confirmar.is_valid():
		_tween_confirmar.kill()
	_confirmar.pivot_offset = _confirmar.size * 0.5
	_tween_confirmar = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween_confirmar.tween_property(_confirmar, "scale", Vector2.ONE * alvo, 0.10)


# ---------------------------------------------------------------- layout

func _aplicar_config_radial() -> void:
	if _radial == null:
		return
	_radial.raio = raio
	_radial.angulo_inicial = angulo_inicial
	_radial.expandir_para_ocupar_area = ajustar_raio_automaticamente
	_radial.proporcao_horizontal = proporcao_horizontal
	_radial.tamanho_botao = tamanho_botao
	_radial.queue_sort()


func _organizar() -> void:
	if not _construido or _janela == null:
		return
	var tela: Vector2 = size
	if tela.x < 1.0 or tela.y < 1.0:
		return
	var escala: float = minf(tela.x / 1280.0, tela.y / 720.0)
	_janela.scale = Vector2.ONE * escala
	_janela.position = Vector2.ZERO
	_janela.size = tela / escala
	var w: float = _janela.size.x
	var h: float = _janela.size.y

	EstiloForja.retangulo(_titulo, Vector2(w * 0.5 - 150, 10), Vector2(300, 43))
	EstiloForja.retangulo(_subtitulo, Vector2(32, 17), Vector2(280, 30))
	EstiloForja.retangulo(_fechar, Vector2(w - 62, 14), Vector2(40, 38))
	var linha: Control = _janela.get_node("LinhaCabecalho") as Control
	EstiloForja.retangulo(linha, Vector2(0, 53), Vector2(w, 8))

	var margem: float = 18.0
	var lateral: float = clampf(w * 0.222, 276.0, 360.0)
	var topo_rodape: float = h - 70.0
	EstiloForja.retangulo(_rodape, Vector2(14, topo_rodape), Vector2(w - 28, 60))
	_rodape.queue_redraw()
	EstiloForja.retangulo(_esquerda, Vector2(margem, 64), Vector2(lateral, topo_rodape - 72))
	EstiloForja.retangulo(_direita, Vector2(w - margem - lateral, 64), Vector2(lateral, topo_rodape - 72))

	# Arena simétrica: o item fica exatamente no centro da tela.
	var x: float = margem + lateral + 8.0
	var margem_arena: float = 73.0
	EstiloForja.retangulo(_arena, Vector2(x, margem_arena), Vector2(w - 2.0 * x, h - 2.0 * margem_arena))
	EstiloForja.cheio(_radial)
	_radial.queue_sort()

	EstiloForja.retangulo(_rolagem_item, Vector2(14, 15), Vector2(lateral - 24, _esquerda.size.y - 28))
	EstiloForja.retangulo(_rolagem_detalhe, Vector2(14, 15), Vector2(lateral - 24, _direita.size.y - 106))
	EstiloForja.retangulo(_confirmar, Vector2(16, _direita.size.y - 78), Vector2(lateral - 32, 60))

	EstiloForja.retangulo(_mensagem, Vector2(96, topo_rodape + 3), Vector2(w - 192, 22))
	_atualizar_fundo_mensagem()

	var faixa: Vector2 = RodapeForja.faixa_texto(_rodape.size.x)
	var meio_rodape: float = _rodape.size.x * 0.5
	EstiloForja.retangulo(_dica, Vector2(meio_rodape - faixa.y, 27), Vector2(faixa.y - faixa.x, 26))
	EstiloForja.retangulo(_dica_direita, Vector2(meio_rodape + faixa.x, 27), Vector2(faixa.y - faixa.x, 26))
	for dica: Label in [_dica, _dica_direita]:
		var fonte: Font = dica.get_theme_font("font")
		var fs: int = 15
		while fs > 10 and fonte != null and fonte.get_string_size(dica.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > dica.size.x:
			fs -= 1
		dica.add_theme_font_size_override("font_size", fs)

	_brasas.position = Vector2(w * 0.5, h - 15)
	_brasas.emission_rect_extents = Vector2(w * 0.27, 30)
	_organizar_central()


func _organizar_central() -> void:
	if _central == null or _radial == null:
		return
	var r: float = _radial.raio_central
	var centro: Vector2 = _arena.size * 0.5
	EstiloForja.retangulo(_central, centro - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
	var ar: float = r * 0.72
	EstiloForja.retangulo(_aro, Vector2(r - ar, r - ar), Vector2(ar * 2.0, ar * 2.0))
	var ic: float = ar * 1.25
	EstiloForja.retangulo(_icone_item, Vector2(r - ic * 0.5, r - ic * 0.5), Vector2(ic, ic))
	var pv: float = ar * 1.30
	EstiloForja.retangulo(_preview_container, Vector2(r - pv * 0.5, r - pv * 0.5), Vector2(pv, pv))
	EstiloForja.retangulo(_selo_item, Vector2(r - 27, r + ar * 0.79 - 13), Vector2(54, 26))
	_icone_item.pivot_offset = _icone_item.size * 0.5
	_preview_container.pivot_offset = _preview_container.size * 0.5


func _aplicar_arte() -> void:
	if not _construido or _fundo == null:
		return
	_definir_arte(_fundo, textura_fundo_painel)
	_definir_arte(_anel, textura_anel_runas)
	_definir_arte(_aro, textura_moldura_central)
	for a in _artes_laterais:
		a.texture = textura_fundo_lateral
		a.visible = textura_fundo_lateral != null
	for b in _botoes:
		b.textura_fundo = textura_botao_upgrade
		b.configurar(b.upgrade, b.estado, b.selecionado)
	if _arte_confirmar != null:
		_arte_confirmar.texture = textura_botao_forjar
		_arte_confirmar.visible = textura_botao_forjar != null
		if textura_botao_forjar != null:
			var sb := StyleBoxTexture.new()
			sb.texture = textura_botao_forjar
			for estado_nome: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
				_confirmar.add_theme_stylebox_override(estado_nome, sb)
			_arte_confirmar.visible = false
		else:
			for estado_nome: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
				_confirmar.remove_theme_stylebox_override(estado_nome)
	if _icone_item != null and not (_item.get("icone", null) is Texture2D):
		_icone_item.textura = textura_icone_item_padrao


func _definir_arte(r: ColorRect, tex: Texture2D) -> void:
	if r == null:
		return
	var m := r.material as ShaderMaterial
	m.set_shader_parameter("usar_textura", tex != null)
	if tex != null:
		m.set_shader_parameter("textura_arte", tex)


# ---------------------------------------------------------------- preview 3D

func _sincronizar_modelo_item() -> void:
	var modelo: Variant = _item.get("modelo_3d", null)
	if modelo is Object and not is_instance_valid(modelo):
		modelo = null
	if modelo == null:
		if _modelo_no != null:
			definir_preview_3d(null)
		return
	if _modelo_no != null and modelo == _modelo_atual:
		return
	definir_preview_3d(modelo)


func _limpar_modelo() -> void:
	for c in _pivot_3d.get_children():
		_pivot_3d.remove_child(c)
		c.queue_free()
	_modelo_no = null
	_modelo_atual = null


func _coletar_aabb(no: Node, pai: Transform3D, saida: Array[AABB], raiz: bool = false) -> void:
	var t: Transform3D = pai
	if no is Node3D and not raiz:
		t = pai * (no as Node3D).transform
	elif no is Node3D and raiz:
		t = (no as Node3D).transform
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		if mi.mesh != null:
			saida.append(t * mi.get_aabb())
	elif no is VisualInstance3D and not (no is Light3D) and not (no is Camera3D):
		var vi := no as VisualInstance3D
		saida.append(t * vi.get_aabb())
	for filho in no.get_children():
		_coletar_aabb(filho, t, saida, false)


func _ativo_preview(ativo: bool) -> void:
	if _viewport == null:
		return
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if ativo and _preview_container.visible else SubViewport.UPDATE_DISABLED


func _ao_mudar_visibilidade() -> void:
	if not _construido:
		return
	_ativo_preview(is_visible_in_tree())
	if _brasas:
		_brasas.emitting = is_visible_in_tree() and not reduzir_movimento


# ---------------------------------------------------------------- foco

func _ao_foco() -> Control:
	if not is_inside_tree():
		return null
	return get_viewport().gui_get_focus_owner()


func _botao_selecionado() -> BotaoUpgradeForja:
	var i: int = _indice(_selecionado)
	if i >= 0 and i < _botoes.size():
		return _botoes[i]
	return null


func _focar_inicial() -> void:
	if not is_inside_tree() or not visible or not _aberto:
		return
	var b: BotaoUpgradeForja = _botao_selecionado()
	_sinais_internos = true
	if b != null:
		b.grab_focus()
	else:
		_fechar.grab_focus()
	_sinais_internos = false
	_configurar_foco()


func _configurar_foco() -> void:
	if not _construido or _confirmar == null or not is_inside_tree():
		return
	var ciclo: Array[Control] = []
	var n: int = _botoes.size()
	for i in n:
		var b: BotaoUpgradeForja = _botoes[i]
		var anterior: Control = _botoes[posmod(i - 1, n)]
		var proximo: Control = _botoes[posmod(i + 1, n)]
		b.focus_neighbor_left = b.get_path_to(anterior)
		b.focus_neighbor_top = b.get_path_to(anterior)
		b.focus_neighbor_right = b.get_path_to(proximo)
		b.focus_neighbor_bottom = b.get_path_to(proximo)
		ciclo.append(b)

	var selecionado: Control = _botao_selecionado()
	if selecionado == null:
		selecionado = _fechar
	for c: Control in [_confirmar, _fechar]:
		c.focus_neighbor_left = c.get_path_to(selecionado)
		c.focus_neighbor_right = c.get_path_to(selecionado)
		c.focus_neighbor_top = c.get_path_to(selecionado)
		c.focus_neighbor_bottom = c.get_path_to(selecionado)
	if not _confirmar.disabled:
		ciclo.append(_confirmar)
	ciclo.append(_fechar)
	for i in ciclo.size():
		var c: Control = ciclo[i]
		c.focus_next = c.get_path_to(ciclo[posmod(i + 1, ciclo.size())])
		c.focus_previous = c.get_path_to(ciclo[posmod(i - 1, ciclo.size())])


func _restaurar_foco_se_necessario() -> void:
	if not _aberto or not is_inside_tree() or not visible:
		return
	var f: Control = _ao_foco()
	if f == null or not is_ancestor_of(f) or (f is BaseButton and (f as BaseButton).disabled):
		_focar_inicial()


func _mover_ciclo(passo: int) -> void:
	if _botoes.is_empty():
		return
	var i: int = _indice(_selecionado)
	var novo: int = posmod(maxi(i, 0) + passo, _botoes.size())
	_botoes[novo].grab_focus()
	selecionar(_botoes[novo].upgrade.id)


func _ir_para_confirmar() -> void:
	if not _confirmar.disabled:
		_confirmar.grab_focus()


func _input(event: InputEvent) -> void:
	if not _construido or not _aberto or not is_visible_in_tree():
		return

	if event is InputEventJoypadMotion:
		var mov := event as InputEventJoypadMotion
		if mov.axis == JOY_AXIS_LEFT_X or mov.axis == JOY_AXIS_LEFT_Y:
			# Só o eixo com alteração relevante; evita repetição a cada evento.
			var valor: float = mov.axis_value
			if absf(valor) < 0.3:
				_eixo_analogico = 0
				return
			if absf(valor) < 0.6:
				return
			var codigo: int = (int(mov.axis) + 1) * (1 if valor > 0.0 else -1) * 10
			if _eixo_analogico == codigo:
				get_viewport().set_input_as_handled()
				return
			_eixo_analogico = codigo
			_navegar(1 if valor > 0.0 else -1)
			get_viewport().set_input_as_handled()
		return

	var cancelar: bool = InputMap.has_action("ui_cancel") and event.is_action_pressed("ui_cancel")
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		cancelar = true
	if event is InputEventJoypadButton and event.pressed:
		var botao_joy: int = (event as InputEventJoypadButton).button_index
		if botao_joy == JOY_BUTTON_B:
			cancelar = true
		elif botao_joy == JOY_BUTTON_A:
			# Garante A mesmo que o projeto tenha alterado ui_accept.
			if not (InputMap.has_action("ui_accept") and event.is_action("ui_accept")):
				var f: Control = _ao_foco()
				if f is BotaoUpgradeForja:
					(f as BotaoUpgradeForja).pressed.emit()
				elif f == _confirmar and not _confirmar.disabled:
					_ao_confirmar()
				elif f == _fechar:
					fechar()
				get_viewport().set_input_as_handled()
				return
	if cancelar:
		fechar()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var tecla := event as InputEventKey
		if tecla.pressed and not tecla.echo:
			match tecla.physical_keycode if tecla.physical_keycode != KEY_NONE else tecla.keycode:
				KEY_Q:
					_mover_ciclo(-1)
					get_viewport().set_input_as_handled()
					return
				KEY_E:
					_mover_ciclo(1)
					get_viewport().set_input_as_handled()
					return
				KEY_F:
					_ir_para_confirmar()
					get_viewport().set_input_as_handled()
					return

	if event is InputEventJoypadButton:
		var joy := event as InputEventJoypadButton
		if joy.pressed:
			match joy.button_index:
				JOY_BUTTON_LEFT_SHOULDER:
					_mover_ciclo(-1)
					get_viewport().set_input_as_handled()
					return
				JOY_BUTTON_RIGHT_SHOULDER:
					_mover_ciclo(1)
					get_viewport().set_input_as_handled()
					return
				JOY_BUTTON_X:
					_ir_para_confirmar()
					get_viewport().set_input_as_handled()
					return

	if event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_up", true):
		_navegar(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("ui_down", true):
		_navegar(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		var f: Control = _ao_foco()
		if f == null or not is_ancestor_of(f):
			_focar_inicial()
			get_viewport().set_input_as_handled()


func _navegar(passo: int) -> void:
	var f: Control = _ao_foco()
	if f == _confirmar or f == _fechar:
		var b: BotaoUpgradeForja = _botao_selecionado()
		if b != null:
			b.grab_focus()
		return
	_mover_ciclo(passo)


# ---------------------------------------------------------------- animação

func _process(delta: float) -> void:
	if not _construido or not is_visible_in_tree():
		return
	_tempo_flutuacao += delta
	_atualizar_fundo_mensagem()
	if _anel != null:
		(_anel.material as ShaderMaterial).set_shader_parameter("velocidade", 0.0 if reduzir_movimento else velocidade_runas)
	if girar_preview_3d and not reduzir_movimento and _modelo_no != null:
		_pivot_3d.rotation.y += delta * 0.65


func _aplicar_movimento() -> void:
	if not _construido:
		return
	for botao in _botoes:
		botao.reduzir_movimento = reduzir_movimento
		if reduzir_movimento:
			botao._animar()
	if _anel != null:
		(_anel.material as ShaderMaterial).set_shader_parameter("velocidade", 0.0 if reduzir_movimento else velocidade_runas)
	if _brasas != null:
		_brasas.emitting = not reduzir_movimento and is_visible_in_tree()
		_brasas.visible = not reduzir_movimento
	if _radial != null:
		_radial.reduzir_movimento = reduzir_movimento
	if reduzir_movimento and _janela != null:
		_janela.position = Vector2.ZERO


func _atualizar_fundo_mensagem() -> void:
	if _fundo_mensagem == null or _mensagem == null:
		return
	var ativo: bool = not _mensagem.text.is_empty() and _mensagem.modulate.a > 0.01
	_fundo_mensagem.visible = ativo
	if not ativo:
		return
	var fonte: Font = _mensagem.get_theme_font("font")
	var fs: int = _mensagem.get_theme_font_size("font_size")
	var largura: float = fonte.get_string_size(_mensagem.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var cx: float = _mensagem.position.x + _mensagem.size.x * 0.5
	largura = minf(largura + 28.0, _mensagem.size.x)
	EstiloForja.retangulo(_fundo_mensagem, Vector2(cx - largura * 0.5, _mensagem.position.y), Vector2(largura, _mensagem.size.y))
	_fundo_mensagem.modulate.a = _mensagem.modulate.a


func _definir_brilho(v: float) -> void:
	_brilho_central = v
	(_aro.material as ShaderMaterial).set_shader_parameter("brilho", v)


func _tremer(v: float) -> void:
	if reduzir_movimento:
		_janela.position = Vector2.ZERO
		return
	var amplitude: float = v * 7.0
	_janela.position = Vector2(sin(v * 38.0), cos(v * 31.0) * 0.45) * amplitude


func _limpar_feedback() -> void:
	if _tween_feedback and _tween_feedback.is_valid():
		_tween_feedback.kill()
	if _janela:
		_janela.position = Vector2.ZERO
	if _flash:
		_flash.color = Color(1, 1, 1, 0)
	if _aro:
		_definir_brilho(0.0)
