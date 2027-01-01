extends RefCounted
## Paletas e estilo de transmogrificação por classe.
## Referência: descrições do dono. Sem fotos neste bloco.

const Icons := preload("res://ui/icons/IconCatalog.gd")
const Glyphs := preload("res://ui/icons/glyph_icons.gd")

const STYLES := {
	"warrior": {
		"nome": "Guerreiro",
		"titulo": "Armadura do Leão Escarlate",
		"descricao": "Armadura pesada vermelha e dourada com leões, capa longa vermelha e espada grande ornamentada.",
		"primaria": Color(0.72, 0.16, 0.14),
		"secundaria": Color(0.86, 0.68, 0.28),
		"acento": Color(0.96, 0.82, 0.42),
		"moldura": Color(0.92, 0.28, 0.18),
		"tint": Color(1.08, 0.78, 0.72),
	},
	"archer": {
		"nome": "Arqueiro",
		"titulo": "Couro da Floresta Élfica",
		"descricao": "Armadura de couro verde com folhas e ouro, arco recurvo e aljava nas costas, estilo élfico e florestal.",
		"primaria": Color(0.22, 0.48, 0.28),
		"secundaria": Color(0.78, 0.66, 0.28),
		"acento": Color(0.62, 0.86, 0.42),
		"moldura": Color(0.38, 0.72, 0.36),
		"tint": Color(0.78, 1.05, 0.74),
	},
	"ninja": {
		"nome": "Ninja",
		"titulo": "Sombra do Dragão Noturno",
		"descricao": "Vestimenta preta e azul escura com capuz e máscara, katana nas costas e armadura leve com detalhes de dragão.",
		"primaria": Color(0.08, 0.10, 0.18),
		"secundaria": Color(0.16, 0.28, 0.52),
		"acento": Color(0.42, 0.62, 0.92),
		"moldura": Color(0.28, 0.42, 0.78),
		"tint": Color(0.72, 0.80, 1.08),
	},
	"trojan": {
		"nome": "Troiano",
		"titulo": "Couraça do Cavalo de Guerra",
		"descricao": "Armadura pesada preta e azul com chifres no capacete, duas espadas e tabardo azul com emblema de cavalo.",
		"primaria": Color(0.10, 0.12, 0.18),
		"secundaria": Color(0.18, 0.34, 0.62),
		"acento": Color(0.72, 0.78, 0.88),
		"moldura": Color(0.32, 0.48, 0.82),
		"tint": Color(0.78, 0.86, 1.12),
	},
	"taoist": {
		"nome": "Taoísta",
		"titulo": "Manto de Jade e Selo",
		"descricao": "Vestes de jade e ouro, talismãs e brilho espiritual. Mantém a paleta da classe já presente nos ícones.",
		"primaria": Color(0.16, 0.42, 0.40),
		"secundaria": Color(0.82, 0.72, 0.36),
		"acento": Color(0.56, 0.90, 0.86),
		"moldura": Color(0.42, 0.78, 0.72),
		"tint": Color(0.78, 1.02, 0.98),
	},
	"monk": {
		"nome": "Monge",
		"titulo": "Hábitos do Sino Dourado",
		"descricao": "Vestes claras com ouro e faixas, coerentes com a classe extra do painel de habilidades.",
		"primaria": Color(0.72, 0.62, 0.32),
		"secundaria": Color(0.92, 0.86, 0.62),
		"acento": Color(0.98, 0.90, 0.55),
		"moldura": Color(0.86, 0.72, 0.32),
		"tint": Color(1.06, 0.98, 0.78),
	},
}

static var preview_class: String = ""


static func ids() -> PackedStringArray:
	return PackedStringArray(["warrior", "trojan", "archer", "taoist", "ninja"])


static func style_of(class_id: String) -> Dictionary:
	var key := class_id.to_lower()
	if STYLES.has(key):
		return STYLES[key]
	return STYLES["warrior"]


static func tint_of(class_id: String) -> Color:
	return style_of(class_id).get("tint", Color.WHITE)


static func frame_of(class_id: String) -> Color:
	return style_of(class_id).get("moldura", Color(0.86, 0.72, 0.36))


static func icon_of(class_id: String) -> Texture2D:
	var portrait := portrait_of(class_id)
	if portrait != null:
		return portrait
	var tex := Icons.texture_for_class(class_id)
	if tex != null:
		return tex
	return Glyphs.body_portrait(class_id)


static func portrait_of(class_id: String) -> Texture2D:
	var key := class_id.to_lower()
	for root in ["res://assets/icons/classes", "res://ui/icons/classes"]:
		for ext in [".png", ".webp"]:
			var path := "%s/retrato-%s%s" % [root, key, ext]
			if ResourceLoader.exists(path):
				return load(path) as Texture2D
	return Glyphs.body_portrait(class_id)


static func current_class(host: Node) -> String:
	if preview_class != "":
		return preview_class
	if host != null:
		var bridge := host.get_node_or_null("/root/VisualThemeBoot/TransmogBridge")
		if bridge == null:
			var boot: Node = load("res://ui/theme/visual_theme_boot.gd").boot_atual(host.get_tree())
			if boot != null and boot.is_inside_tree():
				bridge = boot.get_node_or_null("TransmogBridge")
		if bridge != null and str(bridge.get("classe")) != "":
			return str(bridge.get("classe")).to_lower()
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save != null:
		var sd: Variant = save.get("save_data")
		if sd is Dictionary:
			var bloco: Variant = (sd as Dictionary).get("transmog_estilo", {})
			if bloco is Dictionary:
				var saved := str((bloco as Dictionary).get("classe", "")).strip_edges().to_lower()
				if saved != "":
					return saved
			return str((sd as Dictionary).get("classe", "warrior")).to_lower()
	return "warrior"
