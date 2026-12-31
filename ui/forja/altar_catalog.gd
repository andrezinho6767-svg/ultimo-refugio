extends RefCounted
## Materiais da Forja conforme o mapa v99 §3. Lê save.mat e save.gem. Não grava.

const Icons := preload("res://ui/icons/IconCatalog.gd")
const Glyphs := preload("res://ui/icons/glyph_icons.gd")

const STONES: Array[Dictionary] = [
	{"id": "pedra_1", "nome": "Pedra +1", "icon": "pedra_1"},
	{"id": "pedra_2", "nome": "Pedra +2", "icon": "pedra_2"},
	{"id": "pedra_3", "nome": "Pedra +3", "icon": "pedra_3"},
	{"id": "pedra_4", "nome": "Pedra +4", "icon": "pedra_4"},
	{"id": "pedra_5", "nome": "Pedra +5", "icon": "pedra_5"},
	{"id": "pedra_6", "nome": "Pedra +6", "icon": "pedra_6"},
	{"id": "pedra_7", "nome": "Pedra +7", "icon": "pedra_7"},
	{"id": "pedra_8", "nome": "Pedra +8", "icon": "pedra_8"},
	{"id": "pedra_9", "nome": "Pedra +9", "icon": "pedra_9"},
	{"id": "pedra_10", "nome": "Pedra +10", "icon": "pedra_10"},
	{"id": "pedra_11", "nome": "Pedra +11", "icon": "pedra_11"},
	{"id": "pedra_12", "nome": "Pedra +12", "icon": "pedra_12"},
]

const MATERIALS: Array[Dictionary] = [
	{"id": "perola", "nome": "Pérola do Dragão", "icon": "perola", "uso": "Abre o 1º socket"},
	{"id": "broca", "nome": "Broca Estelar", "icon": "broca", "uso": "Tenta o 2º socket"},
	{"id": "selo", "nome": "Selo Sagrado", "icon": "selo", "uso": "Bênção"},
	{"id": "frag", "nome": "Fragmento Espiritual", "icon": "frag", "uso": "Refino e polimento"},
	{"id": "essencia", "nome": "Essência Celestial", "icon": "essencia", "uso": "Evolução de raridade"},
	{"id": "pedra_encaixada", "nome": "Pedra Encaixada", "icon": "pedra_encaixada", "uso": "Multiplica atributos do item"},
	{"id": "frag_menor", "nome": "Fragmento Menor", "icon": "frit0", "uso": "Grau do item"},
	{"id": "frag_medio", "nome": "Fragmento Médio", "icon": "frit1", "uso": "Grau do item"},
	{"id": "frag_maior", "nome": "Fragmento Maior", "icon": "frit2", "uso": "Grau do item"},
]

const GEMS: Array[Dictionary] = [
	{"id": "dragao", "nome": "Gema do Dragão", "icon": "gema-dragao-0"},
	{"id": "fenix", "nome": "Gema da Fênix", "icon": "gema-fenix-0"},
	{"id": "tartaruga", "nome": "Gema da Tartaruga", "icon": "gema-tartaruga-0"},
	{"id": "furia", "nome": "Gema da Fúria", "icon": "gema-furia-0"},
]


static func gem_grade_rows(host: Node) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var forge := host.get_node_or_null("/root/ForgeSys") if host != null else null
	for gem in GEMS:
		var gem_id := str(gem.get("id", ""))
		for grau in [0, 1, 2]:
			var count := 0
			if forge != null and forge.has_method("get_gema_por_grau"):
				count = int(forge.call("get_gema_por_grau", gem_id, grau))
			else:
				var save := _save(host)
				var bloco: Variant = save.get("gemas_por_grau", {})
				if bloco is Dictionary:
					var por_tipo: Variant = (bloco as Dictionary).get(gem_id, {})
					if por_tipo is Dictionary:
						count = int((por_tipo as Dictionary).get(str(grau), 0))
			rows.append({
				"id": "%s_g%d" % [gem_id, grau],
				"gem_id": gem_id,
				"grau": grau,
				"nome": "%s %s" % [str(gem.get("nome", gem_id)), ["I", "II", "III"][grau]],
				"icon": "gema-%s-%d" % [gem_id, grau],
				"qty": count,
			})
	return rows


static func qty(host: Node, id: String) -> int:
	var save := _save(host)
	if id.contains("_g"):
		var parts := id.split("_g")
		if parts.size() == 2 and parts[0] in ["dragao", "fenix", "tartaruga", "furia"]:
			var forge := host.get_node_or_null("/root/ForgeSys") if host != null else null
			if forge != null and forge.has_method("get_gema_por_grau"):
				return int(forge.call("get_gema_por_grau", parts[0], int(parts[1])))
	if id in ["dragao", "fenix", "tartaruga", "furia"]:
		var gems: Variant = save.get("gem", {})
		if gems is Dictionary:
			return int((gems as Dictionary).get(id, 0))
		return 0
	var mats: Variant = save.get("mat", {})
	if mats is Dictionary:
		if id == "pedra_1":
			return int((mats as Dictionary).get("pedra_1", (mats as Dictionary).get("pedra", 0)))
		return int((mats as Dictionary).get(id, 0))
	return 0


static func icon_for(icon_id: String) -> Texture2D:
	if icon_id == "pedra_encaixada":
		if ResourceLoader.exists("res://assets/icons/r/pedra-encaixada.png"):
			return load("res://assets/icons/r/pedra-encaixada.png") as Texture2D
		if ResourceLoader.exists("res://ui/icons/r/pedra-encaixada.png"):
			return load("res://ui/icons/r/pedra-encaixada.png") as Texture2D
		return Glyphs.socket_stone_icon()
	var tex := Icons.texture_for_material(icon_id)
	if tex != null:
		return tex
	var path := Icons.path_for_material(icon_id)
	if path != "":
		return Icons.load_texture(path)
	# Gemas usam o nome do arquivo, não o id de material.
	for root in Icons.ROOTS:
		for ext in Icons.EXTENSIONS:
			var candidate := "%s/r/%s%s" % [root, icon_id, ext]
			if ResourceLoader.exists(candidate):
				return load(candidate) as Texture2D
	return Icons.texture_for_material("materiais")


static func equipped_weapon(host: Node) -> Dictionary:
	var save := _save(host)
	var eq: Variant = save.get("eq", {})
	if eq is Dictionary:
		var arma: Variant = (eq as Dictionary).get("arma", {})
		if arma is Dictionary:
			return arma
	return {}


static func _save(host: Node) -> Dictionary:
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save == null:
		return {}
	var sd: Variant = save.get("save_data")
	return sd if sd is Dictionary else {}
