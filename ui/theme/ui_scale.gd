class_name UiScale
extends RefCounted
## Escala compartilhada dos painéis: fonte, ícone e estrutura de slot.

const FONT_MIN := 16
const FONT_BODY := 17
const FONT_TITLE := 22
const ICON_SLOT := 48
const ICON_DETAIL := 64
const SLOT_MIN := 72

const TITLE_NAMES := {
	"Title": true,
	"HeroName": true,
	"FuseTitle": true,
	"SocketTitle": true,
}


static func apply_fonts(node: Node) -> void:
	if node == null:
		return
	if str(node.name) == "QuantityPanel" or str(node.name) == "QuantityHost":
		return
	if node is Label and not _eh_rotulo_medalha(node):
		_bump_control_font(node as Control, "font_size", _title_size(node))
	elif node is Button:
		_bump_control_font(node as Control, "font_size", FONT_MIN)
	elif node is RichTextLabel:
		var rtl := node as RichTextLabel
		for key in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
			var cur := rtl.get_theme_font_size(key)
			if cur < FONT_MIN:
				rtl.add_theme_font_size_override(key, FONT_MIN)
	elif node is ItemList:
		_bump_control_font(node as Control, "font_size", FONT_MIN)
	for child in node.get_children():
		apply_fonts(child)


static func slot_style(border: Color, selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, 0.30)
	sb.border_color = Color(1.0, 0.90, 0.55, 0.95) if selected else border
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 2
	return sb


static func _eh_rotulo_medalha(node: Node) -> bool:
	## Rótulo e glifo dos medalhões AR ficam com a tipografia de MedalhaAR.
	if str(node.name) != "Caption" and str(node.name) != "Glyph":
		return false
	var pai := node.get_parent()
	return pai != null and str(pai.name).begins_with("Tab_")


static func _title_size(node: Node) -> int:
	if TITLE_NAMES.has(str(node.name)):
		return FONT_TITLE
	if node is Label:
		var text := (node as Label).text
		if text in ["Mochila", "Forja", "Personagem", "Loteria", "Habilidades", "Missões", "Ranking", "Trajes", "Árvore da Linhagem", "Set", "Transmogrificação"]:
			return FONT_TITLE
	return FONT_BODY


static func _bump_control_font(ctrl: Control, key: String, minimum: int) -> void:
	var cur := ctrl.get_theme_font_size(key)
	if cur < minimum:
		ctrl.add_theme_font_size_override(key, minimum)
