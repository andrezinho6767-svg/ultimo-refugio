extends Button
## Card/slot reutilizável da grade do Mercado: ícone placeholder, nome e preço.

signal card_selected(item_id: String)

const ThemeKit := preload("res://scripts/ui/loja/loja_theme.gd")
const Catalog := preload("res://scripts/ui/loja/loja_catalog.gd")

var item_id: String = ""
var item_data: Dictionary = {}

var _icon_fill: ColorRect
var _icon_glyph: Label
var _icon_tex: TextureRect
var _name_lbl: Label
var _price_lbl: Label
var _built: bool = false
var _selected: bool = false


func _ready() -> void:
	_ensure_visuals()
	pressed.connect(_on_pressed)
	focus_mode = Control.FOCUS_ALL
	toggle_mode = false


func setup(data: Dictionary) -> void:
	_ensure_visuals()
	item_data = Catalog.normalize_item(data)
	item_id = str(item_data.get("id", ""))
	name = "MarketCard_%s" % item_id
	_name_lbl.text = str(item_data.get("nome", item_id))
	var moeda := str(item_data.get("moeda", "ouro"))
	var preco := int(item_data.get("preco", 0))
	_price_lbl.text = "%s %s" % [Catalog.format_amount(preco), Catalog.currency_name(moeda)]
	_price_lbl.add_theme_color_override("font_color", ThemeKit.currency_color(moeda))
	_icon_glyph.text = str(item_data.get("glyph", "◇"))
	_apply_icon(item_data.get("icone", null))
	set_selected(_selected)
	tooltip_text = _tooltip_loja(item_data)
	_pintar_raridade(str(item_data.get("raridade", "")))


func set_selected(on: bool) -> void:
	_selected = on
	_ensure_visuals()
	var box := ThemeKit.card_box(on)
	add_theme_stylebox_override("normal", box)
	add_theme_stylebox_override("hover", ThemeKit.card_box(true))
	add_theme_stylebox_override("pressed", ThemeKit.card_box(true))
	add_theme_stylebox_override("focus", ThemeKit.card_box(true))


func _on_pressed() -> void:
	card_selected.emit(item_id)


func _ensure_visuals() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(142, 162)
	clip_contents = true
	text = ""
	flat = false
	var col := VBoxContainer.new()
	col.name = "CardBody"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 8
	col.offset_top = 8
	col.offset_right = -8
	col.offset_bottom = -8
	col.add_theme_constant_override("separation", 6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(col)

	var icon_host := Control.new()
	icon_host.name = "IconHost"
	icon_host.custom_minimum_size = Vector2(48, 48)
	icon_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_host.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(icon_host)

	_icon_fill = ColorRect.new()
	_icon_fill.name = "IconFill"
	_icon_fill.color = Color(0.16, 0.18, 0.24, 0.92)
	_icon_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_host.add_child(_icon_fill)

	_icon_tex = TextureRect.new()
	_icon_tex.name = "IconTexture"
	_icon_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_tex.visible = false
	icon_host.add_child(_icon_tex)

	_icon_glyph = Label.new()
	_icon_glyph.name = "IconGlyph"
	_icon_glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icon_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_icon_glyph.add_theme_font_size_override("font_size", 24)
	_icon_glyph.add_theme_color_override("font_color", ThemeKit.GOLD_BRIGHT)
	_icon_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_host.add_child(_icon_glyph)

	_name_lbl = Label.new()
	_name_lbl.name = "ItemName"
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_lbl.max_lines_visible = 2
	_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_lbl.custom_minimum_size = Vector2(0, 34)
	_name_lbl.add_theme_font_size_override("font_size", 13)
	_name_lbl.add_theme_color_override("font_color", ThemeKit.TEXT)
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_name_lbl)

	_price_lbl = Label.new()
	_price_lbl.name = "ItemPrice"
	_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_lbl.add_theme_font_size_override("font_size", 13)
	_price_lbl.custom_minimum_size = Vector2(0, 18)
	_price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_price_lbl)

	set_selected(false)


func _tooltip_loja(data: Dictionary) -> String:
	var linhas: PackedStringArray = [
		str(data.get("nome", item_id)),
		"%s %s" % [str(data.get("preco", 0)), str(data.get("moeda", "ouro"))],
	]
	var raridade := str(data.get("raridade", ""))
	if raridade != "":
		linhas.append(raridade.capitalize())
	var stats: Variant = data.get("stats", {})
	if stats is Dictionary:
		for key in (stats as Dictionary).keys():
			linhas.append("%s +%s" % [str(key).capitalize(), str((stats as Dictionary)[key])])
	return "\n".join(linhas)


func _pintar_raridade(raridade: String) -> void:
	var Model := load("res://scripts/ui/mochila/mochila_item_model.gd")
	if Model == null or raridade == "":
		return
	var cor: Color = Model.rarity_color({"raridade": raridade})
	_icon_fill.color = Color(cor.r, cor.g, cor.b, 0.35)


func _apply_icon(icone: Variant) -> void:
	_icon_tex.texture = null
	_icon_tex.visible = false
	_icon_glyph.visible = true
	if icone is Texture2D:
		_icon_tex.texture = icone
		_icon_tex.visible = true
		_icon_glyph.visible = false
		return
	if icone is String and str(icone) != "" and ResourceLoader.exists(str(icone)):
		var loaded: Variant = load(str(icone))
		if loaded is Texture2D:
			_icon_tex.texture = loaded
			_icon_tex.visible = true
			_icon_glyph.visible = false
