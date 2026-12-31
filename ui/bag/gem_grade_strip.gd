extends RefCounted
## Mostra gemas por grau na Mochila sem alterar BagUI.
## Lê ForgeSys.get_gemas_por_grau() e só acrescenta uma faixa visual.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Catalog := preload("res://ui/forja/altar_catalog.gd")
const STRIP_NAME := "GemGradeStrip"


static func refresh(bag: Node) -> void:
	if bag == null:
		return
	var panel := bag.get_node_or_null("Panel") as Control
	if panel == null:
		panel = bag as Control
	if panel == null:
		return
	var strip := panel.get_node_or_null(STRIP_NAME) as HBoxContainer
	if strip == null:
		strip = HBoxContainer.new()
		strip.name = STRIP_NAME
		strip.add_theme_constant_override("separation", 6)
		strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		strip.offset_left = 12
		strip.offset_right = -12
		strip.offset_top = -118
		strip.offset_bottom = -78
		panel.add_child(strip)
	for child in strip.get_children():
		child.queue_free()
	for row in Catalog.gem_grade_rows(bag):
		var cell := Button.new()
		cell.name = "Gem_%s" % str(row.get("id", ""))
		cell.custom_minimum_size = Vector2(72, 36)
		cell.icon = Catalog.icon_for(str(row.get("icon", "")))
		cell.expand_icon = true
		cell.text = "x%d" % int(row.get("qty", 0))
		cell.tooltip_text = str(row.get("nome", ""))
		ThemeKit.style_button(cell, false)
		strip.add_child(cell)
