extends PanelContainer
## HUD inferior do Lobby: retrato, barras, Lutar / Forjar / Acampamento e 4 habilidades.

signal lutar_pedido
signal forjar_pedido
signal acampamento_pedido
signal habilidade_pedida(slot: int)

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Nav := preload("res://ui/nav/nav_catalog.gd")

var _host: Node
var _retrato: TextureRect
var _nivel: Label
var _hp: ProgressBar
var _mp: ProgressBar
var _xp: ProgressBar
var _skills: Array[Button] = []


func _ready() -> void:
	name = "NavBottomHud"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar()


func setup(host: Node) -> void:
	_host = host
	atualizar()


func atualizar() -> void:
	var host := _host if _host != null else self
	if _retrato != null:
		_retrato.texture = Nav.retrato(host)
	if _nivel != null:
		_nivel.text = "Nv. %d" % Nav.nivel(host)
	var sd := Nav.save_data(host)
	var stats: Dictionary = sd.get("estatisticas", {}) if sd.get("estatisticas", {}) is Dictionary else {}
	var vida_max := float(stats.get("vida_max", sd.get("vida_max", 100)))
	var vida := float(stats.get("vida", sd.get("vida", vida_max)))
	if vida_max <= 0.0:
		vida_max = 100.0
		vida = 100.0
	_por_barra(_hp, vida, vida_max)
	var mana_max := 110.0
	var mana := 110.0
	var hab := host.get_node_or_null("/root/HabilidadesManager")
	if hab != null and hab.has_method("get_energia"):
		mana = float(hab.call("get_energia"))
		if hab.get("energia_max") != null:
			mana_max = float(hab.get("energia_max"))
	_por_barra(_mp, mana, mana_max)
	var xp := float(sd.get("xp_prog", sd.get("xp", 0)))
	var xp_max := maxf(100.0, float(Nav.nivel(host)) * 100.0)
	_por_barra(_xp, fmod(xp, xp_max), xp_max)
	_preencher_skills(host)


func _montar() -> void:
	var sb := ThemeKit.panel_box(0.42)
	add_theme_stylebox_override("panel", sb)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	add_child(linha)

	_retrato = TextureRect.new()
	_retrato.name = "NavRetrato"
	_retrato.custom_minimum_size = Vector2(52, 52)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	linha.add_child(_retrato)

	var barras := VBoxContainer.new()
	barras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barras.add_theme_constant_override("separation", 3)
	linha.add_child(barras)
	_nivel = Label.new()
	_nivel.name = "NavHudNivel"
	_nivel.add_theme_font_size_override("font_size", 16)
	barras.add_child(_nivel)
	_hp = _barra(barras, "NavHp", Color(0.78, 0.22, 0.22))
	_mp = _barra(barras, "NavMp", Color(0.28, 0.48, 0.92))
	_xp = _barra(barras, "NavXp", Color(0.86, 0.72, 0.28))

	var acoes := VBoxContainer.new()
	acoes.add_theme_constant_override("separation", 4)
	linha.add_child(acoes)
	acoes.add_child(_acao("Lutar", "NavLutar", func() -> void: lutar_pedido.emit()))
	acoes.add_child(_acao("Forjar", "NavForjar", func() -> void: forjar_pedido.emit()))
	acoes.add_child(_acao("Acampamento", "NavAcampamento", func() -> void: acampamento_pedido.emit()))

	var skills := HBoxContainer.new()
	skills.add_theme_constant_override("separation", 6)
	linha.add_child(skills)
	for i in 4:
		var b := Button.new()
		b.name = "NavSkill_%d" % (i + 1)
		b.text = str(i + 1)
		b.custom_minimum_size = Vector2(52, 52)
		ThemeKit.style_button(b)
		var slot := i
		b.pressed.connect(func() -> void: habilidade_pedida.emit(slot))
		skills.add_child(b)
		_skills.append(b)


func _barra(pai: VBoxContainer, nome: String, cor: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.name = nome
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(160, 12)
	var fill := StyleBoxFlat.new()
	fill.bg_color = cor
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.10, 0.7)
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	pai.add_child(bar)
	return bar


func _acao(texto: String, nome: String, cb: Callable) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto
	b.custom_minimum_size = Vector2(128, 24)
	ThemeKit.style_button(b)
	b.pressed.connect(cb)
	return b


func _por_barra(bar: ProgressBar, atual: float, maximo: float) -> void:
	if bar == null:
		return
	bar.max_value = maxf(maximo, 1.0)
	bar.value = clampf(atual, 0.0, bar.max_value)


func _preencher_skills(host: Node) -> void:
	var hab := host.get_node_or_null("/root/HabilidadesManager")
	var nomes: Array[String] = ["1", "2", "3", "4"]
	if hab != null and hab.has_method("slots") and hab.has_method("get_skill"):
		var slots: Variant = hab.call("slots")
		var classe := Nav.classe(host)
		if slots is Array:
			for i in mini(4, (slots as Array).size()):
				var sk: Variant = hab.call("get_skill", classe, str(slots[i]))
				if sk is Dictionary:
					var nome := str((sk as Dictionary).get("nome", (sk as Dictionary).get("id", nomes[i])))
					nomes[i] = nome.substr(0, 8)
	for i in _skills.size():
		_skills[i].text = nomes[i]
		_skills[i].tooltip_text = nomes[i]
