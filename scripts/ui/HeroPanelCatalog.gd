extends RefCounted
## Dados visuais e placeholders do painel Herói.
## Não lê nem grava sistemas: a ligação com save/equipamento entra depois.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")
const PAINEL_TEMA_PATH := "res://scripts/ui/PainelTema.gd"

const PANEL_ALPHA := 0.70
const SECTION_PERSONAGEM := "personagem"
const SECTION_HABILIDADES := "habilidades"
const SECTION_TRAJES := "trajes"

const SECTIONS: Array[Dictionary] = [
	{"id": SECTION_PERSONAGEM, "label": "Personagem"},
	{"id": SECTION_HABILIDADES, "label": "Habilidades"},
	{"id": SECTION_TRAJES, "label": "Trajes"},
]

const CLASSES: Array[Dictionary] = [
	{"id": "warrior", "nome": "Guerreiro", "papel": "Tanque", "arma": "Lança", "blurb": "Linha de frente. Muita vida e defesa, com lança e onda de choque."},
	{"id": "trojan", "nome": "Troiano", "papel": "Duelista", "arma": "Lâminas", "blurb": "Duelista agressivo. Lâminas duplas e corte em área curta."},
	{"id": "archer", "nome": "Arqueiro", "papel": "Atirador", "arma": "Arco", "blurb": "Longo alcance. Flechas múltiplas e crítico elevado."},
	{"id": "taoist", "nome": "Taoísta", "papel": "Conjurador", "arma": "Talismã", "blurb": "Conjurador. Talismãs, alcance médio e dano mágico."},
	{"id": "ninja", "nome": "Ninja", "papel": "Assassino", "arma": "Katana", "blurb": "Alta mobilidade. Katana, shuriken e golpes rápidos."},
	{"id": "monk", "nome": "Monge", "papel": "Guardião", "arma": "Bastão", "blurb": "Guardião. Bastão, chi e defesa crescente."},
]

const LEFT_SLOTS: Array[String] = ["capacete", "armadura", "cinto", "luvas", "botas"]
const RIGHT_SLOTS: Array[String] = ["arma", "secundaria", "colar", "anel", "pulseira"]
const BOTTOM_SLOTS: Array[String] = ["asas", "montaria", "reliquia", "mascote", "acessorio"]

const SLOT_LABELS := {
	"capacete": "Capacete",
	"armadura": "Armadura",
	"cinto": "Cinto",
	"luvas": "Luvas",
	"botas": "Botas",
	"arma": "Arma",
	"secundaria": "Secundária",
	"colar": "Colar",
	"anel": "Anel",
	"pulseira": "Pulseira",
	"asas": "Asas",
	"montaria": "Montaria",
	"reliquia": "Relíquia",
	"mascote": "Mascote",
	"acessorio": "Acessório",
}

const POSES: Array[Dictionary] = [
	{"id": "auto", "label": "Auto"},
	{"id": "parado", "label": "Parado"},
	{"id": "andar", "label": "Andar"},
	{"id": "atacar", "label": "Atacar"},
	{"id": "habilidade", "label": "Habilidade"},
]

const STAT_GROUPS: Array[Dictionary] = [
	{
		"id": "sobrevivencia",
		"titulo": "Sobrevivência",
		"linhas": [
			{"id": "hp_max", "nome": "HP máximo", "dica": "Vida máxima do herói"},
			{"id": "defesa", "nome": "Defesa", "dica": "Reduz o dano recebido"},
			{"id": "reducao", "nome": "Redução extra", "dica": "Redução percentual adicional"},
			{"id": "regen", "nome": "Regeneração", "dica": "HP recuperado por segundo"},
			{"id": "roubo", "nome": "Roubo de vida", "dica": "Parte do dano convertida em vida"},
		],
	},
	{
		"id": "ofensivo",
		"titulo": "Ofensivo",
		"linhas": [
			{"id": "ataque", "nome": "Ataque", "dica": "Ataque base"},
			{"id": "dano_golpe", "nome": "Dano por golpe", "dica": "Dano médio de um golpe"},
			{"id": "crit_chance", "nome": "Chance crítica", "dica": "Chance de golpe crítico"},
			{"id": "crit_dano", "nome": "Dano crítico", "dica": "Multiplicador do crítico"},
			{"id": "aps", "nome": "Ataques por segundo", "dica": "Cadência de ataque"},
			{"id": "projeteis", "nome": "Projéteis", "dica": "Projéteis por ataque"},
			{"id": "atravessa", "nome": "Atravessa", "dica": "Alvos atravessados"},
			{"id": "dps", "nome": "Dano por segundo", "dica": "DPS estimado"},
		],
	},
	{
		"id": "mobilidade",
		"titulo": "Mobilidade",
		"linhas": [
			{"id": "velocidade", "nome": "Velocidade", "dica": "Velocidade de movimento"},
			{"id": "coleta", "nome": "Coleta de essência", "dica": "Raio de coleta"},
		],
	},
	{
		"id": "progresso",
		"titulo": "Progresso",
		"linhas": [
			{"id": "nivel", "nome": "Nível", "dica": "Nível atual do herói"},
			{"id": "vida", "nome": "Vida", "dica": "Vida atual e máxima"},
			{"id": "mana", "nome": "Mana", "dica": "Energia atual e máxima"},
			{"id": "xp", "nome": "XP", "dica": "Experiência atual"},
		],
	},
]


static func class_ids() -> Array[String]:
	var ids: Array[String] = []
	for row in CLASSES:
		ids.append(str(row.get("id", "")))
	return ids


static func class_by_id(class_id: String) -> Dictionary:
	var key := class_id.strip_edges().to_lower()
	for row in CLASSES:
		if str(row.get("id", "")) == key:
			return row
	return CLASSES[0]


static func slot_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.append_array(LEFT_SLOTS)
	ids.append_array(RIGHT_SLOTS)
	ids.append_array(BOTTOM_SLOTS)
	return ids


static func slot_label(slot_id: String) -> String:
	return str(SLOT_LABELS.get(slot_id, slot_id.capitalize()))


static func placeholder_sheet() -> Dictionary:
	return {
		"poder": "45.474.705",
		"poder_dica": "Poder de Batalha",
		"stats": {
			"hp_max": "2.973.154",
			"defesa": "7.688",
			"reducao": "60%",
			"regen": "44,4 /s",
			"roubo": "0%",
			"ataque": "311.394",
			"dano_golpe": "1.899.503",
			"crit_chance": "55%",
			"crit_dano": "310%",
			"aps": "4,6",
			"projeteis": "7",
			"atravessa": "5",
			"dps": "199.371.133",
			"velocidade": "2.146",
			"coleta": "128",
			"nivel": "26",
			"vida": "2.973.154 / 2.973.154",
			"mana": "110 / 110",
			"xp": "0",
		},
	}


static func sheet_do_lobby(host: Node) -> Dictionary:
	## Lê as mesmas fontes que a antiga barra inferior do lobby.
	var sheet := placeholder_sheet()
	if host == null:
		return sheet
	var sm := host.get_node_or_null("/root/SaveManager")
	var sd: Dictionary = {}
	if sm != null and sm.get("save_data") is Dictionary:
		sd = sm.get("save_data")
	var stats: Dictionary = sd.get("estatisticas", {}) if sd.get("estatisticas", {}) is Dictionary else {}
	var nivel := int(sd.get("nivel", sd.get("level", 1)))
	var vida_max := float(stats.get("vida_max", sd.get("vida_max", 100)))
	var vida := float(stats.get("vida", sd.get("vida", vida_max)))
	if vida_max <= 0.0:
		vida_max = 100.0
		vida = 100.0
	var mana_max := 110.0
	var mana := 110.0
	var hab := host.get_node_or_null("/root/HabilidadesManager")
	if hab != null and hab.has_method("get_energia"):
		mana = float(hab.call("get_energia"))
		if hab.get("energia_max") != null:
			mana_max = float(hab.get("energia_max"))
	var xp := float(sd.get("xp_prog", sd.get("xp", 0)))
	var valores: Dictionary = sheet.get("stats", {})
	valores["nivel"] = str(nivel)
	valores["vida"] = "%d / %d" % [int(vida), int(vida_max)]
	valores["hp_max"] = str(int(vida_max))
	valores["mana"] = "%d / %d" % [int(mana), int(mana_max)]
	valores["xp"] = str(int(xp))
	sheet["stats"] = valores
	return sheet


static func placeholder_equipment() -> Dictionary:
	var slots := {}
	for slot_id in slot_ids():
		slots[slot_id] = {
			"nome": slot_label(slot_id),
			"nivel": 20,
			"vazio": false,
			"raridade": "lendario",
		}
	return slots


static func portrait_texture(class_id: String) -> Texture2D:
	var key := class_id.strip_edges().to_lower()
	for root in ["res://ui/icons/classes", "res://assets/icons/classes"]:
		for ext in [".png", ".webp"]:
			var tex := _load_tex("%s/retrato-%s%s" % [root, key, ext])
			if tex != null:
				return tex
	return Icons.texture_for_class(key)


static func slot_texture(slot_id: String, class_id: String = "warrior") -> Texture2D:
	var names: PackedStringArray = []
	if slot_id == "arma":
		var cls := class_id.strip_edges().to_lower()
		names.append("arma-%s-n0" % cls)
		names.append("arma-%s-n1" % cls)
		names.append("arma-%s-n3" % cls)
		names.append("arma-warrior-n1")
		names.append("arma-warrior-n3")
	else:
		names.append("%s-x-n0" % slot_id)
		names.append("%s-x-n3" % slot_id)
		names.append("%s-x-3" % slot_id)
	for root in ["res://ui/icons/i", "res://assets/icons/i"]:
		for nome in names:
			for ext in [".webp", ".png"]:
				var tex := _load_tex("%s/%s%s" % [root, nome, ext])
				if tex != null:
					return tex
	return null


static func _load_tex(path: String) -> Texture2D:
	if path == "" or not FileAccess.file_exists(path):
		return null
	if ResourceLoader.exists(path):
		var loaded: Variant = load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	var img := Image.new()
	if img.load(path) == OK:
		return ImageTexture.create_from_image(img)
	return null


static func shared_theme() -> Theme:
	var painel: Variant = _painel_tema()
	if painel != null and painel.has_method("shared_theme"):
		return painel.call("shared_theme") as Theme
	if ThemeKit != null:
		return ThemeKit.shared_theme()
	return Theme.new()


static func scene_dim() -> Color:
	var painel: Variant = _painel_tema()
	if painel != null:
		var dim: Variant = painel.get("SCENE_DIM")
		if dim is Color:
			return dim as Color
	if ThemeKit != null:
		return ThemeKit.SCENE_DIM
	return Color(0.04, 0.05, 0.08, 0.16)


static func panel_box(alpha: float = PANEL_ALPHA) -> StyleBoxFlat:
	var painel: Variant = _painel_tema()
	if painel != null and painel.has_method("panel_box"):
		return painel.call("panel_box", alpha) as StyleBoxFlat
	if ThemeKit != null:
		return ThemeKit.panel_box(alpha)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.12, alpha)
	sb.border_color = Color(0.86, 0.72, 0.36, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func _painel_tema() -> Variant:
	if ResourceLoader.exists(PAINEL_TEMA_PATH):
		return load(PAINEL_TEMA_PATH)
	return null


static func inner_box(alpha: float = 0.42) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.11, alpha)
	sb.border_color = Color(0.86, 0.72, 0.36, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func selected_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.16, 0.10, 0.62)
	sb.border_color = Color(1.0, 0.90, 0.55, 0.98)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func slot_box(selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, 0.55)
	sb.border_color = Color(1.0, 0.90, 0.55, 0.98) if selected else Color(0.86, 0.72, 0.36, 0.80)
	sb.set_border_width_all(3 if selected else 2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func style_label(lbl: Label, size: int, color: Color = Color(0.96, 0.93, 0.84, 1.0)) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)


static func style_button(btn: Button, selected: bool = false) -> void:
	if btn == null:
		return
	var painel: Variant = _painel_tema()
	if painel != null and painel.has_method("style_button"):
		painel.call("style_button", btn, selected)
		return
	if ThemeKit != null:
		ThemeKit.style_button(btn, selected)
		return
	btn.add_theme_font_size_override("font_size", 14)
