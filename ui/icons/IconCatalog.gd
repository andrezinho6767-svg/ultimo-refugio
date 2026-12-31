class_name IconCatalog
extends RefCounted
## Catálogo de ícones da UI. Não altera sistemas: só resolve texturas.
##
## Pastas (confirmadas no pacote de arte do jogo):
## - i/: ícones de equipamento (arma, armadura, anel, ...)
## - r/: ícones de recursos (pedras, gemas, materiais, modos) — não são molduras de raridade
## - classes/: retrato/ícone de classe
##
## Procura primeiro res://assets/icons/ e, se faltar, res://ui/icons/.
## Se o arquivo não existir, devolve null e a UI mantém o placeholder.

const ROOTS: PackedStringArray = ["res://assets/icons", "res://ui/icons"]
const EXTENSIONS: PackedStringArray = [".webp", ".png"]

const RARITY_TIERS := {
	"comum": ["n0", "n1", "1", "2"],
	"incomum": ["n1", "2", "n2", "1"],
	"raro": ["n2", "3", "n3", "2"],
	"epico": ["n3", "4", "Solar", "3"],
	"lendario": ["5", "Supremo", "4", "Solar"],
	"mitico": ["Abissal", "Eterno", "Supremo", "5"],
	"elite": ["n2", "3", "4"],
	"super": ["n3", "4", "Solar"],
	"refinado": ["4", "Solar", "5"],
	"unico": ["5", "Supremo", "Abissal"],
	"divino": ["Eterno", "Abissal", "Supremo"],
}

const SLOT_PREFIX := {
	"arma": "arma",
	"secundaria": "secundaria",
	"capacete": "capacete",
	"elmo": "capacete",
	"armadura": "armadura",
	"botas": "botas",
	"anel": "anel",
	"colar": "colar",
	"pulseira": "pulseira",
	"cinto": "cinto",
	"luvas": "luvas",
	"asas": "asas",
	"montaria": "montaria",
	"reliquia": "reliquia",
	"mascote": "mascote",
	"acessorio": "acessorio",
	"orbe": "orbe",
	"totem": "totem",
	"tomo": "tomo",
}

const MATERIAL_FILES := {
	"pedra": "pedra1",
	"pedra_1": "pedra1",
	"pedra_2": "pedra2",
	"pedra_3": "pedra3",
	"pedra_4": "pedra4",
	"pedra_5": "pedra5",
	"pedra_6": "pedra6",
	"pedra_7": "pedra7",
	"pedra_8": "pedra8",
	"pedra_9": "pedra9",
	"pedra_10": "pedra10",
	"pedra_11": "pedra11",
	"pedra_12": "pedra12",
	"frag": "frag",
	"perola": "perola",
	"broca": "broca",
	"selo": "selo",
	"essencia": "essencia",
	"jade": "jade",
	"ouro": "ouro",
	"cristais": "cristais",
	"pb": "pb",
	"bencao": "bencao",
	"qualidade": "qualidade",
	"compose": "compose",
	"estrelas": "estrelas",
	"aprimorar": "aprimorar",
	"torre": "modo_torre",
	"modo_torre": "modo_torre",
	"ascensao": "modo_ascensao",
	"modo_ascensao": "modo_ascensao",
	"arena": "modo_arena",
	"modo_arena": "modo_arena",
	"titan": "modo_titan",
	"modo_titan": "modo_titan",
	"campanha": "modo_campanha",
	"modo_campanha": "modo_campanha",
	"sobrevivencia": "modo_sobrevivencia",
	"chefes": "modo_chefe",
	"espiritual": "modo_espiritual",
	"sword_iron": "sword_iron",
	"shield_elven": "shield_elven",
	"armor_paladin": "armor_paladin",
	"spirit_essence": "spirit_essence",
	"potion_hp": "potion_hp",
	"potion_mp": "potion_mp",
	"pocao_vida": "pocao_vida",
	"pocao_mana": "pocao_mana",
}

static var _tex_cache: Dictionary = {}
static var _miss_logged: Dictionary = {}
static var _dir_cache: Dictionary = {}


static func texture_for_item(item: ItemData, class_hint: String = "") -> Texture2D:
	var path := path_for_item(item, class_hint)
	if path == "":
		return null
	return load_texture(path)


static func path_for_item(item: ItemData, class_hint: String = "") -> String:
	if item == null:
		return ""
	if item.categoria == ItemData.CATEGORIA_GEMA or item.gem_id != "":
		return path_for_gem(item.gem_id if item.gem_id != "" else item.mat_id)
	if item.categoria == ItemData.CATEGORIA_MATERIAL or item.mat_id.begins_with("pedra") or MATERIAL_FILES.has(item.mat_id):
		var mat_path := path_for_material(item.mat_id)
		if mat_path != "":
			return mat_path
	if item.is_equipment():
		return path_for_equipment(item, class_hint)
	if item.categoria == ItemData.CATEGORIA_CONSUMIVEL:
		return path_for_consumable(item)
	return ""


static func path_for_equipment(item: ItemData, class_hint: String = "") -> String:
	if item == null:
		return ""
	var slot := item.slot if item.slot != "" else item.tipo
	var prefix := str(SLOT_PREFIX.get(slot, slot))
	if prefix == "":
		_debug_miss("equipamento sem slot: %s" % item.nome)
		return ""
	var tiers: Array = RARITY_TIERS.get(_rarity_bucket(item.raridade), RARITY_TIERS["comum"])
	var names: PackedStringArray = []
	if prefix == "arma":
		var cls := _class_for_item(item, class_hint)
		for tier in tiers:
			names.append("arma-%s-%s" % [cls, str(tier)])
		for tier in tiers:
			names.append("arma-warrior-%s" % str(tier))
	else:
		for tier in tiers:
			names.append("%s-x-%s" % [prefix, str(tier)])
	var found := _first_existing("i", names)
	if found == "":
		found = _first_with_prefix("i", prefix + "-")
	if found == "":
		_debug_miss("item %s (%s/%s)" % [item.nome, slot, item.raridade])
	return found


static func path_for_material(mat_id: String) -> String:
	var key := mat_id.strip_edges().to_lower()
	if key == "":
		return ""
	var file := str(MATERIAL_FILES.get(key, key))
	var path := _first_existing("r", [file, key, "pedras" if key.begins_with("pedra") else ""])
	if path == "":
		_debug_miss("material %s" % mat_id)
	return path


static func path_for_gem(gem_id: String, level: int = 0) -> String:
	var gid := gem_id.strip_edges().to_lower()
	if gid == "":
		return ""
	var lv := clampi(level, 0, 2)
	var path := _first_existing("r", [
		"gema-%s-%d" % [gid, lv],
		"gema-%s-0" % gid,
		"gema-%s-1" % gid,
		"gema-%s-2" % gid,
		"gemas",
	])
	if path == "":
		_debug_miss("gema %s" % gem_id)
	return path


static func path_for_consumable(item: ItemData) -> String:
	if item == null:
		return ""
	var nome := item.nome.to_lower()
	var efeito := item.efeito.to_lower()
	var candidates: PackedStringArray = []
	if efeito == "cura" or "vida" in nome or "poção" in nome or "pocao" in nome:
		candidates.append_array(["pocao_vida", "potion_hp", "consumivel_vida"])
	if "mana" in nome or efeito == "mana" or efeito == "energia":
		candidates.append_array(["pocao_mana", "potion_mp", "energia"])
	if "elixir" in nome or efeito.begins_with("atk"):
		candidates.append_array(["elixir", "aprimorar"])
	if item.mat_id != "":
		candidates.append(item.mat_id)
	var path := _first_existing("r", candidates)
	if path == "":
		path = _first_existing("i", candidates)
	if path == "":
		_debug_miss("consumivel %s" % item.nome)
	return path


static func path_for_class(class_key: String) -> String:
	var key := class_key.strip_edges().to_lower()
	if key == "":
		return ""
	var path := _first_existing("classes", [key, "classe-%s" % key, "class-%s" % key])
	if path == "":
		# Sem pasta classes/: usa a arma da classe como ícone.
		path = _first_existing("i", [
			"arma-%s-n3" % key,
			"arma-%s-n2" % key,
			"arma-%s-Supremo" % key,
			"arma-%s-4" % key,
		])
	if path == "":
		_debug_miss("classe %s" % class_key)
	return path


static func path_for_stone_level(level: int) -> String:
	var lv := clampi(level, 1, 12)
	return path_for_material("pedra" if lv <= 1 else "pedra_%d" % lv)


static func texture_for_class(class_key: String) -> Texture2D:
	var path := path_for_class(class_key)
	return load_texture(path) if path != "" else null


static func texture_for_material(mat_id: String) -> Texture2D:
	var path := path_for_material(mat_id)
	return load_texture(path) if path != "" else null


static func texture_for_mode(mode_id: String) -> Texture2D:
	var key := mode_id.strip_edges().to_lower()
	if key == "":
		return null
	var mapped := str(MATERIAL_FILES.get(key, "modo_%s" % key))
	return texture_for_material(mapped)


static func texture_for_combat(icon_id: String) -> Texture2D:
	return texture_for_material(icon_id)


static func texture_for_gem(gem_id: String, level: int = 0) -> Texture2D:
	var path := path_for_gem(gem_id, level)
	return load_texture(path) if path != "" else null


static func texture_for_stone_level(level: int) -> Texture2D:
	var path := path_for_stone_level(level)
	return load_texture(path) if path != "" else null


static func load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var loaded: Variant = load(path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
	if tex == null and FileAccess.file_exists(path):
		var img := Image.new()
		var err := img.load(path)
		if err == OK:
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		_debug_miss("falha ao carregar %s" % path)
		return null
	_tex_cache[path] = tex
	return tex


static func has_real_texture(path: String) -> bool:
	return path != "" and load_texture(path) != null


static func _rarity_bucket(rar: String) -> String:
	var raw := rar.strip_edges().to_lower()
	raw = raw.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o")
	if RARITY_TIERS.has(raw):
		return raw
	return ItemData.rarity_key_of(rar)


static func _class_for_item(item: ItemData, class_hint: String) -> String:
	if class_hint.strip_edges() != "":
		return class_hint.strip_edges().to_lower()
	var nome := item.nome.to_lower()
	if "arco" in nome:
		return "archer"
	if "lamina" in nome or "lâmina" in nome:
		return "trojan"
	if "katana" in nome or "ninja" in nome:
		return "ninja"
	if "cajado" in nome or "talisma" in nome or "talismã" in nome:
		return "taoist"
	if "lanca" in nome or "lança" in nome or "espada" in nome:
		return "warrior"
	return "warrior"


static func _first_existing(folder: String, names: Array) -> String:
	for raw_name in names:
		var stem := str(raw_name).strip_edges()
		if stem == "":
			continue
		for root in ROOTS:
			for ext in EXTENSIONS:
				var path := "%s/%s/%s%s" % [root, folder, stem, ext]
				if _path_exists(path):
					return path
	return ""


static func _first_with_prefix(folder: String, prefix: String) -> String:
	for root in ROOTS:
		var dir_path := "%s/%s" % [root, folder]
		var files := _list_dir(dir_path)
		for fname in files:
			if str(fname).begins_with(prefix):
				var path := "%s/%s" % [dir_path, fname]
				if _path_exists(path):
					return path
	return ""


static func _list_dir(dir_path: String) -> PackedStringArray:
	if _dir_cache.has(dir_path):
		return _dir_cache[dir_path]
	var out: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and not fname.ends_with(".import") and not fname.ends_with(".uid"):
				out.append(fname)
			fname = dir.get_next()
		dir.list_dir_end()
	_dir_cache[dir_path] = out
	return out


static func _path_exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


static func _debug_miss(msg: String) -> void:
	if not OS.is_debug_build():
		return
	if _miss_logged.has(msg):
		return
	_miss_logged[msg] = true
	print("[IconCatalog] fallback: %s" % msg)
