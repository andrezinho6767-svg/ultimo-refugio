extends RefCounted
## Catálogo das 15 abas do lobby (mapa v99) e leitura de save/data.

const TABS: Array[Dictionary] = [
	{"id": "jogar", "label": "Jogar", "glyph": "⚔", "tip": "Iniciar a partida atual", "accent": Color(0.98, 0.84, 0.42), "gold": Color(0.52, 0.94, 0.98)},
	{"id": "heroi", "label": "Herói", "glyph": "♛", "tip": "Atributos, classe e equipamento", "accent": Color(0.56, 0.92, 0.98), "gold": Color(0.98, 0.84, 0.42)},
	{"id": "loja", "label": "Loja", "glyph": "⚖", "tip": "Mercador do Refúgio", "accent": Color(0.96, 0.82, 0.40), "gold": Color(0.54, 0.92, 0.98)},
	{"id": "loteria", "label": "Loteria", "glyph": "◇", "tip": "Caixas com cristais", "accent": Color(0.86, 0.62, 1.00), "gold": Color(1.00, 0.86, 0.44)},
	{"id": "set", "label": "Set", "glyph": "❖", "tip": "Árvore da Linhagem e sets", "accent": Color(1.00, 0.70, 0.38), "gold": Color(0.98, 0.84, 0.42)},
	{"id": "mochila", "label": "Mochila", "glyph": "▣", "tip": "Abrir a Mochila", "accent": Color(0.56, 0.92, 0.98), "gold": Color(0.98, 0.84, 0.42)},
	{"id": "moedas", "label": "Moedas", "glyph": "◉", "tip": "Saldos de ouro, jade e cristais", "accent": Color(1.00, 0.88, 0.42), "gold": Color(0.48, 0.98, 0.94)},
	{"id": "habilidades", "label": "Habilidades", "glyph": "✧", "tip": "4 slots, níveis e skill points", "accent": Color(0.58, 0.86, 1.00), "gold": Color(0.98, 0.84, 0.42)},
	{"id": "trajes", "label": "Trajes", "glyph": "♜", "tip": "Trajes e bônus visuais", "accent": Color(0.74, 0.56, 0.98), "gold": Color(1.00, 0.86, 0.44)},
	{"id": "ferreiro", "label": "Ferreiro", "glyph": "⚒", "tip": "Forja do Ferreiro", "accent": Color(1.00, 0.66, 0.26), "gold": Color(1.00, 0.88, 0.46)},
	{"id": "forja_espiritual", "label": "Forja Espiritual", "glyph": "◈", "tip": "Infusões espirituais", "accent": Color(0.46, 0.96, 0.98), "gold": Color(0.76, 0.46, 1.00)},
	{"id": "cronicas", "label": "Crônicas", "glyph": "☰", "tip": "Crônicas da Cidadela", "accent": Color(0.86, 0.90, 0.98), "gold": Color(0.98, 0.84, 0.42)},
	{"id": "missoes", "label": "Missões", "glyph": "☑", "tip": "Diárias, história e semanais", "accent": Color(0.98, 0.84, 0.42), "gold": Color(0.52, 0.94, 0.96)},
	{"id": "ranking", "label": "Ranking", "glyph": "★", "tip": "Ranking de Poder, Torre e set", "accent": Color(1.00, 0.78, 0.36), "gold": Color(0.52, 0.94, 0.98)},
	{"id": "contas", "label": "Contas", "glyph": "☺", "tip": "Conta e slots de save", "accent": Color(0.76, 0.86, 0.96), "gold": Color(0.98, 0.84, 0.42)},
]

const CLASS_PT := {
	"warrior": "Guerreiro",
	"trojan": "Troiano",
	"archer": "Arqueiro",
	"taoist": "Taoísta",
	"ninja": "Ninja",
	"monk": "Monge",
}

const SCENE_BAG := "res://scenes/ui/Bag.tscn"
const SCENE_FORGE := "res://scenes/forge/Forge.tscn"
const SCENE_SHOP := "res://scenes/ui/Shop.tscn"
const SCENE_TALENTS := "res://scenes/ui/Talents.tscn"
const SCENE_EQUIP := "res://scenes/ui/Equipment.tscn"
const SCENE_HERO := "res://scenes/ui/CharacterEquipment.tscn"
const SCENE_DAILY := "res://scenes/ui/Daily.tscn"
const SCENE_COMBAT := "res://scenes/combat/Combat.tscn"
const SCENE_MODES := "res://scenes/ui/ModeSelect.tscn"
const SCENE_STAGES := "res://scenes/ui/StageSelect.tscn"
const LOBBY := "res://scenes/lobby/Lobby.tscn"


static func tab_by_id(id: String) -> Dictionary:
	for t in TABS:
		if String(t["id"]) == id:
			return t
	return {}


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func save_data(host: Node) -> Dictionary:
	var sm := host.get_node_or_null("/root/SaveManager")
	if sm == null:
		return {}
	# Espelha o saldo do EconomyManager nos campos legados lidos pelas abas.
	var eco := host.get_node_or_null("/root/EconomyManager")
	if eco != null and eco.has_method("persist_to_save"):
		eco.persist_to_save(false)
	var sd: Variant = sm.get("save_data")
	return sd if sd is Dictionary else {}


static func class_key(sd: Dictionary) -> String:
	return String(sd.get("classe", "warrior")).to_lower()


static func class_name_pt(sd: Dictionary) -> String:
	var key := class_key(sd)
	return String(CLASS_PT.get(key, key.capitalize()))


static func fmt_int(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		if c > 0 and c % 3 == 0:
			out = "." + out
		out = s[i] + out
		c += 1
	return ("-" if n < 0 else "") + out
