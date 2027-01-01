extends RefCounted
## Estilo do painel de Consumíveis via tema compartilhado do PR #21.
## Fundo alpha 0.3, borda dourada, fonte ≥ 16.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")

const IDLE_ALPHA := 1.0
const HOVER_ALPHA := 1.0
const HOLO_SHADER := "res://shaders/ar_holo_panel.gdshader"

const CYAN := ThemeKit.GOLD
const GOLD := ThemeKit.GOLD_BRIGHT
const TEXT := ThemeKit.TEXT
const MUTED := ThemeKit.TEXT_DIM
const GAIN := Color(0.38, 0.92, 0.52, 1.0)
const LOSS := Color(0.96, 0.38, 0.42, 1.0)
const PANEL_BG := ThemeKit.PANEL_BG

const RARITY_COLORS := {
	"comum": Color(0.72, 0.74, 0.78),
	"incomum": Color(0.32, 0.84, 0.48),
	"raro": Color(0.30, 0.66, 0.98),
	"epico": Color(0.74, 0.42, 0.98),
	"lendario": Color(0.98, 0.74, 0.24),
	"mitico": Color(0.91, 0.29, 0.40),
}

const RARITY_LABELS := {
	"comum": "Comum",
	"incomum": "Incomum",
	"raro": "Raro",
	"epico": "Épico",
	"lendario": "Lendário",
	"mitico": "Mítico",
}


static func rarity_key(raw: Variant) -> String:
	var r := str(raw).strip_edges().to_lower()
	r = r.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o")
	match r:
		"incomum", "uncommon":
			return "incomum"
		"raro", "rara", "rare":
			return "raro"
		"epico", "epica", "epic":
			return "epico"
		"lendario", "lendaria", "legendary":
			return "lendario"
		"mitico", "mitica", "mythic":
			return "mitico"
		_:
			return "comum"


static func rarity_color(rar: Variant) -> Color:
	return RARITY_COLORS.get(rarity_key(rar), RARITY_COLORS["comum"]) as Color


static func rarity_label(rar: Variant) -> String:
	return str(RARITY_LABELS.get(rarity_key(rar), "Comum"))


static func panel_box(alpha: float = ThemeKit.PANEL_ALPHA) -> StyleBoxFlat:
	return ThemeKit.panel_box(alpha)


static func inner_box(_alpha: float = ThemeKit.SLOT_ALPHA) -> StyleBoxFlat:
	return ThemeKit.slot_box(ThemeKit.GOLD, false)


static func style_button(btn: Button) -> void:
	ThemeKit.style_button(btn, false)


static func style_label(lbl: Label, size: int = 16, color: Color = TEXT) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", maxi(size, Scale.FONT_MIN))
	lbl.add_theme_color_override("font_color", color)


static func style_title(lbl: Label, size: int = 20, color: Color = GOLD) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", maxi(size, Scale.FONT_TITLE))
	lbl.add_theme_color_override("font_color", color)


static func apply_holo(target: Control, tint: Color, edge: Color, gold: Color) -> void:
	if target == null or not ResourceLoader.exists(HOLO_SHADER):
		return
	var mat := ShaderMaterial.new()
	mat.shader = load(HOLO_SHADER) as Shader
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("edge_color", edge)
	mat.set_shader_parameter("gold_accent", gold)
	mat.set_shader_parameter("corner_radius", 0.04)
	mat.set_shader_parameter("border_width", 0.008)
	target.material = mat
