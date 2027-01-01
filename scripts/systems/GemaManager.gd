extends Node
class_name GemaManager
# GemaSys — camada completa de gemas do Último Refúgio v99.
# Soquetes, encaixe, remoção, troca, fusão e bônus por tipo/grau.
# Lê data/gemas.json. Não altera SaveManager nem ForgeManager.
#
# Persistência (formato já existente):
# - item.sockets (int 0..2) e item.gems (array de chaves)
# - save_data.gem (dicionário chave -> quantidade)
# - grau 1 = chave legada (dragao); grau 2 = dragao_maior; graus 3..5 = dragao_3
#
# Sem autoload: GemaManager.instancia() cria o nó sob demanda.
# Registro opcional em project.godot (não feito neste PR):
#   GemaSys="*res://scripts/systems/GemaManager.gd"
#
# Abrir soquete delega a ForgeSys.open_socket (Broca) quando o item está na mochila.
# Encaixe/remoção de grau 1 na mochila também podem passar pelo ForgeSys.
# Gemas graduadas e itens equipados são tratados aqui, porque o ForgeSys da
# integração ainda descarta chaves fora de dragao/fenix/tartaruga/furia.

signal gema_encaixada(item: Dictionary, gem_id: String, soquete: int)
signal gema_removida(item: Dictionary, gem_id: String, soquete: int)
signal soquete_aberto(item: Dictionary, sockets: int)
signal gemas_fundidas(de: String, para: String, quantidade: int)
signal falha(reason: String, msg: String)
signal gemas_alteradas

const DATA_PATH := "res://data/gemas.json"
const ICONES_PATH := "res://data/icones_itens.json"
const FALLBACK_TIPOS: Array[String] = ["dragao", "fenix", "tartaruga", "furia"]
const FALLBACK_SLOTS: Array[String] = [
	"arma", "secundaria", "capacete", "armadura", "botas", "colar", "anel",
	"pulseira", "cinto", "luvas", "asas", "montaria", "reliquia", "mascote", "acessorio",
]

static var _instancia: GemaManager = null

var data: Dictionary = {}
var catalogo: Dictionary = {}
var tipos: Dictionary = {}
var _loaded: bool = false
var _rng := RandomNumberGenerator.new()
var _quebra_forcada: float = -1.0
var _save_override: Node = null
var _economy_override: Node = null
var _forge_override: Node = null


func _ready() -> void:
	_instancia = self
	_rng.randomize()
	load_data()
	garantir_estado()


static func instancia() -> GemaManager:
	if _instancia != null and is_instance_valid(_instancia):
		_instancia.load_data()
		return _instancia
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null:
		var existente := arvore.root.get_node_or_null("GemaSys")
		if existente is GemaManager:
			_instancia = existente
			_instancia.load_data()
			return _instancia
	var no := GemaManager.new()
	no.name = "GemaSys"
	_instancia = no
	no.load_data()
	if arvore != null and arvore.root != null:
		if arvore.root.is_inside_tree():
			arvore.root.add_child(no)
		else:
			arvore.root.add_child.call_deferred(no)
	return no


static func registrar(no: GemaManager) -> void:
	_instancia = no
	if no != null:
		no.load_data()


func configurar(save: Node = null, economia: Node = null, forja: Node = null) -> void:
	_save_override = save
	_economy_override = economia
	_forge_override = forja


func set_semente(semente: int) -> void:
	_rng.seed = semente


func forcar_quebra(valor: float) -> void:
	_quebra_forcada = valor


func limpar_quebra_forcada() -> void:
	_quebra_forcada = -1.0


func load_data() -> void:
	if _loaded and not data.is_empty():
		return
	data = _read_json(DATA_PATH)
	if data.is_empty():
		push_warning("GemaSys: %s ausente ou inválido; usando catálogo mínimo" % DATA_PATH)
		_load_fallback()
	_indexar_catalogo()
	_loaded = true


func reload() -> void:
	_loaded = false
	data = {}
	catalogo = {}
	tipos = {}
	load_data()


func tipos_base() -> Array[String]:
	load_data()
	var out: Array[String] = []
	var raw: Variant = data.get("tipos_base", FALLBACK_TIPOS)
	if raw is Array:
		for t in raw:
			out.append(str(t))
	return out if not out.is_empty() else FALLBACK_TIPOS.duplicate()


func grau_max() -> int:
	load_data()
	return maxi(1, int(data.get("grau_max", 5)))


func grau_min() -> int:
	load_data()
	return maxi(1, int(data.get("grau_min", 1)))


func max_soquetes() -> int:
	load_data()
	return maxi(1, int(_secao("soquete").get("max_por_item", 2)))


func fusao_quantidade() -> int:
	load_data()
	return maxi(2, int(_secao("fusao").get("quantidade", 3)))


func todas_chaves() -> Array[String]:
	load_data()
	var out: Array[String] = []
	for tipo in tipos_base():
		for g in range(grau_min(), grau_max() + 1):
			out.append(chave_armazenamento(tipo, g))
	return out


func parse_gema(raw: String) -> Dictionary:
	load_data()
	var key := raw.strip_edges().to_lower()
	if key == "":
		return {}
	var aliases: Variant = data.get("aliases_grau", {})
	if aliases is Dictionary and aliases.has(key):
		key = str(aliases[key])
	if catalogo.has(key):
		var row: Dictionary = catalogo[key]
		return {
			"id": str(row.get("tipo_id", "")),
			"grau": int(row.get("grau", 1)),
			"key": str(row.get("chave", key)),
		}
	for tipo in tipos_base():
		if key == tipo or key == tipo + "_1":
			return {"id": tipo, "grau": 1, "key": tipo}
		if key == tipo + "_maior" or key == tipo + "_2":
			return {"id": tipo, "grau": 2, "key": tipo + "_maior"}
		for g in range(3, grau_max() + 1):
			if key == "%s_%d" % [tipo, g]:
				return {"id": tipo, "grau": g, "key": "%s_%d" % [tipo, g]}
	return {}


func chave_armazenamento(tipo_ou_chave: String, grau: int = -1) -> String:
	var parsed := parse_gema(tipo_ou_chave)
	var tipo := str(parsed.get("id", tipo_ou_chave.strip_edges().to_lower()))
	if not tipos_base().has(tipo):
		return ""
	var g := grau if grau >= 1 else int(parsed.get("grau", 1))
	g = clampi(g, grau_min(), grau_max())
	if g <= 1:
		return tipo
	if g == 2:
		return tipo + "_maior"
	return "%s_%d" % [tipo, g]


func definicao(gem_id: String) -> Dictionary:
	load_data()
	var parsed := parse_gema(gem_id)
	if parsed.is_empty():
		return {}
	var key := str(parsed["key"])
	if catalogo.has(key):
		return (catalogo[key] as Dictionary).duplicate(true)
	return {}


func nome_gema(gem_id: String) -> String:
	var def := definicao(gem_id)
	if def.is_empty():
		return gem_id
	return str(def.get("nome", gem_id))


func icone_gema(gem_id: String) -> Dictionary:
	var def := definicao(gem_id)
	var icone: Dictionary = def.get("icone", {}) if def.get("icone", {}) is Dictionary else {}
	var parsed := parse_gema(gem_id)
	var key := str(parsed.get("key", gem_id))
	var mapa := _read_json(ICONES_PATH)
	if mapa.get("ids", null) is Dictionary and (mapa["ids"] as Dictionary).has(key):
		var row: Variant = mapa["ids"][key]
		if row is Dictionary:
			icone = (row as Dictionary).duplicate(true)
			var pasta := str(icone.get("pasta", "r"))
			var arquivo := str(icone.get("arquivo", ""))
			if arquivo != "":
				icone["caminho"] = "res://assets/icons/%s/%s.webp" % [pasta, arquivo]
	if icone.is_empty():
		icone = {"pasta": "r", "arquivo": "gemas", "caminho": "res://assets/icons/r/gemas.webp", "proprio": false}
	icone["id"] = key
	return icone


func bonus_gema(gem_id: String) -> Dictionary:
	var def := definicao(gem_id)
	if def.is_empty():
		return {}
	var parsed := parse_gema(gem_id)
	return {
		"id": str(parsed.get("id", "")),
		"grau": int(parsed.get("grau", 1)),
		"key": str(parsed.get("key", gem_id)),
		"nome": str(def.get("nome", gem_id)),
		"stat": str(def.get("stat", "")),
		"bonus": float(def.get("bonus", 0.0)),
		"stats": (def.get("stats", {}) as Dictionary).duplicate(true) if def.get("stats", {}) is Dictionary else {},
		"combate": (def.get("combate", {}) as Dictionary).duplicate(true) if def.get("combate", {}) is Dictionary else {},
		"tipo": str(def.get("tipo", "")),
	}


func garantir_estado() -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	if not (save.save_data.get("eq", null) is Dictionary):
		save.save_data["eq"] = {}
	var bag: Dictionary = save.save_data["gem"]
	for key in todas_chaves():
		if not bag.has(key):
			bag[key] = 0
		else:
			bag[key] = maxi(0, int(bag[key]))
	for k in bag.keys():
		bag[str(k)] = maxi(0, int(bag[k]))
	if not save.save_data["mat"].has("broca"):
		save.save_data["mat"]["broca"] = 0
	else:
		save.save_data["mat"]["broca"] = maxi(0, int(save.save_data["mat"]["broca"]))
	for i in save.save_data["inv"].size():
		var it: Variant = save.save_data["inv"][i]
		if it is Dictionary and _eh_equipamento(it):
			save.save_data["inv"][i] = normalizar_item(it)
	for slot in save.save_data["eq"]:
		var eq_it: Variant = save.save_data["eq"][slot]
		if eq_it is Dictionary and _eh_equipamento(eq_it):
			save.save_data["eq"][slot] = normalizar_item(eq_it)


func normalizar_item(item: Dictionary) -> Dictionary:
	if not _eh_equipamento(item):
		return item
	item["sockets"] = clampi(int(item.get("sockets", 0)), 0, max_soquetes())
	var gems: Array = []
	var raw: Variant = item.get("gems", [])
	if raw is Array:
		for g in raw:
			var parsed := parse_gema(str(g))
			if parsed.is_empty():
				continue
			var grau := int(parsed.get("grau", 1))
			gems.append(str(parsed["id"]) if grau <= 1 else str(parsed["key"]))
	while gems.size() > int(item["sockets"]):
		gems.pop_back()
	item["gems"] = gems
	return item


func quantidade(gem_id: String) -> int:
	var save := _save()
	if save == null:
		return 0
	garantir_estado()
	var parsed := parse_gema(gem_id)
	var key := str(parsed.get("key", gem_id)) if not parsed.is_empty() else gem_id
	return maxi(0, int(save.save_data.get("gem", {}).get(key, 0)))


func inventario() -> Dictionary:
	var save := _save()
	if save == null:
		return {}
	garantir_estado()
	var bag: Dictionary = save.save_data.get("gem", {})
	var out: Dictionary = {}
	for key in todas_chaves():
		out[key] = maxi(0, int(bag.get(key, 0)))
	for k in bag:
		if not out.has(str(k)):
			out[str(k)] = maxi(0, int(bag[k]))
	return out


func adicionar(gem_id: String, qtd: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	if qtd == 0:
		return _ok("Nada a adicionar", {"quantidade": quantidade(gem_id)})
	var parsed := parse_gema(gem_id)
	if parsed.is_empty():
		return _fail("gema", "Gema inválida: %s" % gem_id)
	garantir_estado()
	var key := str(parsed["key"])
	var bag: Dictionary = save.save_data["gem"]
	bag[key] = maxi(0, int(bag.get(key, 0)) + qtd)
	_store()
	gemas_alteradas.emit()
	return _ok("Inventário de gemas atualizado", {"gem": key, "quantidade": int(bag[key])})


func consultar_soquetes(item: Dictionary) -> Dictionary:
	load_data()
	if not _eh_equipamento(item):
		return _fail("item", "Só equipamentos possuem soquete")
	var copia := item.duplicate(true)
	normalizar_item(copia)
	var sockets := int(copia.get("sockets", 0))
	var gems: Array = copia.get("gems", [])
	var soquetes: Array = []
	for i in max_soquetes():
		var aberto := i < sockets
		var gema := str(gems[i]) if aberto and i < gems.size() else ""
		soquetes.append({
			"indice": i,
			"aberto": aberto,
			"livre": aberto and gema == "",
			"gema": gema,
			"nome": nome_gema(gema) if gema != "" else "",
		})
	return _ok("Soquetes consultados", {
		"sockets": sockets,
		"max": max_soquetes(),
		"livres": maxi(0, sockets - gems.size()),
		"ocupados": gems.size(),
		"gems": gems.duplicate(),
		"soquetes": soquetes,
		"pode_abrir": sockets < max_soquetes() and _slot_aceita(copia),
		"slot": str(copia.get("slot", "")),
		"aceita_gema": _slot_aceita(copia),
	})


func consultar_soquetes_inv(item_index: int) -> Dictionary:
	var alvo := _item_inv(item_index)
	if alvo.is_empty():
		return _fail("item", "Item inválido")
	return consultar_soquetes(alvo["item"])


func consultar_soquetes_eq(slot: String) -> Dictionary:
	var alvo := _item_eq(slot)
	if alvo.is_empty():
		return _fail("item", "Nenhum equipamento no slot %s" % slot)
	return consultar_soquetes(alvo["item"])


func pode_abrir_soquete(item: Dictionary) -> Dictionary:
	if not _eh_equipamento(item):
		return {"ok": false, "msg": "Só equipamentos podem receber soquete"}
	if not _slot_aceita(item):
		return {"ok": false, "msg": "Este slot não aceita soquete"}
	var sockets := clampi(int(item.get("sockets", 0)), 0, max_soquetes())
	if sockets >= max_soquetes():
		return {"ok": false, "msg": "Máximo de soquetes (%d)" % max_soquetes()}
	if _brocas() < int(_secao("soquete").get("custo_broca", 1)):
		return {"ok": false, "msg": "Material insuficiente: Broca Estelar"}
	return {"ok": true, "msg": "Pronto para abrir soquete"}


func abrir_soquete(item_index: int) -> Dictionary:
	return abrir_soquete_alvo({"origem": "inv", "indice": item_index})


func abrir_soquete_eq(slot: String) -> Dictionary:
	return abrir_soquete_alvo({"origem": "eq", "slot": slot})


func abrir_soquete_alvo(alvo: Dictionary) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	garantir_estado()
	var ref := _resolver_alvo(alvo)
	if ref.is_empty():
		return _fail("item", "Item inválido")
	var item: Dictionary = ref["item"]
	var check := pode_abrir_soquete(item)
	if not bool(check.get("ok", false)):
		return _fail("soquete", str(check.get("msg", "Não foi possível abrir o soquete")))
	var gems_antes: Array = (item.get("gems", []) as Array).duplicate() if item.get("gems", []) is Array else []
	var sockets_antes := int(item.get("sockets", 0))
	var origem := str(ref.get("origem", ""))
	var forge := _forge()
	if origem == "inv" and forge != null and forge.has_method("open_socket"):
		var idx := int(ref.get("indice", -1))
		var res: Dictionary = forge.open_socket(idx)
		_restaurar_gems_inv(idx, gems_antes)
		if not bool(res.get("success", false)):
			return _fail(str(res.get("reason", "soquete")), str(res.get("msg", "Falha ao abrir soquete")))
		item = save.save_data["inv"][idx]
		normalizar_item(item)
		item["gems"] = _gems_restauradas(gems_antes, int(item.get("sockets", 0)))
		save.save_data["inv"][idx] = item
		_store()
		soquete_aberto.emit(item, int(item["sockets"]))
		gemas_alteradas.emit()
		_avisar_inventario()
		return _ok("Soquete aberto!", {"item": item, "sockets": int(item["sockets"]), "origem": "inv", "indice": idx})
	var custo := int(_secao("soquete").get("custo_broca", 1))
	if not _gastar_broca(custo):
		return _fail("recursos", "Material insuficiente: Broca Estelar")
	item["sockets"] = sockets_antes + 1
	item["gems"] = _gems_restauradas(gems_antes, int(item["sockets"]))
	_gravar_alvo(ref, item)
	_store()
	soquete_aberto.emit(item, int(item["sockets"]))
	gemas_alteradas.emit()
	_avisar_inventario()
	return _ok("Soquete aberto!", {
		"item": item,
		"sockets": int(item["sockets"]),
		"origem": origem,
		"indice": int(ref.get("indice", -1)),
		"slot": str(ref.get("slot", "")),
	})


func pode_encaixar(item: Dictionary, gem_id: String, soquete: int = -1) -> Dictionary:
	if not _eh_equipamento(item):
		return {"ok": false, "msg": "Só equipamentos recebem gema"}
	if not _slot_aceita(item):
		return {"ok": false, "msg": "Este slot não aceita gema"}
	var parsed := parse_gema(gem_id)
	if parsed.is_empty():
		return {"ok": false, "msg": "Gema inválida"}
	var copia := item.duplicate(true)
	normalizar_item(copia)
	var sockets := int(copia.get("sockets", 0))
	var gems: Array = copia.get("gems", [])
	if sockets <= 0:
		return {"ok": false, "msg": "O item não tem soquete aberto"}
	if soquete >= 0:
		if soquete >= sockets:
			return {"ok": false, "msg": "Soquete inválido"}
		if soquete < gems.size() and str(gems[soquete]) != "":
			return {"ok": false, "msg": "Soquete já ocupado"}
		if soquete > gems.size():
			return {"ok": false, "msg": "Abra o soquete anterior antes"}
	elif gems.size() >= sockets:
		return {"ok": false, "msg": "Sem soquete livre"}
	if not bool(_secao("soquete").get("tipos_repetidos_permitidos", true)):
		var tipo := str(parsed["id"])
		for g in gems:
			if str(parse_gema(str(g)).get("id", "")) == tipo:
				return {"ok": false, "msg": "Este item já tem uma gema do mesmo tipo"}
	if quantidade(str(parsed["key"])) < 1:
		return {"ok": false, "msg": "Material insuficiente: %s" % nome_gema(str(parsed["key"]))}
	return {"ok": true, "msg": "Pronto para encaixar", "key": str(parsed["key"])}


func encaixar(item_index: int, gem_id: String, soquete: int = -1) -> Dictionary:
	return encaixar_alvo({"origem": "inv", "indice": item_index}, gem_id, soquete)


func encaixar_eq(slot: String, gem_id: String, soquete: int = -1) -> Dictionary:
	return encaixar_alvo({"origem": "eq", "slot": slot}, gem_id, soquete)


func encaixar_alvo(alvo: Dictionary, gem_id: String, soquete: int = -1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	garantir_estado()
	var ref := _resolver_alvo(alvo)
	if ref.is_empty():
		return _fail("item", "Item inválido")
	var item: Dictionary = ref["item"]
	normalizar_item(item)
	var check := pode_encaixar(item, gem_id, soquete)
	if not bool(check.get("ok", false)):
		return _fail("gema", str(check.get("msg", "Não foi possível encaixar")))
	var parsed := parse_gema(gem_id)
	var key := str(parsed["key"])
	var store_on_item := str(parsed["id"]) if int(parsed.get("grau", 1)) <= 1 else key
	var gems: Array = item.get("gems", [])
	var idx_soquete := soquete
	if idx_soquete < 0:
		idx_soquete = gems.size()
	if idx_soquete == gems.size():
		gems.append(store_on_item)
	elif idx_soquete < gems.size():
		gems[idx_soquete] = store_on_item
	else:
		return _fail("soquete", "Soquete inválido")
	_alterar_qtd(key, -1)
	item["gems"] = gems
	_gravar_alvo(ref, item)
	_store()
	gema_encaixada.emit(item, store_on_item, idx_soquete)
	gemas_alteradas.emit()
	_avisar_inventario()
	return _ok("Gema encaixada!", {
		"item": item,
		"gem": store_on_item,
		"key": key,
		"soquete": idx_soquete,
	})


func custo_remocao() -> Dictionary:
	load_data()
	var cfg := _secao("remocao")
	var mats: Dictionary = cfg.get("custo_materiais", {}) if cfg.get("custo_materiais", {}) is Dictionary else {}
	return {
		"ouro": maxi(0, int(cfg.get("custo_ouro", 0))),
		"materiais": mats.duplicate(true),
		"devolve_gema": bool(cfg.get("devolve_gema", true)),
		"chance_quebra": clampf(float(cfg.get("chance_quebra", 0.0)), 0.0, 1.0),
	}


func pode_remover(item: Dictionary, soquete: int = -1) -> Dictionary:
	if not _eh_equipamento(item):
		return {"ok": false, "msg": "Só equipamentos possuem gema"}
	var copia := item.duplicate(true)
	normalizar_item(copia)
	var gems: Array = copia.get("gems", [])
	if gems.is_empty():
		return {"ok": false, "msg": "Nenhuma gema encaixada"}
	var idx := soquete if soquete >= 0 else gems.size() - 1
	if idx < 0 or idx >= gems.size():
		return {"ok": false, "msg": "Soquete inválido"}
	var custo := custo_remocao()
	if int(custo.get("ouro", 0)) > 0 and not _pode_pagar_ouro(int(custo["ouro"])):
		return {"ok": false, "msg": "Ouro insuficiente (%d)" % int(custo["ouro"])}
	var mats: Dictionary = custo.get("materiais", {})
	for k in mats:
		if _mat_count(str(k)) < int(mats[k]):
			return {"ok": false, "msg": "Material insuficiente: %s" % str(k)}
	return {"ok": true, "msg": "Pronto para remover", "gem": str(gems[idx]), "soquete": idx}


func remover(item_index: int, soquete: int = -1) -> Dictionary:
	return remover_alvo({"origem": "inv", "indice": item_index}, soquete)


func remover_eq(slot: String, soquete: int = -1) -> Dictionary:
	return remover_alvo({"origem": "eq", "slot": slot}, soquete)


func remover_alvo(alvo: Dictionary, soquete: int = -1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	garantir_estado()
	var ref := _resolver_alvo(alvo)
	if ref.is_empty():
		return _fail("item", "Item inválido")
	var item: Dictionary = ref["item"]
	normalizar_item(item)
	var check := pode_remover(item, soquete)
	if not bool(check.get("ok", false)):
		return _fail("gema", str(check.get("msg", "Não foi possível remover")))
	var gems: Array = item.get("gems", [])
	var idx := int(check.get("soquete", gems.size() - 1))
	var gid := str(gems[idx])
	var parsed := parse_gema(gid)
	var key := str(parsed.get("key", gid)) if not parsed.is_empty() else gid
	var custo := custo_remocao()
	if not _pagar_remocao(custo):
		return _fail("recursos", "Não foi possível pagar a remoção")
	gems.remove_at(idx)
	item["gems"] = gems
	var quebrou := _rolar_quebra(float(custo.get("chance_quebra", 0.0)))
	var devolveu := bool(custo.get("devolve_gema", true)) and not quebrou
	if devolveu:
		_alterar_qtd(key, 1)
	_gravar_alvo(ref, item)
	_store()
	gema_removida.emit(item, gid, idx)
	gemas_alteradas.emit()
	_avisar_inventario()
	var msg := "Gema removida!"
	if quebrou:
		msg = "A gema quebrou na remoção"
	elif not devolveu:
		msg = "Gema removida e não devolvida"
	return _ok(msg, {
		"item": item,
		"gem": gid,
		"key": key,
		"soquete": idx,
		"devolvida": devolveu,
		"quebrou": quebrou,
	})


func trocar(item_index: int, soquete: int, gem_id: String) -> Dictionary:
	return trocar_alvo({"origem": "inv", "indice": item_index}, soquete, gem_id)


func trocar_eq(slot: String, soquete: int, gem_id: String) -> Dictionary:
	return trocar_alvo({"origem": "eq", "slot": slot}, soquete, gem_id)


func trocar_alvo(alvo: Dictionary, soquete: int, gem_id: String) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	garantir_estado()
	var ref := _resolver_alvo(alvo)
	if ref.is_empty():
		return _fail("item", "Item inválido")
	var item: Dictionary = ref["item"]
	normalizar_item(item)
	var gems: Array = item.get("gems", [])
	if soquete < 0 or soquete >= gems.size():
		return _fail("soquete", "Soquete inválido para troca")
	var parsed_nova := parse_gema(gem_id)
	if parsed_nova.is_empty():
		return _fail("gema", "Gema inválida")
	var atual := str(gems[soquete])
	var parsed_atual := parse_gema(atual)
	var key_atual := str(parsed_atual.get("key", atual))
	var key_nova := str(parsed_nova["key"])
	if key_atual == key_nova:
		return _fail("gema", "A gema nova é igual à que já está no soquete")
	if quantidade(key_nova) < 1:
		return _fail("recursos", "Material insuficiente: %s" % nome_gema(key_nova))
	var custo := custo_remocao()
	if not _pagar_remocao(custo):
		return _fail("recursos", "Não foi possível pagar a troca")
	var quebrou := _rolar_quebra(float(custo.get("chance_quebra", 0.0)))
	if bool(custo.get("devolve_gema", true)) and not quebrou:
		_alterar_qtd(key_atual, 1)
	_alterar_qtd(key_nova, -1)
	var store_on_item := str(parsed_nova["id"]) if int(parsed_nova.get("grau", 1)) <= 1 else key_nova
	gems[soquete] = store_on_item
	item["gems"] = gems
	_gravar_alvo(ref, item)
	_store()
	gema_removida.emit(item, atual, soquete)
	gema_encaixada.emit(item, store_on_item, soquete)
	gemas_alteradas.emit()
	_avisar_inventario()
	return _ok("Gema trocada!", {
		"item": item,
		"saiu": atual,
		"entrou": store_on_item,
		"soquete": soquete,
		"devolvida": bool(custo.get("devolve_gema", true)) and not quebrou,
		"quebrou": quebrou,
	})


func pode_fundir(gem_id: String, quantidade_fusoes: int = 1) -> Dictionary:
	var parsed := parse_gema(gem_id)
	if parsed.is_empty():
		return {"ok": false, "msg": "Gema inválida"}
	if quantidade_fusoes <= 0:
		return {"ok": false, "msg": "Quantidade inválida"}
	var grau := int(parsed.get("grau", 1))
	if grau >= grau_max():
		return {"ok": false, "msg": "Gema já está no grau máximo"}
	var precisa := fusao_quantidade() * quantidade_fusoes
	var key := str(parsed["key"])
	var tem := quantidade(key)
	if tem < precisa:
		return {"ok": false, "msg": "Precisa de %d× %s (possui %d)" % [precisa, nome_gema(key), tem]}
	var ouro := int(_secao("fusao").get("custo_ouro", 0)) * quantidade_fusoes
	if ouro > 0 and not _pode_pagar_ouro(ouro):
		return {"ok": false, "msg": "Ouro insuficiente (%d)" % ouro}
	return {"ok": true, "msg": "Pronto para fundir", "de": key, "para": chave_armazenamento(str(parsed["id"]), grau + 1)}


func fundir(gem_id: String, quantidade_fusoes: int = 1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	garantir_estado()
	var check := pode_fundir(gem_id, quantidade_fusoes)
	if not bool(check.get("ok", false)):
		return _fail("fusao", str(check.get("msg", "Não foi possível fundir")))
	var parsed := parse_gema(gem_id)
	var grau := int(parsed.get("grau", 1))
	var de := str(parsed["key"])
	var para := chave_armazenamento(str(parsed["id"]), grau + 1)
	var precisa := fusao_quantidade() * quantidade_fusoes
	var ouro := int(_secao("fusao").get("custo_ouro", 0)) * quantidade_fusoes
	if ouro > 0 and not _gastar_ouro(ouro, "gema_fusao"):
		return _fail("recursos", "Ouro insuficiente (%d)" % ouro)
	_alterar_qtd(de, -precisa)
	_alterar_qtd(para, quantidade_fusoes)
	_store()
	gemas_fundidas.emit(de, para, quantidade_fusoes)
	gemas_alteradas.emit()
	_avisar_inventario()
	return _ok("Fundiu %d× %s → %d× %s" % [precisa, nome_gema(de), quantidade_fusoes, nome_gema(para)], {
		"produzidas": quantidade_fusoes,
		"consumidas": precisa,
		"de": de,
		"para": para,
	})


func fundir_lote(gem_id: String) -> Dictionary:
	var parsed := parse_gema(gem_id)
	if parsed.is_empty():
		return _fail("gema", "Gema inválida")
	var qtd := int(quantidade(str(parsed["key"])) / fusao_quantidade())
	if qtd <= 0:
		return _fail("recursos", "Material insuficiente: precisa de %d× %s" % [fusao_quantidade(), nome_gema(str(parsed["key"]))])
	return fundir(str(parsed["key"]), qtd)


func fundir_ate_grau_max(tipo_ou_chave: String) -> Dictionary:
	var parsed := parse_gema(tipo_ou_chave)
	if parsed.is_empty():
		return _fail("gema", "Gema inválida")
	var tipo := str(parsed["id"])
	var produzidas: Dictionary = {}
	var passos: Array = []
	var alguma := false
	for g in range(grau_min(), grau_max()):
		var key := chave_armazenamento(tipo, g)
		var qtd := int(quantidade(key) / fusao_quantidade())
		if qtd <= 0:
			continue
		var res := fundir(key, qtd)
		if bool(res.get("success", false)):
			alguma = true
			produzidas[str(res.get("para", ""))] = int(res.get("produzidas", 0))
			passos.append(res)
	if not alguma:
		return _fail("recursos", "Não há gemas suficientes para fundir até o grau %d" % grau_max())
	return _ok("Fusão em lote concluída até o grau máximo possível", {
		"tipo": tipo,
		"produzidas": produzidas,
		"passos": passos,
		"inventario": inventario(),
	})


func bonus_item(item: Dictionary) -> Dictionary:
	var stats_mult: Dictionary = {}
	var combate: Dictionary = {}
	var detalhes: Array = []
	if item.get("gems", null) is Array:
		for g in item["gems"]:
			var info := bonus_gema(str(g))
			if info.is_empty():
				continue
			detalhes.append(info)
			var stats: Dictionary = info.get("stats", {})
			for k in stats:
				stats_mult[str(k)] = float(stats_mult.get(str(k), 0.0)) + float(stats[k])
			var comb: Dictionary = info.get("combate", {})
			for k in comb:
				combate[str(k)] = float(combate.get(str(k), 0.0)) + float(comb[k])
	return {
		"stats": stats_mult,
		"combate": combate,
		"gems": detalhes,
		"sockets": int(item.get("sockets", 0)),
	}


func stats_efetivos(item: Dictionary, stats_base: Dictionary = {}) -> Dictionary:
	var stats: Dictionary = {}
	if not stats_base.is_empty():
		stats = stats_base.duplicate(true)
	elif item.get("stats", null) is Dictionary:
		stats = (item["stats"] as Dictionary).duplicate(true)
	if item.get("gems", null) is Array:
		for g in item["gems"]:
			var info := bonus_gema(str(g))
			if info.is_empty():
				continue
			var stat := str(info.get("stat", ""))
			var bonus := float(info.get("bonus", 0.0))
			if stat == "" or bonus == 0.0:
				continue
			var cur := float(stats.get(stat, 0))
			stats[stat] = int(roundf(cur * (1.0 + bonus))) if cur >= 1.0 else cur + bonus
	return stats


func bonus_personagem(equipados: Dictionary = {}) -> Dictionary:
	var eq := equipados
	if eq.is_empty():
		var save := _save()
		if save != null and save.save_data.get("eq", null) is Dictionary:
			eq = save.save_data["eq"]
		else:
			var eqsys := _node("EquipSys")
			if eqsys != null and eqsys.get("equipped") is Dictionary:
				eq = eqsys.equipped
	var stats_totais: Dictionary = {}
	var combate: Dictionary = {}
	var por_slot: Dictionary = {}
	var gems_lista: Array = []
	for slot in eq:
		var item: Variant = eq[slot]
		if not (item is Dictionary) or not _eh_equipamento(item):
			continue
		var efetivos := stats_efetivos(item)
		por_slot[str(slot)] = {
			"stats": efetivos,
			"bonus": bonus_item(item),
		}
		for k in efetivos:
			stats_totais[str(k)] = float(stats_totais.get(str(k), 0.0)) + float(efetivos[k])
		var b := bonus_item(item)
		var comb: Dictionary = b.get("combate", {})
		for k in comb:
			combate[str(k)] = float(combate.get(str(k), 0.0)) + float(comb[k])
		if item.get("gems", null) is Array:
			for g in item["gems"]:
				gems_lista.append(str(g))
	return {
		"stats": stats_totais,
		"combate": combate,
		"por_slot": por_slot,
		"gems": gems_lista,
	}


func listar_gems_personagem() -> Array[String]:
	var bonus := bonus_personagem()
	var out: Array[String] = []
	for g in bonus.get("gems", []):
		out.append(str(g))
	return out


func proteger_apos_forja() -> void:
	# Reaplica chaves graduadas caso o ForgeSys da integração as tenha descartado.
	garantir_estado()
	_store()


# ---------------------------------------------------------------- interno

func _indexar_catalogo() -> void:
	catalogo = {}
	tipos = {}
	if data.get("tipos", null) is Dictionary:
		tipos = data["tipos"]
	if data.get("gemas", null) is Dictionary:
		for k in data["gemas"]:
			var row: Variant = data["gemas"][k]
			if row is Dictionary:
				catalogo[str(k)] = row
	if catalogo.is_empty():
		_load_fallback()
		if data.get("gemas", null) is Dictionary:
			for k in data["gemas"]:
				var row2: Variant = data["gemas"][k]
				if row2 is Dictionary:
					catalogo[str(k)] = row2


func _load_fallback() -> void:
	data = {
		"tipos_base": FALLBACK_TIPOS.duplicate(),
		"grau_min": 1,
		"grau_max": 5,
		"soquete": {"max_por_item": 2, "custo_broca": 1, "slots_aceitam": FALLBACK_SLOTS.duplicate(), "tipos_repetidos_permitidos": true, "aceita_slot_desconhecido": true},
		"remocao": {"devolve_gema": true, "custo_ouro": 0, "custo_materiais": {}, "chance_quebra": 0.0},
		"fusao": {"quantidade": 3, "grau_max": 5, "custo_ouro": 0},
		"bonus_por_grau": {
			"dragao": [0.08, 0.12, 0.16, 0.20, 0.24],
			"fenix": [0.10, 0.15, 0.20, 0.25, 0.30],
			"tartaruga": [0.06, 0.10, 0.14, 0.18, 0.22],
			"furia": [0.05, 0.08, 0.11, 0.14, 0.17],
		},
		"gemas": {},
	}
	var nomes := {
		"dragao": "Gema do Dragão",
		"fenix": "Gema da Fênix",
		"tartaruga": "Gema da Tartaruga",
		"furia": "Gema da Fúria",
	}
	var stats := {"dragao": "atk", "fenix": "atk", "tartaruga": "def", "furia": "crit"}
	for tipo in FALLBACK_TIPOS:
		var tabela: Array = data["bonus_por_grau"][tipo]
		for g in range(1, 6):
			var key := tipo if g == 1 else (tipo + "_maior" if g == 2 else "%s_%d" % [tipo, g])
			var bonus := float(tabela[g - 1])
			data["gemas"][key] = {
				"id": key,
				"chave": key,
				"tipo_id": tipo,
				"grau": g,
				"nome": str(nomes[tipo]) if g == 1 else ("%s Maior" % str(nomes[tipo]) if g == 2 else "%s Grau %d" % [str(nomes[tipo]), g]),
				"stat": str(stats[tipo]),
				"bonus": bonus,
				"stats": {str(stats[tipo]): bonus},
				"combate": {},
			}


func _secao(nome: String) -> Dictionary:
	load_data()
	var raw: Variant = data.get(nome, {})
	return raw if raw is Dictionary else {}


func _eh_equipamento(item: Variant) -> bool:
	if not (item is Dictionary):
		return false
	return str(item.get("slot", "")).strip_edges() != ""


func _slot_canonico(slot: String) -> String:
	var s := slot.strip_edges().to_lower()
	var aliases: Variant = _secao("soquete").get("aliases_slot", {})
	if aliases is Dictionary and aliases.has(s):
		return str(aliases[s])
	return s


func _slot_aceita(item: Dictionary) -> bool:
	var slot := _slot_canonico(str(item.get("slot", "")))
	if slot == "":
		return false
	var lista: Variant = _secao("soquete").get("slots_aceitam", FALLBACK_SLOTS)
	if lista is Array:
		for s in lista:
			if str(s) == slot:
				return true
	return bool(_secao("soquete").get("aceita_slot_desconhecido", true))


func _resolver_alvo(alvo: Dictionary) -> Dictionary:
	var origem := str(alvo.get("origem", "inv"))
	if origem == "eq":
		return _item_eq(str(alvo.get("slot", "")))
	return _item_inv(int(alvo.get("indice", alvo.get("item_index", -1))))


func _item_inv(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return {}
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {}
	var item: Variant = inv[item_index]
	if not _eh_equipamento(item):
		return {}
	normalizar_item(item)
	inv[item_index] = item
	return {"origem": "inv", "indice": item_index, "item": item}


func _item_eq(slot: String) -> Dictionary:
	var save := _save()
	if save == null:
		return {}
	var canon := _slot_canonico(slot)
	var eq: Dictionary = save.save_data.get("eq", {})
	var chave := slot
	if not eq.has(chave) and eq.has(canon):
		chave = canon
	if not eq.has(chave):
		return {}
	var item: Variant = eq[chave]
	if not _eh_equipamento(item):
		return {}
	normalizar_item(item)
	eq[chave] = item
	return {"origem": "eq", "slot": chave, "item": item}


func _gravar_alvo(ref: Dictionary, item: Dictionary) -> void:
	var save := _save()
	if save == null:
		return
	if str(ref.get("origem", "")) == "eq":
		var slot := str(ref.get("slot", ""))
		save.save_data["eq"][slot] = item
		var eqsys := _node("EquipSys")
		if eqsys != null and eqsys.get("equipped") is Dictionary:
			eqsys.equipped[slot] = item
		return
	var idx := int(ref.get("indice", -1))
	if idx >= 0 and idx < save.save_data["inv"].size():
		save.save_data["inv"][idx] = item


func _restaurar_gems_inv(item_index: int, gems_antes: Array) -> void:
	var save := _save()
	if save == null:
		return
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return
	var item: Variant = inv[item_index]
	if not (item is Dictionary):
		return
	item["gems"] = _gems_restauradas(gems_antes, int(item.get("sockets", 0)))
	inv[item_index] = item


func _gems_restauradas(gems_antes: Array, sockets: int) -> Array:
	var gems: Array = []
	for g in gems_antes:
		var parsed := parse_gema(str(g))
		if parsed.is_empty():
			continue
		var grau := int(parsed.get("grau", 1))
		gems.append(str(parsed["id"]) if grau <= 1 else str(parsed["key"]))
	while gems.size() > sockets:
		gems.pop_back()
	return gems


func _alterar_qtd(key: String, delta: int) -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	var bag: Dictionary = save.save_data["gem"]
	bag[key] = maxi(0, int(bag.get(key, 0)) + delta)


func _brocas() -> int:
	return _mat_count("broca")


func _mat_count(mat_id: String) -> int:
	var save := _save()
	if save == null:
		return 0
	return maxi(0, int(save.save_data.get("mat", {}).get(mat_id, 0)))


func _gastar_broca(qtd: int) -> bool:
	var save := _save()
	if save == null or qtd <= 0:
		return qtd <= 0
	if _brocas() < qtd:
		return false
	save.save_data["mat"]["broca"] = _brocas() - qtd
	return true


func _pagar_remocao(custo: Dictionary) -> bool:
	var ouro := int(custo.get("ouro", 0))
	var mats: Dictionary = custo.get("materiais", {}) if custo.get("materiais", {}) is Dictionary else {}
	if ouro > 0 and not _pode_pagar_ouro(ouro):
		return false
	for k in mats:
		if _mat_count(str(k)) < int(mats[k]):
			return false
	if ouro > 0 and not _gastar_ouro(ouro, "gema_remocao"):
		return false
	var save := _save()
	if save == null:
		return false
	for k in mats:
		save.save_data["mat"][str(k)] = _mat_count(str(k)) - int(mats[k])
	return true


func _pode_pagar_ouro(qtd: int) -> bool:
	if qtd <= 0:
		return true
	var eco := _economy()
	if eco != null and eco.has_method("can_afford"):
		return bool(eco.can_afford({"ouro": qtd}))
	var save := _save()
	if save == null:
		return false
	return int(save.save_data.get("ouro", 0)) >= qtd


func _gastar_ouro(qtd: int, motivo: String) -> bool:
	if qtd <= 0:
		return true
	var eco := _economy()
	if eco != null and eco.has_method("spend_many"):
		var res: Dictionary = eco.spend_many({"ouro": qtd}, motivo)
		return bool(res.get("ok", false))
	var save := _save()
	if save == null:
		return false
	if int(save.save_data.get("ouro", 0)) < qtd:
		return false
	save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - qtd
	return true


func _rolar_quebra(chance: float) -> bool:
	if chance <= 0.0:
		return false
	var roll := _quebra_forcada if _quebra_forcada >= 0.0 else _rng.randf()
	return roll < chance


func _save() -> Node:
	if _save_override != null:
		return _save_override
	return _node("SaveManager")


func _economy() -> Node:
	if _economy_override != null:
		return _economy_override
	return _node("EconomyManager")


func _forge() -> Node:
	if _forge_override != null:
		return _forge_override
	return _node("ForgeSys")


func _node(nome: String) -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/" + nome)
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null and arvore.root != null:
		return arvore.root.get_node_or_null(nome)
	return null


func _store() -> void:
	var save := _save()
	if save != null and save.has_method("store"):
		save.store()


func _avisar_inventario() -> void:
	var inv := _node("InventorySys")
	if inv != null and inv.has_signal("inventory_changed"):
		inv.inventory_changed.emit()
	var forge := _forge()
	if forge != null and forge.has_signal("materials_changed"):
		forge.materials_changed.emit()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _ok(msg: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": true, "success": true, "msg": msg}
	for k in extra:
		out[k] = extra[k]
	return out


func _fail(reason: String, msg: String) -> Dictionary:
	falha.emit(reason, msg)
	return {"ok": false, "success": false, "msg": msg, "reason": reason}
