extends RefCounted
## Catálogo único de ícones de materiais, gemas, consumíveis e botões do Lobby.
## Lê data/icones_itens.json, data/materials.json, data/gems.json e data/consumiveis.json.
## Não altera systems nem o save. Prefere res://ui/icons; res://assets/icons fica de reserva.

const ICONES_PATH := "res://data/icones_itens.json"
const MATERIALS_PATH := "res://data/materials.json"
const GEMS_PATH := "res://data/gems.json"
const CONSUMIVEIS_PATH := "res://data/consumiveis.json"
const ROOTS: PackedStringArray = ["res://ui/icons", "res://assets/icons"]
const EXTENSIONS: PackedStringArray = [".webp", ".png"]

## Ícone de cada medalhão lateral já existente no Lobby Altar.
const BOTOES_LOBBY := {
	"jogar": {"pasta": "r", "arquivo": "modo_campanha"},
	"heroi": {"pasta": "classes", "arquivo": "retrato-warrior"},
	"loja": {"pasta": "r", "arquivo": "vender"},
	"loteria": {"pasta": "r", "arquivo": "caixa"},
	"set": {"pasta": "i", "arquivo": "reliquia-x-3"},
	"mochila": {"pasta": "r", "arquivo": "gemas"},
	"moedas": {"pasta": "r", "arquivo": "ouro"},
	"habilidades": {"pasta": "i", "arquivo": "tomo-x-3"},
	"trajes": {"pasta": "i", "arquivo": "armadura-x-n2"},
	"ferreiro": {"pasta": "r", "arquivo": "aprimorar"},
	"forja_espiritual": {"pasta": "r", "arquivo": "modo_espiritual"},
	"cronicas": {"pasta": "i", "arquivo": "tomo-x-1"},
	"missoes": {"pasta": "r", "arquivo": "selo"},
	"ranking": {"pasta": "r", "arquivo": "pb"},
	"contas": {"pasta": "r", "arquivo": "login"},
	"acampamento": {"pasta": "r", "arquivo": "modo_mundo"},
	"diario": {"pasta": "r", "arquivo": "bencao"},
}

const ALIASES := {
	"pedra": "pedra_1",
	"pedra_plus": "pedra_1",
	"cristal": "cristais",
	"fragmento": "frag",
	"esp": "pontos_espirituais",
	"pontos": "pontos_espirituais",
	"gema-dragao-0": "dragao",
	"gema-fenix-0": "fenix",
	"gema-tartaruga-0": "tartaruga",
	"gema-furia-0": "furia",
}

static var _mapa: Dictionary = {}
static var _fallbacks: Dictionary = {}
static var _carregado: bool = false
static var _tex_cache: Dictionary = {}
static var _fallback_ids: Dictionary = {}


static func textura(item_id: String, grau: int = -1) -> Texture2D:
	var path := caminho(item_id, grau)
	if path == "":
		return null
	var base := _load(path)
	if base == null:
		return null
	var key := _chave(item_id)
	if grau >= 3 and _eh_gema(key):
		return _variante(base, _tint_grau(grau), "G%d" % grau)
	var spec: Dictionary = _mapa.get(key, {})
	if bool(spec.get("variante", false)):
		var tint := Color(str(spec.get("tint", "#ffffff")))
		return _variante(base, tint, str(spec.get("badge", "")))
	return base


static func caminho(item_id: String, grau: int = -1) -> String:
	_ensure()
	var key := _chave(item_id)
	if key == "":
		return ""
	if grau >= 0 and _eh_gema(key):
		var gem_path := _caminho_arquivo("r", "gema-%s-%d" % [_gema_base(key), clampi(grau, 0, 2)])
		if gem_path != "":
			return gem_path
	var spec: Dictionary = _mapa.get(key, {})
	if not spec.is_empty():
		var mapped := _caminho_arquivo(str(spec.get("pasta", "r")), str(spec.get("arquivo", key)))
		if mapped != "":
			if not bool(spec.get("proprio", true)):
				_fallback_ids[key] = true
			return mapped
	var direto := _caminho_arquivo("r", key)
	if direto != "":
		return direto
	direto = _caminho_arquivo("i", key)
	if direto != "":
		return direto
	var categoria := str(spec.get("categoria", _categoria_chute(key)))
	var fb: Dictionary = _fallbacks.get(categoria, _fallbacks.get("material", {}))
	_fallback_ids[key] = true
	return _caminho_arquivo(str(fb.get("pasta", "r")), str(fb.get("arquivo", "materiais")))


static func textura_item(item: Dictionary) -> Texture2D:
	if item.is_empty():
		return null
	var gem_id := str(item.get("gem_id", ""))
	if gem_id != "":
		return textura(gem_id, int(item.get("grau", item.get("gem_grade", 0))))
	var mat_id := str(item.get("mat_id", item.get("id", "")))
	if mat_id.begins_with("pedra") or str(item.get("tipo", "")) == "pedra":
		var nivel := int(item.get("nivel", 0))
		if nivel <= 0 and mat_id.begins_with("pedra_"):
			nivel = int(mat_id.get_slice("_", 1))
		if nivel <= 1 and (mat_id == "pedra" or mat_id == "pedra_1" or str(item.get("tipo", "")) == "pedra"):
			return textura("pedra_1")
		if nivel >= 2:
			return textura("pedra_%d" % nivel)
	var categoria := str(item.get("categoria", item.get("tipo", ""))).to_lower()
	var conhecido := mat_id != "" and (_mapa_tem(mat_id) or categoria in ["material", "gema", "consumivel", "moeda"])
	if conhecido:
		var tex := textura(mat_id)
		if tex != null:
			return tex
	if categoria in ["material", "gema", "consumivel", "moeda"]:
		var uid := str(item.get("id", item.get("uid", "")))
		if uid != "":
			return textura(uid)
	return null


static func _mapa_tem(item_id: String) -> bool:
	_ensure()
	return _mapa.has(_chave(item_id))


static func icone_botao_lobby(tab_id: String, classe: String = "") -> Texture2D:
	var id := tab_id.strip_edges().to_lower()
	if id == "heroi":
		var cls := classe.strip_edges().to_lower()
		if cls == "":
			cls = "warrior"
		var retrato := _caminho_arquivo("classes", "retrato-%s" % cls)
		if retrato == "":
			retrato = _caminho_arquivo("classes", cls)
		if retrato != "":
			return _load(retrato)
	var spec: Dictionary = BOTOES_LOBBY.get(id, {})
	if spec.is_empty():
		return null
	var path := _caminho_arquivo(str(spec.get("pasta", "r")), str(spec.get("arquivo", "")))
	return _load(path) if path != "" else null


static func arquivo_botao_lobby(tab_id: String) -> String:
	var spec: Dictionary = BOTOES_LOBBY.get(tab_id.strip_edges().to_lower(), {})
	if spec.is_empty():
		return ""
	return "%s/%s" % [str(spec.get("pasta", "")), str(spec.get("arquivo", ""))]


static func usou_fallback(item_id: String) -> bool:
	_ensure()
	var key := _chave(item_id)
	caminho(key)
	return bool(_fallback_ids.get(key, false))


static func ids_materiais() -> PackedStringArray:
	_ensure()
	var out: PackedStringArray = []
	for key in _mapa.keys():
		var spec: Dictionary = _mapa[key]
		var cat := str(spec.get("categoria", ""))
		if cat in ["material", "gema", "moeda", "consumivel", "pedra", "fragmento"]:
			out.append(str(key))
	out.sort()
	return out


static func ids_em_fallback() -> PackedStringArray:
	_ensure()
	var out: PackedStringArray = []
	for key in ids_materiais():
		if usou_fallback(str(key)):
			out.append(str(key))
	for key in _ids_consumiveis():
		if usou_fallback(key) and not out.has(key):
			out.append(key)
	out.sort()
	return out


static func _ensure() -> void:
	if _carregado:
		return
	_carregado = true
	var raw: Variant = _ler_json(ICONES_PATH)
	if raw is Dictionary:
		var doc: Dictionary = raw
		var fbs: Variant = doc.get("fallbacks", {})
		if fbs is Dictionary:
			_fallbacks = (fbs as Dictionary).duplicate(true)
		var ids: Variant = doc.get("ids", {})
		if ids is Dictionary:
			for key in (ids as Dictionary).keys():
				var spec: Variant = (ids as Dictionary)[key]
				if spec is Dictionary:
					_mapa[str(key)] = (spec as Dictionary).duplicate(true)
	_registrar_materials()
	_registrar_gemas()
	_registrar_consumiveis()
	# Arte própria encontrada depois do JSON: Pedra Encaixada tem arquivo dedicado.
	if _caminho_arquivo("r", "pedra-encaixada") != "":
		_mapa["pedra_encaixada"] = {
			"pasta": "r",
			"arquivo": "pedra-encaixada",
			"categoria": "material",
			"proprio": true,
		}
	# Fragmentos de item usam frit0/frit1/frit2, como no catálogo da Forja.
	_mapa["frag_menor"] = {"pasta": "r", "arquivo": "frit0", "categoria": "fragmento", "proprio": true}
	_mapa["frag_medio"] = {"pasta": "r", "arquivo": "frit1", "categoria": "fragmento", "proprio": true}
	_mapa["frag_maior"] = {"pasta": "r", "arquivo": "frit2", "categoria": "fragmento", "proprio": true}
	_registrar_loja()
	if _caminho_arquivo("r", "pontos") != "":
		_mapa["pontos_espirituais"] = {"pasta": "r", "arquivo": "pontos", "categoria": "moeda", "proprio": true}
		_mapa["esp"] = {"pasta": "r", "arquivo": "pontos", "categoria": "moeda", "proprio": true}
	_registrar_gemas_altas()
	_aplicar_variantes_consumiveis()


static func _registrar_loja() -> void:
	## Itens da vitrine que já têm arte de slot ou de moeda em ui/icons.
	var loja := {
		"anel_ferro": {"pasta": "i", "arquivo": "anel-x-n0", "categoria": "equipamento"},
		"colar_prata": {"pasta": "i", "arquivo": "colar-x-n1", "categoria": "equipamento"},
		"botas_couro": {"pasta": "i", "arquivo": "botas-x-n0", "categoria": "equipamento"},
		"lamina_crepusculo": {"pasta": "i", "arquivo": "arma-warrior-n2", "categoria": "equipamento"},
		"couraca_aco": {"pasta": "i", "arquivo": "armadura-x-n1", "categoria": "equipamento"},
		"pacote_cristais": {"pasta": "r", "arquivo": "cristais", "categoria": "moeda"},
		"pacote_ouro": {"pasta": "r", "arquivo": "ouro", "categoria": "moeda"},
		"pacote_jade": {"pasta": "r", "arquivo": "jade", "categoria": "moeda"},
		"comum": {"pasta": "r", "arquivo": "caixa", "categoria": "material"},
		"rara": {"pasta": "r", "arquivo": "caixa", "categoria": "material"},
		"epica": {"pasta": "r", "arquivo": "caixa", "categoria": "material"},
		"lendaria": {"pasta": "r", "arquivo": "caixa", "categoria": "material"},
	}
	for key in loja.keys():
		var spec: Dictionary = (loja[key] as Dictionary).duplicate(true)
		spec["proprio"] = true
		if str(key) in ["rara", "epica", "lendaria"]:
			spec["variante"] = true
			spec["tint"] = "#9ad0ff" if str(key) == "rara" else ("#d7b4ff" if str(key) == "epica" else "#ffe08a")
			spec["badge"] = "R" if str(key) == "rara" else ("E" if str(key) == "epica" else "L")
			spec["proprio"] = false
		_mapa[str(key)] = spec


static func _registrar_materials() -> void:
	var raw: Variant = _ler_json(MATERIALS_PATH)
	if not (raw is Dictionary):
		return
	var doc: Dictionary = raw
	var pedras: Variant = doc.get("pedras", {})
	if pedras is Dictionary:
		for key in (pedras as Dictionary).keys():
			var row: Variant = (pedras as Dictionary)[key]
			if row is Dictionary:
				var pid := str((row as Dictionary).get("id", ""))
				var nivel := int((row as Dictionary).get("nivel", 0))
				if pid != "" and not _mapa.has(pid):
					_mapa[pid] = {"pasta": "r", "arquivo": "pedra%d" % maxi(nivel, 1), "categoria": "material", "proprio": true}
				if nivel == 1:
					_mapa["pedra_1"] = {"pasta": "r", "arquivo": "pedra1", "categoria": "material", "proprio": true}
	var mats: Variant = doc.get("materiais", {})
	if mats is Dictionary:
		for key in (mats as Dictionary).keys():
			var mid := str(key)
			if not _mapa.has(mid):
				_mapa[mid] = {"pasta": "r", "arquivo": mid, "categoria": "material", "proprio": true}


static func _registrar_gemas() -> void:
	var raw: Variant = _ler_json(GEMS_PATH)
	if not (raw is Dictionary):
		return
	for key in (raw as Dictionary).keys():
		var gid := str(key)
		if not _mapa.has(gid):
			_mapa[gid] = {"pasta": "r", "arquivo": "gema-%s-0" % gid, "categoria": "gema", "proprio": true}


static func _registrar_consumiveis() -> void:
	for cid in _ids_consumiveis():
		if _mapa.has(cid):
			continue
		var arquivo := "caixa"
		var proprio := false
		if cid.begins_with("pocao_mana"):
			arquivo = "energia"
		elif cid.begins_with("elixir"):
			arquivo = "aprimorar"
		elif cid.begins_with("pocao"):
			arquivo = "caixa"
		_mapa[cid] = {
			"pasta": "r",
			"arquivo": arquivo,
			"categoria": "consumivel",
			"proprio": proprio,
			"variante": true,
			"tint": _tint_consumivel(cid),
			"badge": _badge_consumivel(cid),
		}


static func _ids_consumiveis() -> PackedStringArray:
	var out: PackedStringArray = []
	var raw: Variant = _ler_json(CONSUMIVEIS_PATH)
	if raw is Dictionary:
		var itens: Variant = (raw as Dictionary).get("itens", {})
		if itens is Dictionary:
			for key in (itens as Dictionary).keys():
				out.append(str(key))
	return out


static func _chave(item_id: String) -> String:
	var key := item_id.strip_edges().to_lower()
	if ALIASES.has(key):
		return str(ALIASES[key])
	if key.begins_with("gema-"):
		var parts := key.split("-")
		if parts.size() >= 2:
			return str(parts[1])
	return key


static func _eh_gema(key: String) -> bool:
	return key in ["dragao", "fenix", "tartaruga", "furia"] or key.begins_with("gema")


static func _gema_base(key: String) -> String:
	if key.begins_with("gema-"):
		var parts := key.split("-")
		if parts.size() >= 2:
			return str(parts[1])
	return key


static func _categoria_chute(key: String) -> String:
	if key.begins_with("pedra"):
		return "pedra"
	if key.begins_with("frag"):
		return "fragmento"
	if key.begins_with("pocao") or key.begins_with("elixir") or key.begins_with("antidoto"):
		return "consumivel"
	if _eh_gema(key):
		return "gema"
	return "material"


static func _caminho_arquivo(pasta: String, arquivo: String) -> String:
	var stem := arquivo.strip_edges()
	if stem == "":
		return ""
	if stem.ends_with(".webp") or stem.ends_with(".png"):
		stem = stem.get_basename()
	for root in ROOTS:
		for ext in EXTENSIONS:
			var path := "%s/%s/%s%s" % [root, pasta, stem, ext]
			if ResourceLoader.exists(path) or FileAccess.file_exists(path):
				return path
	return ""


static func _load(path: String) -> Texture2D:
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
		if img.load(path) == OK:
			tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


static func ids_sem_arte_propria() -> PackedStringArray:
	_ensure()
	var out: PackedStringArray = []
	for key in _mapa.keys():
		var spec: Dictionary = _mapa[key]
		if not bool(spec.get("proprio", true)):
			out.append(str(key))
	out.sort()
	return out


static func _aplicar_variantes_consumiveis() -> void:
	for cid in _ids_consumiveis():
		var spec: Dictionary = _mapa.get(cid, {})
		if spec.is_empty():
			continue
		if bool(spec.get("proprio", false)):
			continue
		spec["variante"] = true
		spec["tint"] = _tint_consumivel(cid)
		spec["badge"] = _badge_consumivel(cid)
		_mapa[cid] = spec


static func _registrar_gemas_altas() -> void:
	for gem_id in ["dragao", "fenix", "tartaruga", "furia"]:
		for grau in range(3, 6):
			var gid := "%s_%d" % [gem_id, grau]
			_mapa[gid] = {
				"pasta": "r",
				"arquivo": "gema-%s-2" % gem_id,
				"categoria": "gema",
				"proprio": false,
				"variante": true,
				"tint": "#%s" % _tint_grau(grau).to_html(false),
				"badge": "G%d" % grau,
			}


static func _tint_grau(grau: int) -> Color:
	match grau:
		3:
			return Color(0.72, 0.86, 1.0)
		4:
			return Color(1.0, 0.82, 0.42)
		_:
			return Color(1.0, 0.55, 0.72)


static func _tint_consumivel(cid: String) -> String:
	if cid.begins_with("pocao_mana"):
		return "#7ec8ff"
	if cid.begins_with("pocao_vida") or cid.begins_with("pocao"):
		return "#ff8d8d"
	if cid.begins_with("elixir"):
		return "#d7b4ff"
	if cid.begins_with("antidoto") or cid.begins_with("tonico"):
		return "#9dffc2"
	return "#ffe08a"


static func _badge_consumivel(cid: String) -> String:
	if "maior" in cid:
		return "G"
	if "media" in cid or "medio" in cid:
		return "M"
	if cid.begins_with("elixir"):
		return "E"
	if cid.begins_with("antidoto") or cid.begins_with("tonico"):
		return "A"
	return "P"


static func _variante(base: Texture2D, tint: Color, badge: String) -> Texture2D:
	var cache_key := "%s|%s|%s" % [base.resource_path, tint.to_html(), badge]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	var img := base.get_image()
	if img == null:
		return base
	img = img.duplicate()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var px := img.get_pixel(x, y)
			if px.a <= 0.01:
				continue
			img.set_pixel(x, y, Color(px.r * tint.r, px.g * tint.g, px.b * tint.b, px.a))
	if badge != "":
		var w := img.get_width()
		var h := img.get_height()
		var lado := maxi(10, int(mini(w, h) * 0.34))
		for y in range(h - lado, h):
			for x in range(w - lado, w):
				if x < 0 or y < 0:
					continue
				img.set_pixel(x, y, Color(0.08, 0.07, 0.05, 0.92))
		# Marca o grau com um bloco claro no canto, sem fonte bitmap.
		var marca := 3 if badge.begins_with("G") else 2
		for i in marca:
			var bx := w - lado + 3 + i * 3
			var by := h - 6
			if bx >= 0 and bx < w and by >= 0 and by < h:
				img.set_pixel(bx, by, Color(1.0, 0.92, 0.55, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func _ler_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}
