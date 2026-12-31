extends PanelContainer
## Barra superior do Lobby: logo, abas, moedas, nível e configurações.

signal aba_pedida(tab_id: String)
signal modos_pedidos
signal config_pedida

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Nav := preload("res://ui/nav/nav_catalog.gd")

var _ativa: String = "jogar"
var _botoes: Dictionary = {}
var _ouro: Label
var _cristais: Label
var _jade: Label
var _energia: Label
var _nivel: Label
var _host: Node


func _ready() -> void:
	name = "NavTopBar"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar()


func setup(host: Node) -> void:
	_host = host
	atualizar()


func marcar(tab_id: String) -> void:
	_ativa = tab_id
	for id in _botoes.keys():
		ThemeKit.style_button(_botoes[id] as Button, str(id) == tab_id)


func atualizar() -> void:
	var host := _host if _host != null else self
	if _ouro != null:
		_ouro.text = str(Nav.saldo(host, "ouro"))
	if _cristais != null:
		_cristais.text = str(Nav.saldo(host, "cristais"))
	if _jade != null:
		_jade.text = str(Nav.saldo(host, "jade"))
	if _energia != null:
		var info := Nav.energia_economia(host)
		if bool(info.get("ok", false)):
			_energia.text = str(int(info.get("valor", 0)))
		else:
			_energia.text = str(int(Nav.save_data(host).get("energia", 0)))
	if _nivel != null:
		_nivel.text = "Nv. %d" % Nav.nivel(host)


func _montar() -> void:
	var sb := ThemeKit.panel_box(0.42)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	add_theme_stylebox_override("panel", sb)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	add_child(linha)

	var logo := Label.new()
	logo.name = "NavLogo"
	logo.text = "Último Refúgio"
	logo.add_theme_font_size_override("font_size", 20)
	logo.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	linha.add_child(logo)

	var abas := HBoxContainer.new()
	abas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abas.alignment = BoxContainer.ALIGNMENT_CENTER
	abas.add_theme_constant_override("separation", 4)
	linha.add_child(abas)
	for spec in Nav.TOP_TABS:
		var id := str(spec["id"])
		var b := Button.new()
		b.name = "NavTab_" + id
		b.text = str(spec["label"])
		b.custom_minimum_size = Vector2(84, 32)
		ThemeKit.style_button(b, id == _ativa)
		b.pressed.connect(func() -> void: _clicar(id))
		abas.add_child(b)
		_botoes[id] = b

	_ouro = _moeda(linha, "ouro", "NavOuro")
	_cristais = _moeda(linha, "cristais", "NavCristais")
	_jade = _moeda(linha, "jade", "NavJade")
	_energia = _moeda(linha, "energia", "NavEnergia")
	_nivel = Label.new()
	_nivel.name = "NavNivel"
	_nivel.add_theme_font_size_override("font_size", 16)
	_nivel.add_theme_color_override("font_color", ThemeKit.TEXT)
	linha.add_child(_nivel)
	var cfg := Button.new()
	cfg.name = "NavConfig"
	cfg.text = "⚙"
	cfg.custom_minimum_size = Vector2(40, 32)
	ThemeKit.style_button(cfg)
	cfg.pressed.connect(func() -> void: config_pedida.emit())
	linha.add_child(cfg)


func _moeda(linha: HBoxContainer, icone: String, nome: String) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	linha.add_child(box)
	var moldura := Control.new()
	moldura.custom_minimum_size = Vector2(22, 22)
	moldura.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(moldura)
	var tex := TextureRect.new()
	tex.texture = Nav.icone(icone)
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	moldura.add_child(tex)
	var lbl := Label.new()
	lbl.name = nome
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", ThemeKit.TEXT)
	box.add_child(lbl)
	return lbl


func _clicar(id: String) -> void:
	marcar(id)
	if id == "jogar":
		modos_pedidos.emit()
		return
	aba_pedida.emit(id)
