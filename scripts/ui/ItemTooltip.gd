class_name ItemTooltip
extends PanelContainer
## Painel informativo da Mochila: nome, +nível, raridade, stats, soquetes, gemas e custo.

const ItemDataScript := preload("res://scripts/inventory/ItemData.gd")

var _body: RichTextLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	custom_minimum_size = Vector2(280, 180)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.11, 0.96)
	sb.border_color = Color(0.82, 0.68, 0.34, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.custom_minimum_size = Vector2(260, 160)
	add_child(_body)


func show_item(item, at: Vector2 = Vector2.ZERO) -> void:
	if item == null:
		hide_tip()
		return
	if _body == null:
		_ready()
	_body.text = build_bbcode(item)
	visible = true
	if at != Vector2.ZERO:
		global_position = at + Vector2(16, 16)
		_clamp_to_viewport()


func hide_tip() -> void:
	visible = false


func build_bbcode(item) -> String:
	var inv := get_node_or_null("/root/InventorySys")
	var forge := get_node_or_null("/root/ForgeSys")
	var gems: Dictionary = inv.gem_catalog() if inv != null and inv.has_method("gem_catalog") else {}
	var col: String = item.rarity_color().to_html(false)
	var lines: PackedStringArray = []
	lines.append("[color=#%s][b]%s[/b][/color]" % [col, item.display_name()])
	lines.append("[color=#%s]%s[/color]" % [col, item.rarity_label()])
	if item.is_equipment():
		lines.append("Nível: +%d" % item.forge)
	lines.append("Stats: %s" % item.format_stats())
	if item.is_equipment():
		lines.append("Soquetes: %s" % item.format_sockets())
		lines.append("Gemas: %s" % item.format_gems(gems))
		if forge != null and item.forge < 12:
			var raw: Dictionary = item.to_dict()
			raw["slot"] = item.slot
			raw["forge"] = item.forge
			var gold := int(forge.cost_for(raw))
			var mats: Dictionary = forge.materials_for(raw)
			var mat_txt := str(forge.format_materials(mats))
			lines.append("Upgrade +%d: %d ouro" % [item.forge + 1, gold])
			lines.append("Materiais: %s" % mat_txt)
		elif item.forge >= 12:
			lines.append("Upgrade: máximo +12")
	elif item.categoria == ItemDataScript.CATEGORIA_CONSUMIVEL:
		lines.append("Efeito: %s +%d" % [item.efeito, int(item.valor)])
	elif item.virtual_entry:
		lines.append("Quantidade: %d" % item.quantidade)
	return "\n".join(lines)


func _clamp_to_viewport() -> void:
	var vp := get_viewport_rect().size
	var sz := size
	if sz.x < 8:
		sz = custom_minimum_size
	global_position.x = clampf(global_position.x, 8.0, maxf(8.0, vp.x - sz.x - 8.0))
	global_position.y = clampf(global_position.y, 8.0, maxf(8.0, vp.y - sz.y - 8.0))
