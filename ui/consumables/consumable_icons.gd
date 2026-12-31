extends RefCounted
## Adaptador de ícones do painel de Consumíveis.
## Ordem: IconCatalog (quando existir) → assets/icons/ (canônica) → ui/icons/ → placeholder 64x64.
## Não cria assets e não altera IconCatalog nem ui/icons/.

const CATALOG_PATHS: PackedStringArray = [
	"res://ui/icons/IconCatalog.gd",
	"res://IconCatalog.gd",
	"res://scripts/ui/IconCatalog.gd",
	"res://scripts/inventory/IconCatalog.gd",
	"res://ui/IconCatalog.gd",
]

const ICON_ROOTS: PackedStringArray = ["res://assets/icons", "res://ui/icons"]
const PLACEHOLDER_SIZE := 64

static var _catalog: Object = null
static var _catalog_checked: bool = false
static var last_source: String = "placeholder"
static var _placeholder_cache: Dictionary = {}


static func catalog_available() -> bool:
	_ensure_catalog()
	return _catalog != null


static func resolve(entry: Dictionary) -> Dictionary:
	## Retorna {texture, source, path, glyph, fill, size}
	var glyph := glyph_for(entry)
	var fill := fill_for(entry)
	var catalog_hit := _from_catalog(entry)
	if catalog_hit.get("texture", null) is Texture2D:
		last_source = "catalog"
		return {
			"texture": catalog_hit["texture"],
			"source": "catalog",
			"path": str(catalog_hit.get("path", "")),
			"glyph": glyph,
			"fill": fill,
			"size": PLACEHOLDER_SIZE,
		}
	var path := _find_asset_path(entry)
	if path != "":
		var loaded := _load_tex(path)
		if loaded != null:
			last_source = "asset"
			return {"texture": loaded, "source": "asset", "path": path, "glyph": glyph, "fill": fill, "size": PLACEHOLDER_SIZE}
	last_source = "placeholder"
	return {
		"texture": placeholder_texture(entry),
		"source": "placeholder",
		"path": "",
		"glyph": glyph,
		"fill": fill,
		"size": PLACEHOLDER_SIZE,
	}


static func placeholder_texture(entry: Dictionary) -> Texture2D:
	var key := "%s|%s" % [str(entry.get("efeito", "")), str(entry.get("grupo", ""))]
	if _placeholder_cache.has(key):
		return _placeholder_cache[key] as Texture2D
	var fill := fill_for(entry)
	var img := Image.create(PLACEHOLDER_SIZE, PLACEHOLDER_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := PLACEHOLDER_SIZE / 2
	var cy := PLACEHOLDER_SIZE / 2 + 4
	# Frasco 64x64 bem visível: corpo + gargalo + líquido.
	_fill_rect(img, cx - 10, 8, 20, 10, fill.lightened(0.25))
	_fill_rect(img, cx - 6, 16, 12, 8, fill.darkened(0.15))
	_fill_circle(img, cx, cy + 4, 20, fill.darkened(0.25))
	_fill_circle(img, cx, cy + 6, 16, fill)
	_fill_circle(img, cx - 5, cy, 4, Color(1, 1, 1, 0.35))
	var tex := ImageTexture.create_from_image(img)
	_placeholder_cache[key] = tex
	return tex


static func glyph_for(entry: Dictionary) -> String:
	var efeito := str(entry.get("efeito", "")).to_lower()
	var grupo := str(entry.get("grupo", ""))
	if efeito in ["cura", "heal"]:
		return "♥"
	if efeito in ["energia", "mana"]:
		return "◆"
	if grupo == "buff" or efeito in ["atk_temp", "atk_buff", "def_temp", "vel_temp"]:
		return "✦"
	return "✚"


static func fill_for(entry: Dictionary) -> Color:
	var efeito := str(entry.get("efeito", "")).to_lower()
	if efeito in ["cura", "heal"]:
		return Color(0.72, 0.22, 0.28)
	if efeito in ["energia", "mana"]:
		return Color(0.22, 0.38, 0.78)
	if str(entry.get("grupo", "")) == "buff":
		return Color(0.62, 0.42, 0.18)
	return Color(0.28, 0.46, 0.42)


static func _ensure_catalog() -> void:
	if _catalog_checked:
		return
	_catalog_checked = true
	for path in CATALOG_PATHS:
		if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
			continue
		var script: Variant = load(path)
		if script == null:
			continue
		_catalog = script
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var node := tree.root.get_node_or_null("IconCatalog")
		if node != null:
			_catalog = node


static func _from_catalog(entry: Dictionary) -> Dictionary:
	_ensure_catalog()
	if _catalog == null:
		return {}
	var item := _as_item_data(entry)
	if item != null and _catalog.has_method("texture_for_item"):
		var tex: Variant = _catalog.call("texture_for_item", item)
		if tex is Texture2D:
			var path := ""
			if _catalog.has_method("path_for_item"):
				path = str(_catalog.call("path_for_item", item))
			elif _catalog.has_method("path_for_consumable"):
				path = str(_catalog.call("path_for_consumable", item))
			return {"texture": tex, "path": path}
	if item != null and _catalog.has_method("path_for_consumable"):
		var p := str(_catalog.call("path_for_consumable", item))
		var loaded := _load_tex(p)
		if loaded != null:
			return {"texture": loaded, "path": p}
	var keys: PackedStringArray = _lookup_keys(entry)
	var methods: PackedStringArray = [
		"icon_for", "get_icon", "texture_for", "get_texture", "icon", "icon_for_item",
	]
	for method in methods:
		if not _catalog.has_method(method):
			continue
		for key in keys:
			var result: Variant = _catalog.call(method, key)
			if result is Texture2D:
				return {"texture": result, "path": ""}
	return {}


static func _as_item_data(entry: Dictionary) -> ItemData:
	var raw: Dictionary = entry
	if entry.has("raw") and entry["raw"] is Dictionary:
		raw = (entry["raw"] as Dictionary).duplicate(true)
		for k in ["nome", "efeito", "valor", "raridade", "quantidade", "duracao"]:
			if not raw.has(k) and entry.has(k):
				raw[k] = entry[k]
	if not raw.has("categoria"):
		raw["categoria"] = "consumivel"
	if not raw.has("tipo"):
		raw["tipo"] = "consumivel"
	return ItemData.from_dict(raw, int(entry.get("inv_index", -1)))


static func _lookup_keys(entry: Dictionary) -> PackedStringArray:
	var keys: PackedStringArray = []
	for k in ["id", "catalog_id", "mat_id", "uid", "nome"]:
		var v := str(entry.get(k, "")).strip_edges()
		if v != "" and not keys.has(v):
			keys.append(v)
	var efeito := str(entry.get("efeito", ""))
	if efeito != "" and not keys.has(efeito):
		keys.append(efeito)
	return keys


static func _find_asset_path(entry: Dictionary) -> String:
	var names: PackedStringArray = _file_stems(entry)
	var folders: PackedStringArray = ["r", "i", "consumiveis", "consumables", "items"]
	var exts: PackedStringArray = [".webp", ".png", ".svg"]
	for root in ICON_ROOTS:
		for folder in folders:
			for stem in names:
				for ext in exts:
					var path := "%s/%s/%s%s" % [root, folder, stem, ext]
					if ResourceLoader.exists(path) or FileAccess.file_exists(path):
						return path
		for stem in names:
			for ext in exts:
				var path := "%s/%s%s" % [root, stem, ext]
				if ResourceLoader.exists(path) or FileAccess.file_exists(path):
					return path
	return ""


static func _file_stems(entry: Dictionary) -> PackedStringArray:
	var stems: PackedStringArray = []
	for k in ["id", "catalog_id"]:
		var v := str(entry.get(k, "")).strip_edges().to_lower()
		if v != "" and not stems.has(v):
			stems.append(v)
	var nome := str(entry.get("nome", "")).strip_edges().to_lower()
	nome = nome.replace(" ", "_").replace("ç", "c").replace("ã", "a").replace("á", "a")
	nome = nome.replace("é", "e").replace("í", "i").replace("ó", "o").replace("ú", "u")
	if nome != "" and not stems.has(nome):
		stems.append(nome)
	var efeito := str(entry.get("efeito", "")).to_lower()
	# Mesmos candidatos do IconCatalog.path_for_consumable, mais aliases do pacote.
	if efeito in ["cura", "heal"] or "vida" in nome:
		_append_unique(stems, ["pocao_vida", "consumivel_vida"])
	if efeito in ["energia", "mana"] or "mana" in nome:
		_append_unique(stems, ["pocao_mana", "energia"])
	if "elixir" in nome or efeito.begins_with("atk"):
		_append_unique(stems, ["elixir", "elixir_forca", "aprimorar"])
	if str(entry.get("grupo", "")) == "buff":
		_append_unique(stems, ["bencao", "aprimorar"])
	return stems


static func _append_unique(stems: PackedStringArray, extra: Array) -> void:
	for s in extra:
		var v := str(s)
		if v != "" and not stems.has(v):
			stems.append(v)


static func _load_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		var loaded: Variant = load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load(path) == OK:
			return ImageTexture.create_from_image(img)
	return null


static func _fill_rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
				img.set_pixel(px, py, color)


static func _fill_circle(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	var r2 := radius * radius
	for py in range(cy - radius, cy + radius + 1):
		for px in range(cx - radius, cx + radius + 1):
			var dx := px - cx
			var dy := py - cy
			if dx * dx + dy * dy <= r2:
				if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
					img.set_pixel(px, py, color)
