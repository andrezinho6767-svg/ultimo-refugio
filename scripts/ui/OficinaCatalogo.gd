extends RefCounted
## Catálogo visual da Oficina (Pedras, Gemas, Materiais). Só lê save e autoloads.

const Icons := preload("res://ui/icons/IconCatalog.gd")

const ABAS: Array[Dictionary] = [
	{"id": "pedras", "nome": "Pedras", "icone": "pedras"},
	{"id": "gemas", "nome": "Gemas", "icone": "gemas"},
	{"id": "materiais", "nome": "Materiais", "icone": "materiais"},
]

const PEDRAS: Array[Dictionary] = [
	{"id": "pedra_1", "nivel": 1, "nome": "Pedra +1", "rotulo": "+1", "shop_id": "pedra"},
	{"id": "pedra_2", "nivel": 2, "nome": "Pedra +2", "rotulo": "+2", "shop_id": "pedra_2"},
	{"id": "pedra_3", "nivel": 3, "nome": "Pedra +3", "rotulo": "+3", "shop_id": "pedra_3"},
	{"id": "pedra_4", "nivel": 4, "nome": "Pedra +4", "rotulo": "+4", "shop_id": "pedra_4"},
	{"id": "pedra_5", "nivel": 5, "nome": "Pedra +5", "rotulo": "+5", "shop_id": "pedra_5"},
	{"id": "pedra_6", "nivel": 6, "nome": "Pedra +6", "rotulo": "+6", "shop_id": ""},
	{"id": "pedra_7", "nivel": 7, "nome": "Pedra +7", "rotulo": "+7", "shop_id": ""},
	{"id": "pedra_8", "nivel": 8, "nome": "Pedra +8", "rotulo": "+8", "shop_id": ""},
	{"id": "pedra_9", "nivel": 9, "nome": "Pedra +9", "rotulo": "+9", "shop_id": ""},
	{"id": "pedra_10", "nivel": 10, "nome": "Pedra +10", "rotulo": "+10", "shop_id": ""},
	{"id": "pedra_11", "nivel": 11, "nome": "Pedra +11", "rotulo": "+11", "shop_id": ""},
	{"id": "pedra_12", "nivel": 12, "nome": "Pedra +12", "rotulo": "+12", "shop_id": ""},
]

const GEMAS: Array[Dictionary] = [
	{"id": "dragao", "nome": "Gema do Dragão", "rotulo": "Dragão"},
	{"id": "fenix", "nome": "Gema da Fênix", "rotulo": "Fênix"},
	{"id": "tartaruga", "nome": "Gema da Tartaruga", "rotulo": "Tartaruga"},
	{"id": "furia", "nome": "Gema da Fúria", "rotulo": "Fúria"},
]

const GRAUS: Array[String] = ["I", "II", "III"]

const MATERIAIS: Array[Dictionary] = [
	{"id": "perola", "nome": "Pérola", "rotulo": "Pérola", "shop_id": "perola"},
	{"id": "broca", "nome": "Broca", "rotulo": "Broca", "shop_id": "broca"},
	{"id": "selo", "nome": "Selo", "rotulo": "Selo", "shop_id": "selo"},
	{"id": "frag", "nome": "Fragmento Espiritual", "rotulo": "Frag. Esp.", "shop_id": "frag"},
	{"id": "essencia", "nome": "Essência", "rotulo": "Essência", "shop_id": "essencia"},
	{"id": "frag_menor", "nome": "Fragmento Menor", "rotulo": "Frag. Menor", "shop_id": "frag_menor"},
	{"id": "frag_medio", "nome": "Fragmento Médio", "rotulo": "Frag. Médio", "shop_id": "frag_medio"},
	{"id": "frag_maior", "nome": "Fragmento Maior", "rotulo": "Frag. Maior", "shop_id": "frag_maior"},
	{"id": "pedra_encaixada", "nome": "Pedra Encaixada", "rotulo": "P. Encaixada", "shop_id": "pedra_encaixada"},
]


static func itens_da_aba(aba: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match aba:
		"gemas":
			for gema in GEMAS:
				for grau in 3:
					rows.append({
						"id": "%s_g%d" % [str(gema["id"]), grau],
						"gem_id": str(gema["id"]),
						"grau": grau,
						"nome": "%s %s" % [str(gema["nome"]), GRAUS[grau]],
						"rotulo": "%s %s" % [str(gema["rotulo"]), GRAUS[grau]],
						"shop_id": "",
						"tipo": "gema",
					})
		"materiais":
			for mat in MATERIAIS:
				rows.append({
					"id": str(mat["id"]),
					"nome": str(mat["nome"]),
					"rotulo": str(mat.get("rotulo", mat["nome"])),
					"shop_id": str(mat["shop_id"]),
					"tipo": "material",
				})
		_:
			for pedra in PEDRAS:
				rows.append({
					"id": str(pedra["id"]),
					"nivel": int(pedra["nivel"]),
					"nome": str(pedra["nome"]),
					"rotulo": str(pedra.get("rotulo", pedra["nome"])),
					"shop_id": str(pedra["shop_id"]),
					"tipo": "pedra",
				})
	return rows


static func icone_aba(aba_id: String) -> Texture2D:
	return Icons.texture_for_material(aba_id)


static func icone_item(item: Dictionary) -> Texture2D:
	var tipo := str(item.get("tipo", ""))
	if tipo == "gema":
		return Icons.texture_for_gem(str(item.get("gem_id", "")), int(item.get("grau", 0)))
	if tipo == "pedra":
		return Icons.texture_for_stone_level(int(item.get("nivel", 1)))
	return Icons.texture_for_material(str(item.get("id", "")))


static func quantidade(host: Node, item: Dictionary) -> int:
	var forge := host.get_node_or_null("/root/ForgeSys") if host != null else null
	var tipo := str(item.get("tipo", ""))
	if tipo == "gema":
		if forge != null and forge.has_method("get_gema_por_grau"):
			return int(forge.call("get_gema_por_grau", str(item.get("gem_id", "")), int(item.get("grau", 0))))
		return 0
	var mat_id := str(item.get("id", ""))
	if forge != null and forge.has_method("get_mat_count"):
		return int(forge.call("get_mat_count", mat_id))
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save == null:
		return 0
	var sd: Variant = save.get("save_data")
	if not (sd is Dictionary):
		return 0
	var mats: Variant = (sd as Dictionary).get("mat", {})
	if mats is Dictionary:
		return int((mats as Dictionary).get(mat_id, 0))
	return 0


static func saldo(host: Node, moeda: String) -> int:
	var eco := host.get_node_or_null("/root/EconomyManager") if host != null else null
	if eco != null and eco.has_method("get_balance"):
		return int(eco.call("get_balance", moeda))
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save == null:
		return 0
	var sd: Variant = save.get("save_data")
	if sd is Dictionary:
		return int((sd as Dictionary).get(moeda, 0))
	return 0


static func oferta_loja(host: Node, shop_id: String) -> Dictionary:
	if shop_id == "":
		return {}
	var eco := host.get_node_or_null("/root/EconomyManager") if host != null else null
	if eco == null or not eco.has_method("shop_item"):
		return {}
	var item: Variant = eco.call("shop_item", shop_id)
	return item if item is Dictionary else {}


static func preco_texto(oferta: Dictionary, quantidade_compra: int) -> String:
	if oferta.is_empty():
		return "Sem oferta"
	var precos: Dictionary = oferta.get("precos", {}) if oferta.get("precos", {}) is Dictionary else {}
	if precos.is_empty():
		return "Sem preço"
	var partes: PackedStringArray = []
	for moeda in precos.keys():
		partes.append("%s %s" % [_fmt(int(precos[moeda]) * quantidade_compra), str(moeda)])
	return " · ".join(partes)


static func _fmt(n: int) -> String:
	var Tema := preload("res://scripts/ui/PainelTema.gd")
	return Tema.fmt_int(n)
