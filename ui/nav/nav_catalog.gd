extends RefCounted
## Leitura visual de saldos, nível e energia. Não altera sistemas.

const Icons := preload("res://ui/icons/IconCatalog.gd")
const Palette := preload("res://ui/theme/class_palette.gd")

const TOP_TABS: Array[Dictionary] = [
	{"id": "jogar", "label": "JOGAR"},
	{"id": "heroi", "label": "HERÓI"},
	{"id": "itens", "label": "ITENS"},
	{"id": "loja", "label": "LOJA"},
	{"id": "forja", "label": "FORJA"},
	{"id": "jornada", "label": "JORNADA"},
	{"id": "premios", "label": "PRÊMIOS"},
]


static func save_data(host: Node) -> Dictionary:
	if host == null:
		return {}
	var sm := host.get_node_or_null("/root/SaveManager")
	if sm == null:
		return {}
	var eco := host.get_node_or_null("/root/EconomyManager")
	if eco != null and eco.has_method("persist_to_save"):
		eco.persist_to_save(false)
	var sd: Variant = sm.get("save_data")
	return sd if sd is Dictionary else {}


static func saldo(host: Node, moeda: String) -> int:
	var eco := host.get_node_or_null("/root/EconomyManager") if host != null else null
	if eco != null and eco.has_method("get_balance"):
		var cid := moeda
		if eco.has_method("canonical_id"):
			cid = str(eco.call("canonical_id", moeda))
		if eco.has_method("currency_ids"):
			var ids: Variant = eco.call("currency_ids")
			if ids is Array and (ids as Array).has(cid):
				return int(eco.call("get_balance", moeda))
	var sd := save_data(host)
	return int(sd.get(moeda, 0))


static func energia_economia(host: Node) -> Dictionary:
	## Energia de exploração só entra se o EconomyManager registrar a moeda.
	var eco := host.get_node_or_null("/root/EconomyManager") if host != null else null
	if eco == null or not eco.has_method("get_balance"):
		return {"ok": false, "valor": 0, "motivo": "EconomyManager ausente"}
	var registrada := false
	if eco.has_method("currency_ids"):
		var ids: Variant = eco.call("currency_ids")
		if ids is Array:
			registrada = (ids as Array).has("energia")
	if not registrada:
		return {"ok": false, "valor": 0, "motivo": "EconomyManager não registra a moeda energia"}
	return {"ok": true, "valor": int(eco.call("get_balance", "energia")), "motivo": ""}


static func pode_gastar_energia_modo(host: Node) -> bool:
	var eco := host.get_node_or_null("/root/EconomyManager") if host != null else null
	if eco == null:
		return false
	if not eco.has_method("spend"):
		return false
	var info := energia_economia(host)
	return bool(info.get("ok", false))


static func nivel(host: Node) -> int:
	var sd := save_data(host)
	return int(sd.get("nivel", sd.get("level", 1)))


static func classe(host: Node) -> String:
	var sd := save_data(host)
	return str(sd.get("classe", "warrior")).to_lower()


static func icone(nome: String) -> Texture2D:
	for root in ["res://assets/icons/r", "res://ui/icons/r"]:
		for ext in [".webp", ".png"]:
			var path := "%s/%s%s" % [root, nome, ext]
			if ResourceLoader.exists(path):
				return load(path) as Texture2D
	var mat_path := Icons.path_for_material(nome)
	return Icons.load_texture(mat_path) if mat_path != "" else null


static func retrato(host: Node) -> Texture2D:
	return Palette.portrait_of(classe(host))


static func cena_existe(path: String) -> bool:
	return path != "" and ResourceLoader.exists(path)
