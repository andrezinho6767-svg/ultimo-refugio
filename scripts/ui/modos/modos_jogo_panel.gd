extends Control
## Painel de Modos de Jogo: grade limpa de cartões.
## Cada botão emite mode_selected(mode_id) e, nesta versão, mostra o placeholder "Em breve".
## Não abre cenas de combate e não se conecta ao Lobby.

signal mode_selected(mode_id: String)
signal closed

const Catalog := preload("res://scripts/ui/modos/modos_jogo_catalog.gd")
const ThemeKit := preload("res://scripts/ui/modos/modos_jogo_theme.gd")

@export var auto_free_on_close: bool = true

var _status: Label
var _lista: VBoxContainer
var _detalhe_nome: Label
var _detalhe_texto: Label
var _detalhe_icone: TextureRect
var _buttons: Dictionary = {}
var _host: Node = null
var _colunas: int = 2


func _ready() -> void:
	name = "ModosJogoPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = ThemeKit.shared_theme()
	if get_tree() != null and get_tree().current_scene == self:
		auto_free_on_close = false
	_montar()
	call_deferred("_ajustar_colunas")


func setup_as_overlay(host: Node) -> void:
	_host = host
	auto_free_on_close = true


func get_mode_ids() -> PackedStringArray:
	return Catalog.ids()


func get_mode_button(mode_id: String) -> Button:
	return _buttons.get(mode_id, null) as Button


func select_mode(mode_id: String) -> void:
	_on_mode_pressed(mode_id)


func close_panel() -> void:
	_fechar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_ajustar_colunas()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_fechar()
		var viewport := get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()


func _montar() -> void:
	var dim := ColorRect.new()
	dim.name = "ModosJogoDim"
	dim.color = ThemeKit.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var margem := MarginContainer.new()
	margem.name = "ModosJogoMargem"
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 56)
	margem.add_theme_constant_override("margin_right", 56)
	margem.add_theme_constant_override("margin_top", 56)
	margem.add_theme_constant_override("margin_bottom", 96)
	add_child(margem)

	var shell := PanelContainer.new()
	shell.name = "ModosJogoShell"
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeKit.style_panel(shell)
	margem.add_child(shell)

	var raiz := VBoxContainer.new()
	raiz.name = "ModosJogoRaiz"
	raiz.add_theme_constant_override("separation", 8)
	shell.add_child(raiz)

	raiz.add_child(_cabecalho())
	raiz.add_child(_subtitulo())

	var corpo := HBoxContainer.new()
	corpo.name = "ModosJogoCorpo"
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 12)
	raiz.add_child(corpo)

	var scroll := ScrollContainer.new()
	scroll.name = "ModosJogoScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.15
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scroll)

	_lista = VBoxContainer.new()
	_lista.name = "ModosJogoGrade"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	scroll.add_child(_lista)
	_preencher_cartoes()
	corpo.add_child(_painel_cenario())

	_status = Label.new()
	_status.name = "ModosJogoStatus"
	_status.text = "Escolha um modo. A entrada completa será ligada depois."
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_body(_status, true)
	raiz.add_child(_status)

	_ajustar_colunas()
	_focar_primeiro()


func _cabecalho() -> HBoxContainer:
	var topo := HBoxContainer.new()
	topo.name = "ModosJogoTopo"
	topo.add_theme_constant_override("separation", 12)

	var titulo := Label.new()
	titulo.name = "ModosJogoTitulo"
	titulo.text = "MODOS DE BATALHA"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ThemeKit.style_title(titulo)
	topo.add_child(titulo)

	var fechar := Button.new()
	fechar.name = "ModosJogoFechar"
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(108, 40)
	ThemeKit.style_button(fechar)
	fechar.pressed.connect(_fechar)
	topo.add_child(fechar)
	return topo


func _subtitulo() -> Label:
	var sub := Label.new()
	sub.name = "ModosJogoSubtitulo"
	sub.text = "Campanha, Sobrevivência, Arena, Torre do Abismo, Titã Imortal, Ascensão e Mundo Aberto."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_body(sub, true)
	return sub


func _cartao(modo: Dictionary) -> PanelContainer:
	var mode_id := str(modo.get("id", ""))
	var card := PanelContainer.new()
	card.name = "Card_" + mode_id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(280, 86)
	ThemeKit.style_card(card)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	card.add_child(linha)

	var icone := TextureRect.new()
	icone.name = "Icon_" + mode_id
	icone.custom_minimum_size = Vector2(48, 48)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture = Catalog.icone(mode_id)
	linha.add_child(icone)

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	textos.add_theme_constant_override("separation", 4)
	linha.add_child(textos)

	var nome := Label.new()
	nome.name = "Nome_" + mode_id
	nome.text = str(modo.get("nome", mode_id))
	ThemeKit.style_body(nome, false)
	nome.add_theme_font_size_override("font_size", 18)
	nome.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	textos.add_child(nome)

	var desc := Label.new()
	desc.name = "Desc_" + mode_id
	desc.text = str(modo.get("descricao", ""))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_body(desc, true)
	textos.add_child(desc)

	var botao := Button.new()
	botao.name = "ModoBtn_" + mode_id
	botao.text = str(modo.get("botao", "Entrar"))
	botao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeKit.style_button(botao)
	botao.pressed.connect(_on_mode_pressed.bind(mode_id))
	linha.add_child(botao)
	_buttons[mode_id] = botao
	return card


func _preencher_cartoes() -> void:
	if _lista == null:
		return
	for child in _lista.get_children():
		_lista.remove_child(child)
		child.queue_free()
	_buttons.clear()
	var modos := Catalog.modos()
	if modos.is_empty():
		var vazio := Label.new()
		vazio.name = "ModosJogoVazio"
		vazio.text = "Nenhum modo disponível."
		ThemeKit.style_body(vazio, true)
		_lista.add_child(vazio)
		return
	var i := 0
	while i < modos.size():
		var linha := HBoxContainer.new()
		linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_theme_constant_override("separation", 8)
		_lista.add_child(linha)
		var na_linha := mini(_colunas, modos.size() - i)
		for _n in na_linha:
			linha.add_child(_cartao(modos[i]))
			i += 1


func _ajustar_colunas() -> void:
	if _lista == null:
		return
	var largura := size.x
	if largura <= 1.0:
		largura = get_viewport_rect().size.x
	var novas := 1 if largura < 900.0 else 2
	if novas == _colunas and _lista.get_child_count() > 0:
		return
	_colunas = novas
	_preencher_cartoes()


func _focar_primeiro() -> void:
	var ids := Catalog.ids()
	if ids.is_empty():
		return
	var primeiro := get_mode_button(ids[0])
	if primeiro != null:
		primeiro.grab_focus()


func _on_mode_pressed(mode_id: String) -> void:
	var modo := Catalog.por_id(mode_id)
	if modo.is_empty():
		_mostrar_status("Modo desconhecido.")
		return
	mode_selected.emit(mode_id)
	_mostrar_status("%s: Em breve" % str(modo.get("nome", mode_id)))
	_atualizar_cenario(modo)


func _painel_cenario() -> Control:
	var box := PanelContainer.new()
	box.name = "ModosJogoCenario"
	box.custom_minimum_size = Vector2(280, 0)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeKit.style_card(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)
	_detalhe_icone = TextureRect.new()
	_detalhe_icone.name = "CenarioIcone"
	_detalhe_icone.custom_minimum_size = Vector2(0, 120)
	_detalhe_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detalhe_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(_detalhe_icone)
	_detalhe_nome = Label.new()
	_detalhe_nome.name = "CenarioNome"
	_detalhe_nome.text = "Cenário da batalha"
	ThemeKit.style_title(_detalhe_nome)
	col.add_child(_detalhe_nome)
	_detalhe_texto = Label.new()
	_detalhe_texto.name = "CenarioTexto"
	_detalhe_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detalhe_texto.text = "Escolha um modo à esquerda. A entrada completa será ligada depois."
	ThemeKit.style_body(_detalhe_texto, true)
	col.add_child(_detalhe_texto)
	return box


func _atualizar_cenario(modo: Dictionary) -> void:
	if _detalhe_nome != null:
		_detalhe_nome.text = str(modo.get("nome", "Modo"))
	if _detalhe_texto != null:
		_detalhe_texto.text = str(modo.get("descricao", ""))
	if _detalhe_icone != null:
		_detalhe_icone.texture = Catalog.icone(str(modo.get("id", "")))


func _mostrar_status(texto: String) -> void:
	if _status == null:
		return
	_status.visible = true
	_status.text = texto
	_status.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)


func _fechar() -> void:
	closed.emit()
	if auto_free_on_close:
		queue_free()
		return
	visible = false
	if _status != null:
		_status.text = "Painel fechado."
