extends Control
class_name HudJogador
## HUD do jogador: orbes de vida e mana com moldura dourada, barra de habilidades
## (3 slots com skin + varredura radial), fileira de buffs, barra de XP e vinheta de vida baixa.
##
##   hud.definir_vida(atual, maximo)
##   hud.definir_mana(atual, maximo)
##   hud.definir_xp(atual, maximo, nivel)
##   hud.definir_recarga(slot, restante, total)
##   hud.definir_habilidade(slot, simbolo, tecla)
##   hud.add_buff(id, dados) / hud.remove_buff(id)
##   hud.vincular_skill_controller(player.get_node("SkillController"))
##
## Se a SkillBar do jogo já estiver na tela, deixe "mostrar_slots" desligado e use
## SkinSkillBar.aplicar(barra) nela.

@export var mostrar_slots: bool = true
@export var mostrar_vinheta: bool = true
@export var teclas: Array[String] = ["1", "2", "3"]

var slots: Array[SlotHabilidade] = []
var buffs: LinhaBuffs
var vinheta: VinhetaVidaBaixa

var _vida: _Orbe
var _mana: _Orbe
var _xp: ProgressBar
var _nivel: Label
var _barra_slots: HBoxContainer

const SH_ORBE := preload("res://ui/hud/shaders/orbe_liquido.gdshader")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = load("res://ui/forja/tema_forja.tres")
	_montar()


func _montar() -> void:
	if mostrar_vinheta:
		vinheta = VinhetaVidaBaixa.new()
		add_child(vinheta)

	# Painel inferior central com moldura.
	var painel := _PainelHud.new()
	painel.name = "PainelInferior"
	add_child(painel)
	painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	painel.offset_left = -330
	painel.offset_right = 330
	painel.offset_top = -162
	painel.offset_bottom = -12

	_vida = _Orbe.new()
	_vida.configurar(Color(0.55, 0.05, 0.05), Color(0.92, 0.24, 0.14))
	painel.add_child(_vida)
	_vida.position = Vector2(18, 22)
	_vida.size = Vector2(104, 104)

	_mana = _Orbe.new()
	_mana.configurar(Color(0.06, 0.14, 0.42), Color(0.22, 0.42, 0.85))
	painel.add_child(_mana)
	_mana.position = Vector2(538, 22)
	_mana.size = Vector2(104, 104)

	_barra_slots = HBoxContainer.new()
	_barra_slots.add_theme_constant_override("separation", 14)
	_barra_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(_barra_slots)
	_barra_slots.position = Vector2(199, 20)
	_barra_slots.size = Vector2(262, 78)
	for i in 3:
		var s := SlotHabilidade.new()
		s.custom_minimum_size = Vector2(78, 78)
		s.tecla = teclas[i] if i < teclas.size() else str(i + 1)
		s.tipo_padrao = ["espada", "chama", "escudo"][i]
		s.simbolo = s.tipo_padrao
		_barra_slots.add_child(s)
		slots.append(s)
	_barra_slots.visible = mostrar_slots

	buffs = LinhaBuffs.new()
	painel.add_child(buffs)
	buffs.position = Vector2(130, -44)
	buffs.size = Vector2(400, 38)
	buffs.alignment = BoxContainer.ALIGNMENT_CENTER

	_xp = ProgressBar.new()
	_xp.show_percentage = false
	_xp.max_value = 100
	_xp.value = 35
	painel.add_child(_xp)
	_xp.position = Vector2(150, 117)
	_xp.size = Vector2(304, 12)
	EstilosUiExistente.estilizar_xp_bar(_xp)

	_nivel = EstiloForja.rotulo("Nv 1", 14, EstiloForja.OURO_CLARO, true, HORIZONTAL_ALIGNMENT_CENTER)
	painel.add_child(_nivel)
	_nivel.position = Vector2(458, 112)
	_nivel.size = Vector2(54, 22)

	definir_vida(80, 100)
	definir_mana(60, 100)


# ------------------------------------------------------------- API

func definir_vida(atual: float, maximo: float) -> void:
	_vida.definir(atual, maximo)
	if vinheta:
		vinheta.definir_vida(atual, maximo)


func definir_mana(atual: float, maximo: float) -> void:
	_mana.definir(atual, maximo)


func definir_xp(atual: float, maximo: float, nivel: int = -1) -> void:
	_xp.max_value = maxf(maximo, 0.001)
	_xp.value = atual
	if nivel >= 0:
		_nivel.text = "Nv %d" % nivel


func definir_recarga(slot: int, restante: float, total: float) -> void:
	if slot >= 0 and slot < slots.size():
		slots[slot].definir_recarga(restante, total)


func definir_habilidade(slot: int, simbolo: String, tecla: String = "") -> void:
	if slot >= 0 and slot < slots.size():
		slots[slot].definir_simbolo(simbolo)
		if tecla != "":
			slots[slot].definir_tecla(tecla)


func add_buff(id: String, dados: Dictionary = {}) -> void:
	buffs.add_buff(id, dados)


func remove_buff(id: String) -> void:
	buffs.remove_buff(id)


## Conecta aos sinais do SkillController: cooldown_changed, loadout_changed, mana_changed.
func vincular_skill_controller(sc: Node) -> void:
	if sc == null:
		return
	if sc.has_signal("cooldown_changed"):
		sc.connect("cooldown_changed", func(slot: int, restante: float, total: float) -> void:
			definir_recarga(slot, restante, total))
	if sc.has_signal("mana_changed"):
		sc.connect("mana_changed", func(atual: float, maximo: float) -> void: definir_mana(atual, maximo))
	var atualizar := func(_l: Variant = null) -> void:
		if not sc.has_method("get_skill_do_slot"):
			return
		for i in slots.size():
			var sk: Variant = sc.call("get_skill_do_slot", i)
			if sk is Dictionary:
				definir_habilidade(i, str((sk as Dictionary).get("simbolo", "-")))
	if sc.has_signal("loadout_changed"):
		sc.connect("loadout_changed", atualizar)
	atualizar.call()


# ------------------------------------------------------------- peças

class _PainelHud:
	extends Control
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _losango(p: Vector2, r: float, c: Color) -> void:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), c)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# base metálica escura ligando os orbes
		var r := Rect2(Vector2(60, 8), Vector2(w - 120, h - 18))
		var sb := EstiloForja.caixa(Color(0.075, 0.05, 0.04, 0.82), EstiloForja.BRONZE, 2, 10, 12, Color(0, 0, 0, 0.55))
		sb.draw(get_canvas_item(), r)
		draw_rect(Rect2(r.position + Vector2(5, 5), r.size - Vector2(10, 10)), Color(0.62, 0.44, 0.24, 0.55), false, 1.0)
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			_losango(p, 6.0, Color(0.06, 0.04, 0.03))
			_losango(p, 3.8, EstiloForja.OURO)
		# friso central superior
		_losango(Vector2(w * 0.5, r.position.y), 6.0, EstiloForja.OURO_CLARO)


class _Orbe:
	extends Control
	var _liquido: ColorRect
	var _mat: ShaderMaterial
	var _texto: Label
	var _cor := Color.WHITE
	var _cor_clara := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configurar(cor: Color, clara: Color) -> void:
		_cor = cor
		_cor_clara = clara

	func _ready() -> void:
		_mat = ShaderMaterial.new()
		_mat.shader = SH_ORBE
		_mat.set_shader_parameter("cor_liquido", _cor)
		_mat.set_shader_parameter("cor_liquido_clara", _cor_clara)
		_liquido = ColorRect.new()
		_liquido.material = _mat
		_liquido.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_liquido)
		_texto = EstiloForja.rotulo("", 15, Color(1, 0.95, 0.86), true, HORIZONTAL_ALIGNMENT_CENTER)
		_texto.add_theme_constant_override("outline_size", 5)
		_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		add_child(_texto)
		resized.connect(_organizar)
		_organizar()

	func _organizar() -> void:
		_liquido.position = Vector2(8, 8)
		_liquido.size = size - Vector2(16, 16)
		_texto.position = Vector2(0, size.y * 0.5 - 12)
		_texto.size = Vector2(size.x, 24)
		queue_redraw()

	func definir(atual: float, maximo: float) -> void:
		var f := clampf(atual / maximo, 0.0, 1.0) if maximo > 0.0 else 0.0
		if _mat:
			_mat.set_shader_parameter("preenchimento", f)
		if _texto:
			_texto.text = "%d" % int(round(atual))

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		# sombra
		draw_circle(c + Vector2(2, 5), r, Color(0, 0, 0, 0.5))
		# aro externo escuro, bronze, ouro, filete interno
		draw_circle(c, r, Color(0.05, 0.03, 0.025))
		draw_arc(c, r - 3.0, 0, TAU, 64, EstiloForja.BRONZE, 5.0, true)
		draw_arc(c, r - 4.0, 0, TAU, 64, EstiloForja.OURO, 2.2, true)
		draw_arc(c, r - 8.0, 0, TAU, 64, Color(0.35, 0.24, 0.14), 1.5, true)
		# rebites
		for i in 8:
			var a := TAU * float(i) / 8.0 + PI / 8.0
			var p := c + Vector2(cos(a), sin(a)) * (r - 3.5)
			draw_circle(p, 2.2, Color(0.95, 0.78, 0.45))
		# ornamento superior
		var topo := c + Vector2(0, -r + 1)
		draw_colored_polygon(PackedVector2Array([topo + Vector2(0, -6), topo + Vector2(6, 0), topo + Vector2(0, 6), topo + Vector2(-6, 0)]), Color(0.06, 0.04, 0.03))
		draw_colored_polygon(PackedVector2Array([topo + Vector2(0, -4), topo + Vector2(4, 0), topo + Vector2(0, 4), topo + Vector2(-4, 0)]), EstiloForja.OURO_CLARO)
