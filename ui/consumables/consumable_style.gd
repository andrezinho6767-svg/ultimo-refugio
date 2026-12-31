extends RefCounted
## Paleta e StyleBoxes AR do Lobby para o painel de Consumíveis.
## Cópia local: não depende de ui/character nem de ui/lobby (PRs abertos).

const IDLE_ALPHA := 0.80
const HOVER_ALPHA := 1.0
const HOLO_SHADER := "res://shaders/ar_holo_panel.gdshader"

const CYAN := Color(0.46, 0.92, 0.98, 0.90)
const GOLD := Color(1.0, 0.90, 0.56, 1.0)
const TEXT := Color(0.92, 0.95, 1.0, 1.0)
const MUTED := Color(0.70, 0.80, 0.90, 1.0)
const GAIN := Color(0.38, 0.92, 0.52, 1.0)
const LOSS := Color(0.96, 0.38, 0.42, 1.0)
const PANEL_BG := Color(0.05, 0.08, 0.16, 0.80)

## Mesmas cores de raridade da Mochila (ItemData.RARITY_COLORS).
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


static func panel_box(alpha: float = 0.80) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.16, alpha)
	sb.border_color = CYAN
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.20, 0.70, 0.90, 0.28)
	sb.shadow_size = 10
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func inner_box(alpha: float = 0.72) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.18, alpha)
	sb.border_color = Color(0.46, 0.90, 0.98, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func style_button(btn: Button) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.08, 0.16, 0.26, 0.72)
	n.border_color = Color(0.46, 0.90, 0.98, 0.82)
	n.set_border_width_all(1)
	n.set_corner_radius_all(8)
	n.content_margin_left = 10
	n.content_margin_right = 10
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.16, 0.28, 0.40, 0.92)
	h.border_color = Color(1.0, 0.88, 0.46, 0.96)
	var d := n.duplicate() as StyleBoxFlat
	d.bg_color = Color(0.08, 0.10, 0.14, 0.45)
	d.border_color = Color(0.40, 0.46, 0.52, 0.50)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.66, 0.72))
	btn.add_theme_font_size_override("font_size", 16)
	btn.modulate = Color(1, 1, 1, IDLE_ALPHA)
	if not btn.mouse_entered.is_connected(_on_btn_hover.bind(btn, true)):
		btn.mouse_entered.connect(_on_btn_hover.bind(btn, true))
		btn.mouse_exited.connect(_on_btn_hover.bind(btn, false))
		btn.focus_entered.connect(_on_btn_hover.bind(btn, true))
		btn.focus_exited.connect(_on_btn_hover.bind(btn, false))


static func _on_btn_hover(btn: Button, on: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	btn.modulate = Color(1, 1, 1, HOVER_ALPHA if on else IDLE_ALPHA)


static func style_label(lbl: Label, size: int = 16, color: Color = TEXT) -> void:
	lbl.add_theme_font_size_override("font_size", maxi(size, 16))
	lbl.add_theme_color_override("font_color", color)


static func style_title(lbl: Label, size: int = 20, color: Color = GOLD) -> void:
	lbl.add_theme_font_size_override("font_size", maxi(size, 20))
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
