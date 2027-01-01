extends Control
## Painel Oficina do Lobby: abas Pedras, Gemas e Materiais.
## Layout baseado em docs/referencias/p1, p2 e p3.

signal closed

const Tema := preload("res://scripts/ui/PainelTema.gd")
const Catalogo := preload("res://scripts/ui/OficinaCatalogo.gd")
const Icons := preload("res://scripts/ui/IconeMaterialCatalogo.gd")

var _overlay_host: Node = null
var _aba: String = "pedras"
var _selecionado: Dictionary = {}
var _grade: GridContainer
var _titulo_item: Label
var _qtd_item: Label
var _status: Label
var _comprar_1: Button
var _comprar_lote: Button
var _fundir: Button
var _vender: Button
var _ouro: Label
var _cristais: Label
var _jade: Label
var _abas: Dictionary = {}
var _aba_ativa: Label


func _ready() -> void:
	name = "OficinaPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Tema.shared_theme()
	_build()
	mostrar_aba("pedras")


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func mostrar_aba(aba: String) -> void:
	_aba = aba if aba in ["pedras", "gemas", "materiais"] else "pedras"
	_selecionado = {}
	if _status != null:
		_status.text = ""
	_refresh()


func aba_atual() -> String:
	return _aba


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Tema.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var shell := PanelContainer.new()
	shell.name = "OficinaShell"
	shell.set_anchors_preset(Control.PRESET_CENTER)
	shell.offset_left = -460
	shell.offset_top = -280
	shell.offset_right = 460
	shell.offset_bottom = 280
	Tema.apply_panel(shell)
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	root.add_child(_build_header())
	root.add_child(_build_moedas())
	root.add_child(_build_abas())
	_aba_ativa = Label.new()
	_aba_ativa.name = "OficinaAbaAtiva"
	_aba_ativa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Tema.style_label(_aba_ativa, true)
	root.add_child(_aba_ativa)
	root.add_child(_build_dica())

	var scroll := ScrollContainer.new()
	scroll.name = "OficinaGradeScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 180)
	root.add_child(scroll)
	_grade = GridContainer.new()
	_grade.name = "OficinaGrade"
	_grade.columns = 6
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grade)

	root.add_child(_build_detalhe())


func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.name = "OficinaHeader"
	head.add_theme_constant_override("separation", 10)
	var icone := TextureRect.new()
	icone.custom_minimum_size = Vector2(36, 36)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture = Icons.textura("pedras")
	head.add_child(icone)
	var titulos := VBoxContainer.new()
	titulos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulos.add_theme_constant_override("separation", 0)
	var title := Label.new()
	title.name = "Title"
	title.text = "OFICINA"
	Tema.style_label(title, true)
	titulos.add_child(title)
	var sub := Label.new()
	sub.text = "FABRICAR, FUNDIR E COMPRAR"
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Tema.TEXT_DIM)
	titulos.add_child(sub)
	head.add_child(titulos)
	var back := Button.new()
	back.name = "OficinaVoltar"
	back.text = "Fechar"
	back.custom_minimum_size = Vector2(96, 32)
	Tema.style_button(back)
	back.pressed.connect(_go_back)
	head.add_child(back)
	return head


func _build_moedas() -> Control:
	var row := HBoxContainer.new()
	row.name = "OficinaMoedas"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_ouro = _moeda_label(row, "ouro", "OficinaOuro")
	_cristais = _moeda_label(row, "cristais", "OficinaCristais")
	_jade = _moeda_label(row, "jade", "OficinaJade")
	return row


func _moeda_label(row: HBoxContainer, icone_id: String, nome: String) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	row.add_child(box)
	var tex := TextureRect.new()
	tex.custom_minimum_size = Vector2(20, 20)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.texture = Icons.textura(icone_id)
	box.add_child(tex)
	var lbl := Label.new()
	lbl.name = nome
	Tema.style_label(lbl)
	box.add_child(lbl)
	return lbl


func _build_abas() -> Control:
	var row := HBoxContainer.new()
	row.name = "OficinaAbas"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	for spec in Catalogo.ABAS:
		var id := str(spec["id"])
		var btn := Button.new()
		btn.name = "Aba_%s" % id
		btn.custom_minimum_size = Vector2(180, 92)
		btn.toggle_mode = false
		Tema.style_button(btn)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		btn.add_child(col)
		var icone := TextureRect.new()
		icone.custom_minimum_size = Vector2(48, 48)
		icone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.texture = Catalogo.icone_aba(str(spec["icone"]))
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(icone)
		var lbl := Label.new()
		lbl.text = str(spec["nome"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Tema.style_label(lbl)
		col.add_child(lbl)
		btn.pressed.connect(_on_aba_pressed.bind(id))
		row.add_child(btn)
		_abas[id] = btn
	return row


func _build_dica() -> Control:
	var dica := Label.new()
	dica.name = "OficinaDica"
	dica.text = "DICA: SEGURE EM CIMA DO ITEM PARA ESCOLHER A QUANTIDADE. PARA FUNDIR OU UNIR, SEGUIR O BOTÃO FUNDIR / UNIR."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_font_size_override("font_size", 12)
	dica.add_theme_color_override("font_color", Tema.GOLD_BRIGHT)
	return dica


func _build_detalhe() -> Control:
	var box := PanelContainer.new()
	box.name = "OficinaDetalhe"
	Tema.apply_inner(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	_titulo_item = Label.new()
	_titulo_item.name = "OficinaItemNome"
	_titulo_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Tema.style_label(_titulo_item, true)
	col.add_child(_titulo_item)
	_qtd_item = Label.new()
	_qtd_item.name = "OficinaItemQtd"
	_qtd_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Tema.style_label(_qtd_item)
	col.add_child(_qtd_item)
	var acoes := HBoxContainer.new()
	acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	acoes.add_theme_constant_override("separation", 8)
	col.add_child(acoes)
	_comprar_1 = _acao(acoes, "OficinaComprar1", "Comprar 1")
	_comprar_1.pressed.connect(func() -> void: _comprar(1))
	_comprar_lote = _acao(acoes, "OficinaComprarLote", "Comprar 10")
	_comprar_lote.pressed.connect(func() -> void: _comprar(10))
	_fundir = _acao(acoes, "OficinaFundir", "Fundir / Unir")
	_fundir.pressed.connect(_fundir_selecionado)
	_vender = _acao(acoes, "OficinaVender", "Vender")
	_vender.pressed.connect(_vender_selecionado)
	_status = Label.new()
	_status.name = "OficinaStatus"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.style_label(_status)
	col.add_child(_status)
	return box


func _acao(host: HBoxContainer, nome: String, texto: String) -> Button:
	var btn := Button.new()
	btn.name = nome
	btn.text = texto
	btn.custom_minimum_size = Vector2(140, 34)
	Tema.style_button(btn)
	host.add_child(btn)
	return btn


func _refresh() -> void:
	_atualizar_moedas()
	_atualizar_abas()
	_preencher_grade()
	_atualizar_detalhe()


func _atualizar_moedas() -> void:
	if _ouro != null:
		_ouro.text = Tema.fmt_int(Catalogo.saldo(self, "ouro"))
	if _cristais != null:
		_cristais.text = Tema.fmt_int(Catalogo.saldo(self, "cristais"))
	if _jade != null:
		_jade.text = Tema.fmt_int(Catalogo.saldo(self, "jade"))


func _on_aba_pressed(aba: String) -> void:
	mostrar_aba(aba)


func _atualizar_abas() -> void:
	for id in _abas.keys():
		var btn := _abas[id] as Button
		var ativa := str(id) == _aba
		Tema.style_button(btn, ativa)
		btn.set_meta("aba_ativa", ativa)
		btn.modulate = Color(1, 1, 1, 1) if ativa else Color(0.82, 0.82, 0.82, 0.92)
	if _aba_ativa != null:
		_aba_ativa.text = "Aba ativa: %s" % _nome_aba(_aba)
	if _grade != null:
		_grade.name = "OficinaGrade_%s" % _aba


func _nome_aba(aba: String) -> String:
	for spec in Catalogo.ABAS:
		if str(spec.get("id", "")) == aba:
			return str(spec.get("nome", aba))
	return aba.capitalize()


func _limpar_grade() -> void:
	if _grade == null:
		return
	for child in _grade.get_children():
		_grade.remove_child(child)
		child.queue_free()


func _preencher_grade() -> void:
	_limpar_grade()
	_grade.columns = 4 if _aba == "gemas" else 6
	var itens := Catalogo.itens_da_aba(_aba)
	if itens.is_empty():
		var vazio := Label.new()
		vazio.name = "OficinaGradeVazia"
		vazio.text = "Nenhum item nesta aba."
		Tema.style_label(vazio, false)
		_grade.add_child(vazio)
		return
	if _selecionado.is_empty() and not itens.is_empty():
		_selecionado = itens[0]
	for item in itens:
		_grade.add_child(_card_item(item))


func _card_item(item: Dictionary) -> Button:
	var id := str(item.get("id", ""))
	var btn := Button.new()
	btn.name = "Item_%s" % id
	btn.custom_minimum_size = Vector2(128, 108)
	btn.clip_contents = true
	var selected := str(_selecionado.get("id", "")) == id
	btn.add_theme_stylebox_override("normal", Tema.slot_box(selected))
	btn.add_theme_stylebox_override("hover", Tema.slot_box(true))
	btn.add_theme_stylebox_override("pressed", Tema.slot_box(true))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 6
	col.offset_top = 6
	col.offset_right = -6
	col.offset_bottom = -6
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	btn.add_child(col)
	var qtd := Label.new()
	qtd.text = Tema.fmt_int(Catalogo.quantidade(self, item))
	qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qtd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qtd.add_theme_font_size_override("font_size", 12)
	qtd.add_theme_color_override("font_color", Tema.GOLD_BRIGHT)
	col.add_child(qtd)
	var icone := TextureRect.new()
	icone.custom_minimum_size = Vector2(48, 48)
	icone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture = Catalogo.icone_item(item)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(icone)
	var nome := Label.new()
	nome.text = str(item.get("rotulo", item.get("nome", id)))
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nome.add_theme_font_size_override("font_size", 12)
	nome.add_theme_color_override("font_color", Tema.TEXT)
	col.add_child(nome)
	btn.tooltip_text = "%s\nVocê tem %s" % [str(item.get("nome", id)), Tema.fmt_int(Catalogo.quantidade(self, item))]
	btn.focus_mode = Control.FOCUS_ALL
	btn.pressed.connect(func() -> void:
		_selecionado = item
		_refresh()
	)
	return btn


func _atualizar_detalhe() -> void:
	if _selecionado.is_empty():
		_titulo_item.text = "Selecione um item"
		_qtd_item.text = ""
		_comprar_1.disabled = true
		_comprar_lote.disabled = true
		_fundir.disabled = true
		_vender.disabled = true
		return
	var qtd := Catalogo.quantidade(self, _selecionado)
	_titulo_item.text = str(_selecionado.get("nome", "")).to_upper()
	_qtd_item.text = "Você tem %s" % Tema.fmt_int(qtd)
	var shop_id := str(_selecionado.get("shop_id", ""))
	var oferta := Catalogo.oferta_loja(self, shop_id)
	_comprar_1.disabled = oferta.is_empty()
	_comprar_lote.disabled = oferta.is_empty()
	_comprar_1.text = "Comprar 1 · %s" % Catalogo.preco_texto(oferta, 1)
	_comprar_lote.text = "Comprar 10 · %s" % Catalogo.preco_texto(oferta, 10)
	_fundir.disabled = not _pode_fundir()
	_vender.disabled = false
	if _status != null and _status.text == "":
		_status.text = "Escolha um item da grade."


func _pode_fundir() -> bool:
	var tipo := str(_selecionado.get("tipo", ""))
	if tipo == "pedra":
		return int(_selecionado.get("nivel", 1)) < 12
	if tipo == "gema":
		return int(_selecionado.get("grau", 0)) < 2
	return false


func _comprar(qtd: int) -> void:
	var shop_id := str(_selecionado.get("shop_id", ""))
	var eco := get_node_or_null("/root/EconomyManager")
	if eco == null or not eco.has_method("buy_shop_item") or shop_id == "":
		_status.text = "Esta oferta não está no catálogo da loja."
		return
	var res: Variant = eco.call("buy_shop_item", shop_id, qtd)
	if res is Dictionary:
		_status.text = str((res as Dictionary).get("msg", "Compra concluída."))
	else:
		_status.text = "Não foi possível comprar."
	_refresh()


func _fundir_selecionado() -> void:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge == null:
		_status.text = "ForgeSys indisponível."
		return
	var tipo := str(_selecionado.get("tipo", ""))
	var res: Variant = {}
	if tipo == "pedra" and forge.has_method("fuse_stones"):
		res = forge.call("fuse_stones", int(_selecionado.get("nivel", 1)), 1)
	elif tipo == "gema" and forge.has_method("fuse_gems"):
		res = forge.call("fuse_gems", str(_selecionado.get("gem_id", "")), int(_selecionado.get("grau", 0)), 1)
	else:
		_status.text = "Este item não pode ser fundido."
		return
	if res is Dictionary:
		_status.text = str((res as Dictionary).get("msg", "Fusão concluída."))
	_refresh()


func _vender_selecionado() -> void:
	_status.text = "Venda de materiais ainda não tem API no EconomyManager."


func _go_back() -> void:
	closed.emit()
	if _overlay_host != null and is_instance_valid(_overlay_host) and _overlay_host.has_method("close_panel"):
		return
	queue_free()
