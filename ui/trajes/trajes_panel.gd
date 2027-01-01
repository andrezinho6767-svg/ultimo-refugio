extends Control
## Painel AR de Trajes: lista, compra, equipar e feedback de combo.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const ThemeBoot := preload("res://ui/theme/visual_theme_boot.gd")
const Catalog := preload("res://ui/trajes/trajes_catalog.gd")
const Bridge := preload("res://ui/bridge/system_bridge.gd")
const HoldAction := preload("res://ui/quantity/hold_action.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")

var _overlay_host: Node = null
var _standalone: bool = true
var _selected: String = "dragao"
var _list: VBoxContainer
var _detail: Label
var _status: Label
var _balance: Label
var _buy: Button
var _equip: Button
var _combo: Label


func _ready() -> void:
	name = "TrajesPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = preload("res://scripts/ui/PainelTema.gd").shared_theme()
	ThemeBoot.ensure(get_tree())
	_build()
	refresh()


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host
	_standalone = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func select_traje(id: String) -> void:
	_selected = id
	refresh()


func buy_selected() -> bool:
	var result := Catalog.buy(self, _selected)
	_status.text = str(result.get("msg", ""))
	refresh()
	return bool(result.get("ok", false))


func equip_selected() -> bool:
	var result := Catalog.equip(self, _selected)
	_status.text = str(result.get("msg", ""))
	refresh()
	return bool(result.get("ok", false))


func refresh() -> void:
	if _balance != null:
		_balance.text = "Cristais: %d" % Bridge.crystal_balance(self)
	_fill_list()
	var row := Catalog.by_id(_selected)
	var owned := Catalog.is_owned(self, _selected)
	var equipped := Catalog.equipped(self) == _selected
	var combo := Catalog.combo_active(self, _selected)
	var detail := Catalog.combo_detail(self, _selected)
	if _detail != null:
		_detail.text = "%s\nPreço: %d cristais\nCombo: %s\nBônus: %s" % [
			str(row.get("nome", "")), int(row.get("preco", 0)), str(row.get("combo", "")), str(row.get("bonus", ""))
		]
	if _combo != null:
		if equipped and combo:
			_combo.text = "Combo ativo: %s\n%s" % [str(row.get("bonus", "")), detail]
			_combo.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
		elif equipped:
			_combo.text = "Traje equipado, combo ainda não satisfeito.\n%s" % detail
			_combo.add_theme_color_override("font_color", Color(0.98, 0.72, 0.42))
		else:
			_combo.text = "Nenhum combo ativo neste traje.\n%s" % detail
			_combo.add_theme_color_override("font_color", ThemeKit.TEXT_DIM)
		_pulse_combo(equipped and combo)
	if _buy != null:
		_buy.text = "Comprar — %d cristais" % int(row.get("preco", 0))
		_buy.disabled = owned
		ThemeKit.style_button(_buy, true)
	if _equip != null:
		_equip.text = "Equipado" if equipped else "Equipar"
		_equip.disabled = not owned or equipped
		ThemeKit.style_button(_equip, equipped)
	if _status != null and (_status.text == "" or _status.text.begins_with("Trajes")):
		if Bridge.trajes() != null:
			_status.text = "Trajes ligados a TrajesManager."
		else:
			_status.text = "Trajes em preview. %s" % Bridge.error_of("TrajesManager")


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = ThemeKit.SCENE_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var shell := PanelContainer.new()
	shell.name = "TrajesShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 20
	shell.offset_top = 64
	shell.offset_right = -20
	shell.offset_bottom = -12
	shell.add_theme_stylebox_override("panel", preload("res://scripts/ui/PainelTema.gd").panel_box())
	add_child(shell)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = Icons.texture_for_material("cristais")
	head.add_child(icon)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	var title := Label.new()
	title.name = "Title"
	title.text = "Trajes"
	ThemeKit.style_label(title, true)
	titles.add_child(title)
	_balance = Label.new()
	ThemeKit.style_label(_balance, false)
	titles.add_child(_balance)
	var transmog := Button.new()
	transmog.name = "OpenTransmog"
	transmog.text = "Transmogrificação"
	transmog.pressed.connect(_open_transmog)
	ThemeKit.style_button(transmog, false)
	head.add_child(transmog)
	var back := Button.new()
	back.name = "CloseBtn"
	back.text = "Fechar"
	back.pressed.connect(_go_back)
	ThemeKit.style_button(back, false)
	head.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "TrajeList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(320, 0)
	body.add_child(side)
	_detail = Label.new()
	_detail.name = "TrajeDetail"
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_detail, false)
	side.add_child(_detail)
	_combo = Label.new()
	_combo.name = "ComboFeedback"
	_combo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_combo, false)
	side.add_child(_combo)
	_buy = Button.new()
	_buy.name = "BuyTraje"
	side.add_child(_buy)
	HoldAction.attach(_buy, func() -> void: buy_selected(), func() -> void: buy_selected())
	HoldAction.disconnect_pressed(_buy)
	_equip = Button.new()
	_equip.name = "EquipTraje"
	_equip.pressed.connect(func() -> void: equip_selected())
	ThemeKit.style_button(_equip, false)
	side.add_child(_equip)
	_status = Label.new()
	_status.name = "TrajesStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	side.add_child(_status)


func _fill_list() -> void:
	for child in _list.get_children():
		child.queue_free()
	for row in Catalog.TRAJES:
		var id := str(row.get("id", ""))
		var card := Button.new()
		card.name = "Traje_%s" % id
		card.custom_minimum_size = Vector2(0, 72)
		var owned := Catalog.is_owned(self, id)
		var equipped := Catalog.equipped(self) == id
		card.text = "%s\n%d cristais · %s" % [str(row.get("nome", id)), int(row.get("preco", 0)), "equipado" if equipped else ("comprado" if owned else "à venda")]
		card.icon = Catalog.icon_for(id)
		card.expand_icon = true
		card.pressed.connect(select_traje.bind(id))
		ThemeKit.style_button(card, id == _selected)
		_list.add_child(card)


func _pulse_combo(active: bool) -> void:
	if _combo == null:
		return
	_combo.modulate = Color(1.15, 1.08, 0.72, 1.0) if active else Color.WHITE
	if not active:
		return
	var tw := create_tween()
	tw.tween_property(_combo, "modulate", Color.WHITE, 0.35)


func _open_transmog() -> void:
	var factory := load("res://ui/transmog/transmog_factory.gd")
	var host := _overlay_host if _overlay_host != null else get_parent()
	if factory != null and host != null:
		visible = false
		var panel: Variant = factory.open_overlay(host)
		if panel is Control and (panel as Control).has_signal("closed"):
			(panel as Control).closed.connect(func() -> void:
				visible = true
			)


func _go_back() -> void:
	closed.emit()
	if _standalone:
		get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn")
		return
	queue_free()
