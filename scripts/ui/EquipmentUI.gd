extends Control
const SLOT_PT := {"arma": "Arma", "armadura": "Armadura", "capacete": "Capacete", "elmo": "Elmo", "anel": "Anel", "botas": "Botas", "colar": "Colar", "escudo": "Escudo", "secundaria": "Secundária", "pulseira": "Pulseira", "acessorio": "Acessório", "asas": "Asas", "montaria": "Montaria", "reliquia": "Relíquia", "mascote": "Mascote", "cinto": "Cinto", "luvas": "Luvas"}
# Tela de Equipamentos — mostra slots com raridade, atributos e totais (incl. CRIT).

const RARITY_COLORS := {
	"comum": Color(0.65, 0.65, 0.7),
	"incomum": Color(0.35, 0.85, 0.45),
	"raro": Color(0.35, 0.65, 1.0),
	"epico": Color(0.75, 0.4, 0.95),
	"lendario": Color(1.0, 0.8, 0.25),
}


func _ready() -> void:
	var _bg := ColorRect.new()
	_bg.color = Color(0.05, 0.06, 0.09, 1.0)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	move_child(_bg, 0)
	if has_node("Panel"):
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.10, 0.14, 0.96)
		sb.border_color = Color(0.78, 0.63, 0.30, 0.92)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		$Panel.add_theme_stylebox_override("panel", sb)
	build()
	$Panel/Back.pressed.connect(func():
		var target := "res://scenes/MainMenu.tscn"
		var flow := get_node_or_null("/root/GameFlow")
		if flow and flow.has_method("daily_back_target"):
			target = flow.daily_back_target()
		get_tree().change_scene_to_file(target))


func build() -> void:
	var grid = $Panel/Grid
	for c in grid.get_children():
		c.queue_free()
	if not has_node("/root/GameData"):
		return
	var eq = {}
	if has_node("/root/EquipSys"):
		eq = get_node("/root/EquipSys").equipped
	for slot in get_node("/root/GameData").slots:
		var btn = Button.new()
		var item = eq.get(slot, {})
		var has_it: bool = item is Dictionary and not item.is_empty()
		var nome: String = "%s +%d" % [item.get("nome", "Item"), int(item.get("forge", 0))] if has_it else "Vazio"
		btn.text = "%s
%s" % [str(SLOT_PT.get(str(slot), str(slot).capitalize())), nome]
		btn.custom_minimum_size = Vector2(130, 56)
		if has_it:
			var rar := str(item.get("raridade", item.get("qualidade", "comum"))).to_lower()
			btn.add_theme_color_override("font_color", RARITY_COLORS.get(rar, Color.WHITE))
			btn.tooltip_text = "%s
Clique para desequipar" % _format_stats(item.get("stats", {}))
			btn.pressed.connect(_unequip.bind(str(slot)))
		grid.add_child(btn)
	_add_totals()


func _format_stats(stats: Variant) -> String:
	if not (stats is Dictionary) or stats.is_empty():
		return "Sem atributos"
	var parts: Array[String] = []
	for k in stats:
		if int(stats[k]) != 0:
			parts.append("%s +%d" % [str(k).to_upper(), int(stats[k])])
	return ", ".join(parts)


func _unequip(slot: String) -> void:
	if has_node("/root/ItemEquip") and get_node("/root/ItemEquip").unequip_to_inventory(slot):
		build()


func _add_totals() -> void:
	if not has_node("/root/EquipSys"):
		return
	var old := get_node_or_null("Totals")
	if old:
		old.queue_free()
	var t: Dictionary = get_node("/root/EquipSys").get_total_stats()
	var l := Label.new()
	l.name = "Totals"
	l.text = "Total equipado: ATK +%d  DEF +%d  VIDA +%d  VEL +%d  CRIT +%d%%
Clique em um item equipado para desequipar. Equipe itens pela Bolsa." % [
		int(t.get("atk", 0)),
		int(t.get("def", 0)),
		int(t.get("vida", 0)),
		int(t.get("vel", 0)),
		int(t.get("crit", 0)),
	]
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.anchor_top = 1.0
	l.offset_top = -88.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
