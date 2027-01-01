extends Control
## Aba Equipar no layout da referência p9. Lê a bag e emite os sinais já usados pela Mochila.

signal equip_pedido(item_id: String)
signal slot_escolhido(slot_id: String)

const Tema := preload("res://scripts/ui/PainelTema.gd")
const Model := preload("res://scripts/ui/mochila/mochila_item_model.gd")
const Catalog := preload("res://scripts/ui/HeroPanelCatalog.gd")
const SLOT_SCENE := preload("res://scenes/ui/mochila/MochilaSlot.tscn")
const EQUIP_SLOT := preload("res://scenes/ui/hero/HeroEquipSlot.tscn")
const TooltipScene := preload("res://scenes/ui/TooltipComparacao.tscn")

const ESQUERDA: PackedStringArray = ["capacete", "asas", "armadura", "reliquia", "cinto", "acessorio", "botas"]
const DIREITA: PackedStringArray = ["luvas", "anel", "colar", "pulseira", "mascote", "montaria"]
const ARMAS: PackedStringArray = ["arma", "secundaria"]
const POR_PAGINA := 20

var _itens: Array[Dictionary] = []
var _classe: String = "warrior"
var _slot: String = "capacete"
var _aba: String = "itens"
var _pagina: int = 0
var _busca: String = ""
var _so_equipados: bool = false
var _ocultar_vazios: bool = false
var _escolhido: String = ""
var _slots: Dictionary = {}
var _grade: GridContainer
var _titulo_slot: Label
var _pagina_lbl: Label
var _aviso: Label
var _retrato: TextureRect
var _lista_sets: VBoxContainer
var _tooltip: Control
var _preview: Label


func _ready() -> void:
	name = "EquiparPainel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build()
	_tooltip = TooltipScene.instantiate() as Control
	add_child(_tooltip)


func definir(itens: Array, classe: String) -> void:
	_itens.clear()
	for item in itens:
		if item is Dictionary:
			_itens.append(Model.normalize(item))
	_classe = classe if classe != "" else "warrior"
	_refresh()


func slot_atual() -> String:
	return _slot


func selecionar_slot(slot_id: String) -> void:
	_slot = slot_id
	_pagina = 0
	_refresh()
	slot_escolhido.emit(_slot)


func item_escolhido() -> String:
	return _escolhido


func _build() -> void:
	var raiz := HBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 10)
	add_child(raiz)
	raiz.add_child(_coluna_sets())
	raiz.add_child(_coluna_heroi())
	raiz.add_child(_coluna_grade())


func _coluna_sets() -> Control:
	var col := VBoxContainer.new()
	col.name = "MeuSetColunaSets"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(150, 0)
	col.size_flags_stretch_ratio = 0.7
	col.add_theme_constant_override("separation", 6)
	var titulo := Label.new()
	titulo.text = "Sets salvos"
	Tema.style_label(titulo, true)
	col.add_child(titulo)
	_lista_sets = VBoxContainer.new()
	_lista_sets.name = "MeuSetLista"
	_lista_sets.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_lista_sets)
	var salvar := Button.new()
	salvar.name = "SalvarSet"
	salvar.text = "Salvar Set"
	salvar.pressed.connect(_avisar_sem_sets)
	Tema.style_button(salvar)
	col.add_child(salvar)
	var novo := Button.new()
	novo.name = "NovoSlotSet"
	novo.text = "+ Novo slot de set"
	novo.disabled = true
	novo.pressed.connect(_avisar_sem_sets)
	Tema.style_button(novo)
	col.add_child(novo)
	_aviso = Label.new()
	_aviso.name = "MeuSetAviso"
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.text = "Só o set atual está disponível. Os outros slots ficam desligados porque não há sistema de vários sets."
	Tema.style_label(_aviso, false)
	_aviso.add_theme_color_override("font_color", Tema.TEXT_DIM)
	col.add_child(_aviso)
	return col


func _coluna_heroi() -> Control:
	var col := VBoxContainer.new()
	col.name = "MeuSetColunaHeroi"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(260, 0)
	col.size_flags_stretch_ratio = 1.0
	col.clip_contents = true
	col.add_theme_constant_override("separation", 6)
	var ocultar := CheckBox.new()
	ocultar.name = "OcultarSlotsVazios"
	ocultar.text = "Ocultar slots vazios"
	ocultar.toggled.connect(func(ligado: bool) -> void:
		_ocultar_vazios = ligado
		_refresh()
	)
	col.add_child(ocultar)
	var palco := HBoxContainer.new()
	palco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	palco.add_theme_constant_override("separation", 6)
	col.add_child(palco)
	palco.add_child(_coluna_slots(ESQUERDA, "MeuSetSlotsEsq"))
	_retrato = TextureRect.new()
	_retrato.name = "MeuSetRetrato"
	_retrato.custom_minimum_size = Vector2(120, 180)
	_retrato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_retrato.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	palco.add_child(_retrato)
	palco.add_child(_coluna_slots(DIREITA, "MeuSetSlotsDir"))
	var armas := HBoxContainer.new()
	armas.name = "MeuSetArmas"
	armas.alignment = BoxContainer.ALIGNMENT_CENTER
	armas.add_theme_constant_override("separation", 8)
	col.add_child(armas)
	for slot_id in ARMAS:
		armas.add_child(_botao_slot(slot_id))
	return col


func _coluna_slots(ids: PackedStringArray, nome: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = nome
	col.custom_minimum_size = Vector2(64, 0)
	col.add_theme_constant_override("separation", 4)
	for slot_id in ids:
		col.add_child(_botao_slot(slot_id))
	return col


func _botao_slot(slot_id: String) -> Button:
	var btn := EQUIP_SLOT.instantiate() as Button
	if btn.has_method("setup"):
		btn.call("setup", slot_id, _classe)
	btn.name = "MeuSetSlot_%s" % slot_id
	btn.custom_minimum_size = Vector2(58, 58)
	btn.pressed.connect(selecionar_slot.bind(slot_id))
	_slots[slot_id] = btn
	return btn


func _coluna_grade() -> Control:
	var col := VBoxContainer.new()
	col.name = "MeuSetColunaGrade"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(340, 0)
	col.size_flags_stretch_ratio = 1.3
	col.add_theme_constant_override("separation", 6)
	var abas := HBoxContainer.new()
	abas.name = "MeuSetAbas"
	for spec in [["itens", "Itens"], ["sets", "Sets"], ["equipados", "Equipados"]]:
		var btn := Button.new()
		btn.name = "MeuSetAba_%s" % str(spec[0])
		btn.text = str(spec[1])
		btn.pressed.connect(_trocar_aba.bind(str(spec[0])))
		Tema.style_button(btn)
		abas.add_child(btn)
	col.add_child(abas)
	_titulo_slot = Label.new()
	_titulo_slot.name = "MeuSetTituloSlot"
	Tema.style_label(_titulo_slot, true)
	col.add_child(_titulo_slot)
	var acoes := HBoxContainer.new()
	var ignorar := Button.new()
	ignorar.name = "IgnorarSlot"
	ignorar.text = "Ignorar slot"
	ignorar.pressed.connect(func() -> void:
		_slot = ""
		_pagina = 0
		_refresh()
	)
	Tema.style_button(ignorar)
	acoes.add_child(ignorar)
	var mostrar := Button.new()
	mostrar.name = "MostrarEquipados"
	mostrar.text = "Mostrar equipados"
	mostrar.pressed.connect(func() -> void:
		_so_equipados = not _so_equipados
		_pagina = 0
		_refresh()
	)
	Tema.style_button(mostrar)
	acoes.add_child(mostrar)
	col.add_child(acoes)
	var filtros := HBoxContainer.new()
	var busca := LineEdit.new()
	busca.name = "MeuSetBusca"
	busca.placeholder_text = "Buscar"
	busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	busca.text_changed.connect(func(texto: String) -> void:
		_busca = texto
		_pagina = 0
		_refresh()
	)
	filtros.add_child(busca)
	col.add_child(filtros)
	_grade = GridContainer.new()
	_grade.name = "MeuSetGrade"
	_grade.columns = 5
	_grade.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grade.add_theme_constant_override("h_separation", 6)
	_grade.add_theme_constant_override("v_separation", 6)
	col.add_child(_grade)
	var pags := HBoxContainer.new()
	pags.alignment = BoxContainer.ALIGNMENT_CENTER
	var ant := Button.new()
	ant.name = "MeuSetPaginaAnt"
	ant.text = "<"
	ant.pressed.connect(_virar.bind(-1))
	pags.add_child(ant)
	_pagina_lbl = Label.new()
	_pagina_lbl.name = "MeuSetPagina"
	pags.add_child(_pagina_lbl)
	var prox := Button.new()
	prox.name = "MeuSetPaginaProx"
	prox.text = ">"
	prox.pressed.connect(_virar.bind(1))
	pags.add_child(prox)
	col.add_child(pags)
	var equipar := Button.new()
	equipar.name = "MeuSetEquipar"
	equipar.text = "Equipar"
	equipar.pressed.connect(_equipar_escolhido)
	Tema.style_button(equipar, true)
	col.add_child(equipar)
	_preview = Label.new()
	_preview.name = "MeuSetPreviewStats"
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.style_label(_preview, false)
	col.add_child(_preview)
	return col


func _refresh() -> void:
	if _retrato != null:
		_retrato.texture = Catalog.portrait_texture(_classe)
	_preencher_sets()
	_preencher_slots()
	_preencher_grade()


func _preencher_sets() -> void:
	if _lista_sets == null:
		return
	for child in _lista_sets.get_children():
		_lista_sets.remove_child(child)
		child.queue_free()
	var atual := Button.new()
	atual.name = "MeuSetSalvo_1"
	atual.text = "Set 1\nEquipamento atual"
	atual.alignment = HORIZONTAL_ALIGNMENT_LEFT
	Tema.style_button(atual, true)
	_lista_sets.add_child(atual)
	for i in range(2, 5):
		var outro := Button.new()
		outro.name = "MeuSetSalvo_%d" % i
		outro.text = "Set %d\nIndisponível" % i
		outro.disabled = true
		outro.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Tema.style_button(outro)
		_lista_sets.add_child(outro)


func _preencher_slots() -> void:
	for slot_id in _slots.keys():
		var btn: Button = _slots[slot_id]
		var item := _equipado_no_slot(str(slot_id))
		var vazio := item.is_empty()
		btn.visible = not (_ocultar_vazios and vazio)
		if btn.has_method("apply_item"):
			var dados := {"vazio": true} if vazio else item
			btn.call("apply_item", dados)
		if not vazio:
			var icone := btn.get_node_or_null("Icon") as TextureRect
			var tex := Model.texture_for(item)
			if icone != null and tex != null:
				icone.texture = tex
				icone.modulate = Color.WHITE
		if btn.has_method("set_selected"):
			btn.call("set_selected", str(slot_id) == _slot)
		btn.tooltip_text = Catalog.slot_label(str(slot_id)) if vazio else Model.display_name(item)


func _preencher_grade() -> void:
	if _grade == null:
		return
	for child in _grade.get_children():
		_grade.remove_child(child)
		child.queue_free()
	if _titulo_slot != null:
		_titulo_slot.text = "Todos os slots" if _slot == "" else Catalog.slot_label(_slot)
	var lista := _itens_visiveis()
	var paginas := maxi(1, int(ceil(float(lista.size()) / float(POR_PAGINA))))
	_pagina = clampi(_pagina, 0, paginas - 1)
	var inicio := _pagina * POR_PAGINA
	var fim := mini(lista.size(), inicio + POR_PAGINA)
	for i in range(inicio, fim):
		var item: Dictionary = lista[i]
		var slot := SLOT_SCENE.instantiate() as Button
		_grade.add_child(slot)
		if slot.has_method("setup_item"):
			slot.call("setup_item", item, str(item.get("uid", "")) == _escolhido)
		slot.pressed.connect(_escolher.bind(str(item.get("uid", ""))))
		slot.gui_input.connect(_duplo.bind(str(item.get("uid", ""))))
		if slot.has_signal("slot_hovered"):
			slot.connect("slot_hovered", _hover_item.bind(item))
		if slot.has_signal("slot_unhovered"):
			slot.connect("slot_unhovered", _sair_hover)
	if lista.is_empty():
		var vazio := Label.new()
		vazio.name = "MeuSetGradeVazia"
		vazio.text = "Nenhum item compatível com este slot."
		Tema.style_label(vazio, false)
		_grade.add_child(vazio)
	if _pagina_lbl != null:
		_pagina_lbl.text = "Página %d/%d" % [_pagina + 1, paginas]


func _itens_visiveis() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in _itens:
		if not Model.is_equipment(item):
			continue
		if _aba == "equipados" or _so_equipados:
			if not bool(item.get("equipado", false)):
				continue
		if _slot != "" and _slot_canonico(str(item.get("slot", ""))) != _slot:
			continue
		if _busca != "" and not str(item.get("nome", "")).to_lower().contains(_busca.to_lower()):
			continue
		out.append(item)
	return out


func _equipado_no_slot(slot_id: String) -> Dictionary:
	for item in _itens:
		if bool(item.get("equipado", false)) and _slot_canonico(str(item.get("slot", ""))) == slot_id:
			return item
	return {}


func _escolher(item_id: String) -> void:
	_escolhido = item_id
	_refresh()


func _duplo(event: InputEvent, item_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
		_escolhido = item_id
		_equipar_escolhido()


func _equipar_escolhido() -> void:
	if _escolhido != "":
		equip_pedido.emit(_escolhido)


func _trocar_aba(aba: String) -> void:
	_aba = aba
	_pagina = 0
	_refresh()


func _virar(passo: int) -> void:
	_pagina += passo
	_refresh()


func _hover_item(_slot_btn: Button, item: Dictionary) -> void:
	var Tooltip := preload("res://scripts/ui/TooltipComparacao.gd")
	var equipado: Dictionary = Tooltip.equipado_no_slot(_itens, str(item.get("slot", "")))
	if _tooltip != null and _tooltip.has_method("mostrar"):
		_tooltip.call("mostrar", item, equipado, get_global_mouse_position())
	var slot_id := str(item.get("slot", ""))
	if _slots.has(slot_id) and (_slots[slot_id] as Button).has_method("set_selected"):
		(_slots[slot_id] as Button).call("set_selected", true)
	if _preview != null:
		_preview.text = Tooltip.resumo(Tooltip.diferencas(item, equipado))


func _sair_hover(_slot_btn: Button = null) -> void:
	if _tooltip != null and _tooltip.has_method("esconder"):
		_tooltip.call("esconder")
	if _preview != null:
		_preview.text = ""
	_preencher_slots()


func mostrar_comparacao(item_id: String, ancora: Vector2 = Vector2.INF) -> void:
	for item in _itens:
		if str(item.get("uid", "")) == item_id:
			_hover_item(null, item)
			if ancora != Vector2.INF and _tooltip != null and _tooltip.has_method("mostrar"):
				var Tooltip := preload("res://scripts/ui/TooltipComparacao.gd")
				var equipado: Dictionary = Tooltip.equipado_no_slot(_itens, str(item.get("slot", "")))
				_tooltip.call("mostrar", item, equipado, ancora)
			return


func _slot_canonico(slot_id: String) -> String:
	match slot_id:
		"elmo", "helm", "head":
			return "capacete"
		"peito", "peitoral", "chest":
			return "armadura"
		"weapon":
			return "arma"
		_:
			return slot_id


func _avisar_sem_sets() -> void:
	if _aviso != null:
		_aviso.text = "Salvar outro set ainda não tem sistema ligado. O set atual continua sendo o equipamento vestido."
