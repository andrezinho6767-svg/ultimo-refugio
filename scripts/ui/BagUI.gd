extends Control

const RARITY_COLORS := {
	"comum": Color(0.7, 0.7, 0.75),
	"incomum": Color(0.3, 0.9, 0.4),
	"raro": Color(0.3, 0.6, 1.0),
	"epico": Color(0.8, 0.4, 1.0),
	"lendario": Color(1.0, 0.75, 0.2),
}

const SLOT_ICONS := {
	"arma": "⚔",
	"armadura": "🛡",
	"capacete": "🪖",
	"elmo": "🪖",
	"botas": "🥾",
	"anel": "💍",
	"colar": "📿",
}

var _selected: int = -1
var _list: ItemList
var _detail: RichTextLabel
var _gold_label: Label

func _ready() -> void:
	_setup_background()
	_setup_header()
	_setup_item_grid()
	_setup_detail_panel()
	_setup_actions()
	_setup_back()
	_refresh()

func _setup_background() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.1, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)

func _setup_header() -> void:
	var title := Label.new()
	title.text = "Bolsa"
	title.position = Vector2(40, 20)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	add_child(title)
	
	_gold_label = Label.new()
	_gold_label.position = Vector2(200, 25)
	_gold_label.add_theme_font_size_override("font_size", 22)
	_gold_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	add_child(_gold_label)

func _setup_item_grid() -> void:
	var panel := Panel.new()
	panel.position = Vector2(30, 80)
	panel.size = Vector2(400, 500)
	add_child(panel)
	
	_list = ItemList.new()
	_list.size = Vector2(380, 480)
	_list.position = Vector2(10, 10)
	_list.max_columns = 4
	_list.fixed_icon_size = Vector2(64, 64)
	_list.item_selected.connect(_on_select)
	panel.add_child(_list)

func _setup_detail_panel() -> void:
	var panel := Panel.new()
	panel.position = Vector2(450, 80)
	panel.size = Vector2(350, 300)
	add_child(panel)
	
	_detail = RichTextLabel.new()
	_detail.size = Vector2(330, 280)
	_detail.position = Vector2(10, 10)
	_detail.bbcode_enabled = true
	panel.add_child(_detail)

func _setup_actions() -> void:
	var hbox := HBoxContainer.new()
	hbox.position = Vector2(450, 400)
	add_child(hbox)
	
	var equip := Button.new()
	equip.text = "Equipar"
	equip.custom_minimum_size = Vector2(120, 45)
	equip.pressed.connect(_on_equip)
	hbox.add_child(equip)
	
	var sell := Button.new()
	sell.text = "Vender"
	sell.custom_minimum_size = Vector2(120, 45)
	sell.pressed.connect(_on_sell)
	hbox.add_child(sell)

func _setup_back() -> void:
	var back := Button.new()
	back.text = "Voltar"
	back.position = Vector2(40, 600)
	back.custom_minimum_size = Vector2(140, 45)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/lobby/Lobby.tscn"))
	add_child(back)

func _refresh() -> void:
	if not has_node("/root/SaveManager"):
		return
	var save = get_node("/root/SaveManager").save_data
	_gold_label.text = "Ouro: %d" % int(save.get("ouro", 0))
	_list.clear()
	var inv = save.get("inv", [])
	for item in inv:
		if item is Dictionary:
			var nome = str(item.get("nome", "Item"))
			var slot = str(item.get("slot", ""))
			var icon = SLOT_ICONS.get(slot, "📦")
			_list.add_item("%s %s" % [icon, nome])

func _on_select(idx: int) -> void:
	_selected = idx
	if not has_node("/root/SaveManager"):
		return
	var inv = get_node("/root/SaveManager").save_data.get("inv", [])
	if idx < 0 or idx >= inv.size():
		return
	var item = inv[idx]
	var rar = str(item.get("raridade", "comum"))
	var color = RARITY_COLORS.get(rar, Color.WHITE)
	var stats = item.get("stats", {})
	var text = "[color=#%s]%s[/color]\n" % [color.to_html(false), item.get("nome", "Item")]
	text += "Raridade: %s\nSlot: %s\n" % [rar.capitalize(), item.get("slot", "")]
	text += "Forja: +%d\n\n" % int(item.get("forge", 0))
	for k in stats:
		text += "%s: %s\n" % [k, stats[k]]
	_detail.text = text

func _on_equip() -> void:
	if _selected < 0:
		return
	if has_node("/root/EquipSys"):
		get_node("/root/EquipSys").equip(_selected)
		_refresh()

func _on_sell() -> void:
	if _selected < 0:
		return
	if has_node("/root/SaveManager"):
		var save = get_node("/root/SaveManager")
		var inv = save.save_data.get("inv", [])
		if _selected < inv.size():
			var item = inv[_selected]
			var price = int(item.get("preco", 10))
			save.save_data.ouro = int(save.save_data.get("ouro", 0)) + price
			inv.remove_at(_selected)
			save.store()
			_selected = -1
			_refresh()
