extends Control
## Painel JOGAR > Modos de jogo. Fundo 30% sobre o Lobby e o herói.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Nav := preload("res://ui/nav/nav_catalog.gd")
const Catalog := preload("res://ui/modos/modos_catalog.gd")

var _host: Node = null
var _sub: String = "modos"
var _cenario: String = "modo"
var _modo_foco: String = "campanha"
var _nivel_asc: int = 1
var _toast: Label
var _preview: TextureRect
var _hero_preview: TextureRect
var _camp_preview: TextureRect
var _status: Label
var _corpo_modos: Control
var _corpo_torre: Control
var _btn_modos: Button
var _btn_torre: Button
var _cenario_btns: Dictionary = {}
var _asc_label: Label


func _ready() -> void:
	name = "ModosPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = ThemeKit.shared_theme()
	_montar()


func setup_as_overlay(host: Node) -> void:
	_host = host
	_atualizar_previa()


func _montar() -> void:
	var shell := PanelContainer.new()
	shell.name = "ModosShell"
	shell.mouse_filter = Control.MOUSE_FILTER_STOP
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 124.0
	shell.offset_top = 54.0
	shell.offset_right = -124.0
	shell.offset_bottom = -58.0
	var box := ThemeKit.panel_box(ThemeKit.PANEL_ALPHA)
	shell.add_theme_stylebox_override("panel", box)
	add_child(shell)

	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 12)
	margem.add_theme_constant_override("margin_right", 12)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 8)
	shell.add_child(margem)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 8)
	margem.add_child(raiz)

	var topo := HBoxContainer.new()
	raiz.add_child(topo)
	var titulo := Label.new()
	titulo.text = "Modos de jogo"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	topo.add_child(titulo)
	_btn_modos = _subaba("Modos", "modos")
	_btn_torre = _subaba("Torre do Abismo", "torre")
	topo.add_child(_btn_modos)
	topo.add_child(_btn_torre)
	var fechar := Button.new()
	fechar.name = "ModosFechar"
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(88, 32)
	ThemeKit.style_button(fechar)
	fechar.pressed.connect(_fechar)
	topo.add_child(fechar)

	var colunas := HBoxContainer.new()
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colunas.add_theme_constant_override("separation", 10)
	raiz.add_child(colunas)

	_corpo_modos = _coluna_esquerda()
	_corpo_modos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo_modos.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo_modos.size_flags_stretch_ratio = 1.05
	colunas.add_child(_corpo_modos)

	_corpo_torre = _coluna_torre()
	_corpo_torre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo_torre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo_torre.visible = false
	colunas.add_child(_corpo_torre)

	var direita := _coluna_direita()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colunas.add_child(direita)

	_status = Label.new()
	_status.name = "ModosStatus"
	_status.visible = false
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color(0.78, 0.94, 0.86))
	raiz.add_child(_status)

	_toast = Label.new()
	_toast.name = "ModosToast"
	_toast.visible = false
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 18)
	_toast.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	raiz.add_child(_toast)

	_mostrar_sub("modos")
	_atualizar_previa()
	Scale.apply_fonts(self)
	call_deferred("_recompactar")


func _subaba(texto: String, id: String) -> Button:
	var b := Button.new()
	b.name = "Sub_" + id
	b.text = texto
	b.custom_minimum_size = Vector2(140, 32)
	ThemeKit.style_button(b, id == _sub)
	b.pressed.connect(func() -> void: _mostrar_sub(id))
	return b


func _mostrar_sub(id: String) -> void:
	_sub = id
	if _corpo_modos != null:
		_corpo_modos.visible = id == "modos"
	if _corpo_torre != null:
		_corpo_torre.visible = id == "torre"
	ThemeKit.style_button(_btn_modos, id == "modos")
	ThemeKit.style_button(_btn_torre, id == "torre")
	if id == "torre":
		_modo_foco = "torre"
		_atualizar_previa()


func _coluna_esquerda() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "ModosEsquerda"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 5)
	scroll.add_child(col)

	var cab := Label.new()
	cab.text = "Modos de batalha"
	cab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cab.add_theme_font_size_override("font_size", 16)
	cab.add_theme_color_override("font_color", ThemeKit.GOLD)
	col.add_child(cab)

	var host := _host if _host != null else self
	var fase := Catalog.fase_campanha(host)
	var nv := Nav.nivel(host)
	var bonus := Catalog.bonus_ouro_vitorias(host)
	col.add_child(_card_largo(
		"campanha",
		"modo_campanha",
		"Campanha · fase %d/300" % fase,
		"Lutar",
		"Progresso geral: nível %d · +%d%% de ouro nas vitórias" % [nv, bonus],
		"Campanha: cerca de 300 fases. A luta abre a cena de combate quando ela existe."
	))
	col.add_child(_card_largo(
		"titan",
		"modo_titan",
		"Titã Imortal",
		"Enfrentar",
		"",
		"Titã Imortal: encontro de chefe. Sem cena própria em scenes/, o botão avisa Em breve."
	))

	var arenas := Label.new()
	arenas.name = "ModosArenaLinhas"
	arenas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	arenas.add_theme_font_size_override("font_size", 16)
	arenas.add_theme_color_override("font_color", ThemeKit.TEXT)
	arenas.text = "Arena Individual: nível %d · Bronze · lutas hoje 0/20\nArena Espiritual: nível %d · Bronze · lutas hoje 0/20" % [nv, nv]
	col.add_child(arenas)

	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(grade)

	grade.add_child(_card_grade("mundo", "modo_mundo", "Mundo Aberto", [
		{"texto": "Explorar ⚡ 5", "acao": "explorar", "custo": 5},
	], "Mundo Aberto gasta energia de exploração."))
	grade.add_child(_card_ascensao())
	grade.add_child(_card_grade("sobrevivencia", "modo_sobrevivencia", "Sobrevivência", [
		{"texto": "Entrar", "acao": "entrar"},
	], "Sobrevivência: ondas contínuas."))
	grade.add_child(_card_grade("arena", "modo_arena", "Arena", [
		{"texto": "Entrar", "acao": "entrar"},
		{"texto": "Pular ⚡ 10", "acao": "pular", "custo": 10},
	], "Arena individual."))
	grade.add_child(_card_grade("espiritual", "modo_espiritual", "Arena Espiritual", [
		{"texto": "Entrar", "acao": "entrar"},
		{"texto": "Pular ⚡ 10", "acao": "pular", "custo": 10},
	], "Arena espiritual."))
	return scroll


func _coluna_torre() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = "ModosTorre"
	col.add_theme_constant_override("separation", 10)
	var icone := TextureRect.new()
	icone.texture = Nav.icone("modo_torre")
	icone.custom_minimum_size = Vector2(96, 96)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(icone)
	var tit := Label.new()
	tit.text = "Torre do Abismo"
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	col.add_child(tit)
	var sd := Nav.save_data(_host if _host != null else self)
	var andar := int(sd.get("torre", 0))
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 16)
	info.text = "Andar atual: %d / 300. Chefe a cada 10 andares." % andar
	col.add_child(info)
	var entrar := Button.new()
	entrar.name = "TorreEntrar"
	entrar.text = "Entrar"
	entrar.custom_minimum_size = Vector2(0, 40)
	ThemeKit.style_button(entrar)
	entrar.pressed.connect(func() -> void: _agir("torre", "entrar", 0))
	col.add_child(entrar)
	return col


func _coluna_direita() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = "ModosDireita"
	col.add_theme_constant_override("separation", 8)

	var camp_tit := Label.new()
	camp_tit.text = "Acampamento do Refúgio"
	camp_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camp_tit.add_theme_font_size_override("font_size", 18)
	camp_tit.add_theme_color_override("font_color", ThemeKit.GOLD)
	col.add_child(camp_tit)

	var camp_box := Control.new()
	camp_box.custom_minimum_size = Vector2(0, 118)
	camp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(camp_box)
	_camp_preview = TextureRect.new()
	_camp_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	_camp_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_camp_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	camp_box.add_child(_camp_preview)
	_hero_preview = TextureRect.new()
	_hero_preview.name = "ModosHeroiPrevia"
	_hero_preview.anchor_left = 0.62
	_hero_preview.anchor_top = 0.08
	_hero_preview.anchor_right = 0.96
	_hero_preview.anchor_bottom = 0.96
	_hero_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camp_box.add_child(_hero_preview)

	var cen_tit := Label.new()
	cen_tit.text = "Cenário da batalha"
	cen_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cen_tit.add_theme_font_size_override("font_size", 18)
	cen_tit.add_theme_color_override("font_color", ThemeKit.GOLD)
	col.add_child(cen_tit)

	_preview = TextureRect.new()
	_preview.name = "ModosCenarioPrevia"
	_preview.custom_minimum_size = Vector2(0, 64)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	col.add_child(_preview)

	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 6)
	grade.add_theme_constant_override("v_separation", 6)
	col.add_child(grade)
	for spec in Catalog.CENARIOS:
		var id := str(spec["id"])
		var b := Button.new()
		b.name = "Cenario_" + id
		b.text = str(spec["nome"])
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == "modo":
			b.icon = Nav.icone("cenario_dado")
			b.expand_icon = true
		elif str(spec["arquivo"]) != "" and ResourceLoader.exists(str(spec["arquivo"])):
			b.icon = load(str(spec["arquivo"])) as Texture2D
			b.expand_icon = true
		ThemeKit.style_button(b, id == _cenario)
		b.pressed.connect(func() -> void: _escolher_cenario(id))
		grade.add_child(b)
		_cenario_btns[id] = b
	return col


func _card_largo(modo: String, icone: String, titulo: String, botao: String, linha: String, ajuda: String) -> PanelContainer:
	var card := _card_base(modo)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var cab := _cabeca_card(modo, icone, titulo, ajuda)
	var b := Button.new()
	b.name = "ModoBtn_" + modo
	b.text = botao
	_botao_compacto(b, Vector2(110, 28))
	b.pressed.connect(func() -> void: _agir(modo, "entrar", 0))
	cab.add_child(b)
	v.add_child(cab)
	if linha != "":
		var prog := Label.new()
		prog.name = "CampanhaProgresso"
		prog.text = "☑  " + linha
		prog.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prog.add_theme_font_size_override("font_size", 16)
		prog.add_theme_color_override("font_color", ThemeKit.TEXT_DIM)
		v.add_child(prog)
	return card


func _card_grade(modo: String, icone: String, titulo: String, acoes: Array, ajuda: String) -> PanelContainer:
	var card := _card_base(modo)
	card.custom_minimum_size = Vector2(150, 62)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	v.add_child(_cabeca_card(modo, icone, titulo, ajuda))
	var acoes_box: BoxContainer = HBoxContainer.new() if acoes.size() > 1 else VBoxContainer.new()
	acoes_box.add_theme_constant_override("separation", 4)
	v.add_child(acoes_box)
	for acao in acoes:
		var b := Button.new()
		var chave := str(acao.get("acao", "entrar"))
		b.name = "ModoBtn_%s_%s" % [modo, chave]
		b.text = str(acao.get("texto", "Entrar"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_botao_compacto(b, Vector2(0, 28))
		var custo := int(acao.get("custo", 0))
		b.pressed.connect(func() -> void: _agir(modo, chave, custo))
		acoes_box.add_child(b)
	return card


func _card_ascensao() -> PanelContainer:
	var card := _card_base("ascensao")
	card.custom_minimum_size = Vector2(150, 62)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	v.add_child(_cabeca_card("ascensao", "modo_ascensao", "Ascensão", "Ascensão: cavernas em sequência."))
	var linha := HBoxContainer.new()
	v.add_child(linha)
	var menos := Button.new()
	menos.text = "‹"
	_botao_compacto(menos, Vector2(32, 28))
	menos.pressed.connect(func() -> void: _mudar_asc(-1))
	linha.add_child(menos)
	_asc_label = Label.new()
	_asc_label.name = "AscensaoNivel"
	_asc_label.text = "Nível 1"
	_asc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_asc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_asc_label.add_theme_font_size_override("font_size", 16)
	linha.add_child(_asc_label)
	var mais := Button.new()
	mais.text = "›"
	_botao_compacto(mais, Vector2(32, 28))
	mais.pressed.connect(func() -> void: _mudar_asc(1))
	linha.add_child(mais)
	var entrar := Button.new()
	entrar.name = "ModoBtn_ascensao"
	entrar.text = "Entrar"
	_botao_compacto(entrar, Vector2(0, 28))
	entrar.pressed.connect(func() -> void: _agir("ascensao", "entrar", 0))
	v.add_child(entrar)
	return card


func _botao_compacto(btn: Button, minimo: Vector2) -> void:
	ThemeKit.style_button(btn)
	btn.custom_minimum_size = minimo
	btn.set_meta("compacto", minimo)


func _recompactar() -> void:
	_recompactar_em(self)


func _recompactar_em(node: Node) -> void:
	if node is Button and (node as Button).has_meta("compacto"):
		(node as Button).custom_minimum_size = (node as Button).get_meta("compacto")
	for child in node.get_children():
		_recompactar_em(child)


func _card_base(modo: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_" + modo
	var sb := ThemeKit.slot_box(ThemeKit.GOLD, false)
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	return card


func _cabeca_card(modo: String, icone: String, titulo: String, ajuda: String) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 6)
	var tex := TextureRect.new()
	tex.texture = Nav.icone(icone)
	tex.custom_minimum_size = Vector2(32, 32)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	linha.add_child(tex)
	var nome := Label.new()
	nome.text = titulo
	nome.add_theme_font_size_override("font_size", 16)
	nome.add_theme_color_override("font_color", ThemeKit.TEXT)
	linha.add_child(nome)
	var q := Button.new()
	q.name = "Ajuda_" + modo
	q.text = "?"
	_botao_compacto(q, Vector2(26, 26))
	q.pressed.connect(func() -> void: _ajuda(ajuda))
	linha.add_child(q)
	return linha


func _mudar_asc(delta: int) -> void:
	_nivel_asc = clampi(_nivel_asc + delta, 1, 10)
	if _asc_label != null:
		_asc_label.text = "Nível %d" % _nivel_asc


func _escolher_cenario(id: String) -> void:
	_cenario = id
	for k in _cenario_btns.keys():
		var b: Button = _cenario_btns[k]
		ThemeKit.style_button(b, str(k) == id)
	_atualizar_previa()


func _atualizar_previa() -> void:
	var host := _host if _host != null else self
	if _hero_preview != null:
		_hero_preview.texture = Nav.retrato(host)
	if _camp_preview != null and ResourceLoader.exists("res://assets/modos/acampamento.png"):
		_camp_preview.texture = load("res://assets/modos/acampamento.png") as Texture2D
	var arq := Catalog.cenario_arquivo(_cenario, _modo_foco)
	if _preview != null and ResourceLoader.exists(arq):
		_preview.texture = load(arq) as Texture2D


func _ajuda(texto: String) -> void:
	_status.visible = true
	_status.text = texto


func _agir(modo: String, acao: String, custo: int) -> void:
	_modo_foco = modo
	_atualizar_previa()
	if acao == "explorar" or acao == "pular" or custo > 0:
		_acao_energia(modo, acao, custo)
		return
	var cena := Catalog.cena_do_modo(modo)
	if cena == "":
		_em_breve("%s: Em breve" % _nome_modo(modo))
		return
	_abrir_cena(modo, cena)


func _acao_energia(modo: String, acao: String, custo: int) -> void:
	var host := _host if _host != null else self
	var marca := "Explorar ⚡ %d" % custo if acao == "explorar" else "Pular ⚡ %d" % custo
	if not Nav.pode_gastar_energia_modo(host):
		_em_breve("%s · %s · Em breve" % [_nome_modo(modo), marca])
		return
	var eco := host.get_node_or_null("/root/EconomyManager")
	var atual := int(Nav.energia_economia(host).get("valor", 0))
	if atual < custo:
		_status.visible = true
		_status.text = "Energia insuficiente (%d/%d)." % [atual, custo]
		return
	var res: Variant = eco.call("spend", "energia", custo, "modo_%s_%s" % [modo, acao])
	if res is Dictionary and not bool((res as Dictionary).get("ok", true)):
		_status.visible = true
		_status.text = "Não foi possível gastar energia."
		return
	if acao == "explorar":
		var cena := Catalog.cena_do_modo(modo)
		if cena == "":
			_em_breve("%s: Em breve" % _nome_modo(modo))
			return
		_abrir_cena(modo, cena)
		return
	_status.visible = true
	_status.text = "%s pulada." % _nome_modo(modo)


func _abrir_cena(modo: String, cena: String) -> void:
	var host := _host if _host != null else self
	var flow := host.get_node_or_null("/root/GameFlow")
	if modo == "campanha" and flow != null and flow.has_method("start_stage"):
		flow.call("start_stage", Catalog.fase_campanha(host))
	if modo == "sobrevivencia" and flow != null and flow.has_method("start_endless"):
		flow.call("start_endless")
	if modo == "acampamento" and flow != null and flow.has_method("start_endless"):
		flow.call("start_endless")
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", cena, true)
		return
	get_tree().change_scene_to_file(cena)


func _em_breve(texto: String) -> void:
	_status.visible = true
	_status.text = texto
	if _toast != null:
		_toast.text = "Em breve"
		_toast.visible = true
	print("MODOS_EM_BREVE ", texto)


func _nome_modo(modo: String) -> String:
	match modo:
		"campanha":
			return "Campanha"
		"titan":
			return "Titã Imortal"
		"mundo":
			return "Mundo Aberto"
		"ascensao":
			return "Ascensão"
		"sobrevivencia":
			return "Sobrevivência"
		"arena":
			return "Arena"
		"espiritual":
			return "Arena Espiritual"
		"torre":
			return "Torre do Abismo"
		_:
			return modo.capitalize()


func _fechar() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_fechar()
		get_viewport().set_input_as_handled()
