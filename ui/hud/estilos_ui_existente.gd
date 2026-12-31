extends RefCounted
class_name EstilosUiExistente
## Temas/estilos para a UI que já existe no jogo, sem mudar a lógica:
##   combo_label.gd  (Label)        -> estilizar_combo_label(label)
##   xp_bar.gd       (ProgressBar)  -> estilizar_xp_bar(barra)
##   mission_list.gd (VBoxContainer no lobby) -> estilizar_mission_list(vbox)
##   RewardPopup     (CanvasLayer 50) -> estilizar_reward_popup(popup)
##
## Cada função só mexe em tema/estilo. Se o nó tiver filhos Label/Panel, eles também recebem o estilo.

const FONTE_TITULO := preload("res://ui/forja/fontes/Cinzel.ttf")
const FONTE_TEXTO := preload("res://ui/forja/fontes/AlegreyaSans-Regular.ttf")
const FONTE_TEXTO_BOLD := preload("res://ui/forja/fontes/AlegreyaSans-Bold.ttf")


static func estilizar_combo_label(l: Label) -> void:
	if l == null:
		return
	l.add_theme_font_override("font", FONTE_TITULO)
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", EstiloForja.OURO_CLARO)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.10, 0.035, 0.0, 0.95))
	l.add_theme_color_override("font_shadow_color", Color(0.9, 0.4, 0.1, 0.35))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)


static func estilizar_xp_bar(b: ProgressBar) -> void:
	if b == null:
		return
	var fundo := EstiloForja.caixa(Color(0.06, 0.04, 0.035, 0.95), EstiloForja.BRONZE, 1, 3)
	var cheio := EstiloForja.caixa(Color(0.62, 0.40, 0.14, 1.0), Color(0.95, 0.74, 0.36), 1, 3)
	b.add_theme_stylebox_override("background", fundo)
	b.add_theme_stylebox_override("fill", cheio)
	b.add_theme_font_override("font", FONTE_TEXTO_BOLD)
	b.add_theme_color_override("font_color", EstiloForja.TEXTO)
	b.add_theme_font_size_override("font_size", 12)


static func estilizar_mission_list(v: Container) -> void:
	if v == null:
		return
	v.add_theme_constant_override("separation", 6)
	for filho in v.find_children("*", "Label", true, false):
		var l := filho as Label
		l.add_theme_font_override("font", FONTE_TEXTO)
		l.add_theme_color_override("font_color", EstiloForja.TEXTO)
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	for filho in v.find_children("*", "ProgressBar", true, false):
		estilizar_xp_bar(filho as ProgressBar)
	if v is PanelContainer:
		(v as PanelContainer).add_theme_stylebox_override("panel",
			EstiloForja.caixa(Color(0.08, 0.055, 0.045, 0.9), EstiloForja.BRONZE, 1, 5, 8, Color(0, 0, 0, 0.5), 10))


## Moldura do painel de missões (use como pai do mission_list no lobby).
static func painel_missoes() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",
		EstiloForja.caixa(Color(0.08, 0.055, 0.045, 0.88), EstiloForja.BRONZE, 1, 5, 10, Color(0, 0, 0, 0.55), 14))
	var m := MolduraForja.new()
	m.secundaria = true
	p.add_child(m)
	return p


static func estilizar_reward_popup(popup: Node) -> void:
	if popup == null:
		return
	for filho in popup.find_children("*", "PanelContainer", true, false):
		(filho as PanelContainer).add_theme_stylebox_override("panel",
			EstiloForja.caixa(Color(0.09, 0.06, 0.045, 0.96), EstiloForja.OURO, 2, 6, 16, Color(0, 0, 0, 0.65), 18))
	for filho in popup.find_children("*", "Panel", true, false):
		(filho as Panel).add_theme_stylebox_override("panel",
			EstiloForja.caixa(Color(0.09, 0.06, 0.045, 0.96), EstiloForja.OURO, 2, 6, 16, Color(0, 0, 0, 0.65), 18))
	for filho in popup.find_children("*", "Label", true, false):
		var l := filho as Label
		l.add_theme_font_override("font", FONTE_TITULO)
		l.add_theme_color_override("font_color", EstiloForja.OURO_CLARO)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.0, 0.9))
	for filho in popup.find_children("*", "RichTextLabel", true, false):
		var r := filho as RichTextLabel
		r.add_theme_font_override("normal_font", FONTE_TEXTO)
		r.add_theme_color_override("default_color", EstiloForja.TEXTO)
	for filho in popup.find_children("*", "Button", true, false):
		var b := filho as Button
		b.add_theme_stylebox_override("normal", EstiloForja.caixa(Color(0.40, 0.15, 0.05), Color(0.95, 0.62, 0.28), 2, 6, 8, Color(0.95, 0.35, 0.08, 0.25), 8))
		b.add_theme_stylebox_override("hover", EstiloForja.caixa(Color(0.55, 0.22, 0.07), Color(1.0, 0.76, 0.4), 2, 6, 14, Color(1, 0.43, 0.1, 0.4), 8))
		b.add_theme_stylebox_override("pressed", EstiloForja.caixa(Color(0.29, 0.10, 0.04), Color(0.95, 0.65, 0.3), 2, 6, 2, Color(0, 0, 0, 0.5), 8))
		b.add_theme_font_override("font", FONTE_TITULO)
		b.add_theme_color_override("font_color", Color(1, 0.91, 0.72))
