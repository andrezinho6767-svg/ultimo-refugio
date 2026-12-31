extends HBoxContainer
class_name LinhaBuffs
## Fileira de ícones de buff para o BuffManager.
##
##   linha.add_buff(id, {"nome": "Fúria", "duracao": 5.0, "icone": textura, "cor": cor})
##   linha.remove_buff(id)
##   linha.limpar()
##
## Se "dados" tiver "duracao" > 0, o ícone mostra a contagem e sai sozinho ao terminar.
## Também aceita conectar direto: buff_manager.buff_added / buff_removed (se existirem).
##
## Sinais:
##   buff_expirou(id: String)

signal buff_expirou(id: String)

var _buffs: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)


## Adiciona ou atualiza um buff. "dados" aceita nome, duracao, icone (Texture2D), simbolo, cor, pilhas.
func add_buff(id: String, dados: Dictionary = {}) -> void:
	remove_buff(id, false)
	var icone := _IconeBuff.new()
	icone.configurar(id, dados)
	add_child(icone)
	_buffs[id] = icone
	var dur := float(dados.get("duracao", 0.0))
	if dur > 0.0:
		icone.iniciar_tempo(dur, func() -> void:
			remove_buff(id)
			buff_expirou.emit(id))


func adicionar_buff(id: String, dados: Dictionary = {}) -> void:
	add_buff(id, dados)


func remove_buff(id: String, animar: bool = true) -> void:
	if not _buffs.has(id):
		return
	var icone: Control = _buffs[id]
	_buffs.erase(id)
	if not is_instance_valid(icone):
		return
	if animar:
		var tw := icone.create_tween()
		tw.tween_property(icone, "modulate:a", 0.0, 0.2)
		tw.tween_callback(icone.queue_free)
	else:
		icone.queue_free()


func remover_buff(id: String) -> void:
	remove_buff(id)


func tem_buff(id: String) -> bool:
	return _buffs.has(id)


func limpar() -> void:
	for id in _buffs.keys():
		remove_buff(str(id), false)


## Liga a um BuffManager que tenha sinais buff_added(id, dados) e buff_removed(id).
func vincular(buff_manager: Node) -> void:
	if buff_manager == null:
		return
	for s in ["buff_added", "buff_adicionado"]:
		if buff_manager.has_signal(s):
			buff_manager.connect(s, func(id: Variant, dados: Variant = {}) -> void:
				add_buff(str(id), dados if dados is Dictionary else {}))
			break
	for s in ["buff_removed", "buff_removido", "buff_expired"]:
		if buff_manager.has_signal(s):
			buff_manager.connect(s, func(id: Variant) -> void: remove_buff(str(id)))
			break


class _IconeBuff:
	extends Control
	var id: String = ""
	var cor: Color = EstiloForja.OURO
	var restante: float = 0.0
	var total: float = 0.0
	var _simbolo: Label
	var _tempo: Label
	var _icone: TextureRect
	var _pilhas: Label

	func _init() -> void:
		custom_minimum_size = Vector2(38, 38)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func configurar(p_id: String, dados: Dictionary) -> void:
		id = p_id
		cor = dados.get("cor", EstiloForja.OURO)
		tooltip_text = str(dados.get("nome", p_id))
		_icone = TextureRect.new()
		_icone.texture = dados.get("icone", null)
		_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_icone.offset_left = 5
		_icone.offset_top = 5
		_icone.offset_right = -5
		_icone.offset_bottom = -5
		_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icone)
		var simbolo := str(dados.get("simbolo", str(dados.get("nome", p_id)).substr(0, 1).to_upper()))
		_simbolo = EstiloForja.rotulo(simbolo, 18, cor.lightened(0.25), true, HORIZONTAL_ALIGNMENT_CENTER)
		_simbolo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_simbolo.visible = false
		add_child(_simbolo)
		var desenho := IconeHabilidade.new()
		desenho.tipo = _tipo_desenho(p_id + " " + str(dados.get("nome", "")), str(dados.get("simbolo", "")))
		desenho.visible = _icone.texture == null
		desenho.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		desenho.offset_left = 7
		desenho.offset_top = 5
		desenho.offset_right = -7
		desenho.offset_bottom = -12 if float(dados.get("duracao", 0.0)) > 0.0 else -5.0
		add_child(desenho)
		_tempo = EstiloForja.rotulo("", 11, Color(1, 0.95, 0.85), true, HORIZONTAL_ALIGNMENT_CENTER)
		_tempo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_tempo.offset_top = -14
		_tempo.add_theme_constant_override("outline_size", 4)
		_tempo.add_theme_color_override("font_outline_color", Color.BLACK)
		add_child(_tempo)
		var pilhas := int(dados.get("pilhas", 1))
		if pilhas > 1:
			_pilhas = EstiloForja.rotulo(str(pilhas), 11, EstiloForja.OURO_CLARO, true, HORIZONTAL_ALIGNMENT_RIGHT)
			_pilhas.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
			_pilhas.offset_right = -3
			add_child(_pilhas)
		modulate.a = 0.0
		scale = Vector2.ONE * 0.6
		pivot_offset = Vector2(19, 19)

	func _tipo_desenho(nome: String, simbolo_explicito: String) -> String:
		if simbolo_explicito != "":
			return IconeHabilidade.tipo_de(simbolo_explicito)
		var n := nome.to_lower()
		if n.contains("veneno") or n.contains("poison"):
			return "veneno"
		if n.contains("escudo") or n.contains("shield") or n.contains("defes") or n.contains("muralha") or n.contains("invulner"):
			return "escudo"
		if n.contains("cura") or n.contains("heal") or n.contains("regen"):
			return "cura"
		if n.contains("furia") or n.contains("fúria") or n.contains("fogo") or n.contains("queim"):
			return "chama"
		return "espada"

	func _ready() -> void:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "modulate:a", 1.0, 0.18)
		tw.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func iniciar_tempo(dur: float, ao_fim: Callable) -> void:
		total = dur
		restante = dur
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			restante = v
			_tempo.text = ""
			queue_redraw(), dur, 0.0, dur)
		tw.tween_callback(ao_fim)

	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2(1, 3), s), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.08, 0.055, 0.045, 0.95))
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.025, 0.02), false, 3.0)
		draw_rect(Rect2(Vector2(1.5, 1.5), s - Vector2(3, 3)), cor, false, 1.5)
		if total > 0.0:
			# barra de tempo restante na base
			var f := restante / total
			draw_rect(Rect2(Vector2(3, s.y - 3), Vector2((s.x - 6) * f, 1.5)), Color(1, 0.9, 0.7, 0.85))
