class_name ForjaIcons
extends RefCounted
## Ícones só de leitura para o Painel Forja. Não altera o catálogo compartilhado.

const ROOTS: PackedStringArray = ["res://ui/icons/r", "res://assets/icons/r"]

const FILES := {
	"aprimorar": "aprimorar",
	"gemas": "gemas",
	"bencao": "bencao",
	"qualidade": "qualidade",
	"refino": "refino",
	"ouro": "ouro",
	"jade": "jade",
	"frag": "frag",
	"selo": "selo",
	"perola": "perola",
	"broca": "broca",
	"essencia": "essencia",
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
	"dragao": "gema-dragao-0",
	"fenix": "gema-fenix-0",
	"tartaruga": "gema-tartaruga-0",
	"furia": "gema-furia-0",
}

static var _cache: Dictionary = {}


static func texture(id: String) -> Texture2D:
	var key := id.strip_edges()
	if key == "":
		return null
	if _cache.has(key):
		return _cache[key] as Texture2D
	var file := str(FILES.get(key, key))
	for root in ROOTS:
		for ext in [".webp", ".png"]:
			var path := "%s/%s%s" % [root, file, ext]
			if ResourceLoader.exists(path):
				var loaded: Variant = load(path)
				if loaded is Texture2D:
					_cache[key] = loaded
					return loaded as Texture2D
	_cache[key] = null
	return null


static func gem_texture(gem_id: String, grade: int = 0) -> Texture2D:
	var g := clampi(grade, 0, 2)
	return texture("gema-%s-%d" % [gem_id, g])


static func stone_texture(level: int) -> Texture2D:
	var lv := clampi(level, 1, 12)
	return texture("pedra_%d" % lv)
