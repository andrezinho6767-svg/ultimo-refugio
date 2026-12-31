extends RefCounted
## Trajes v99 §1.5. Preview local se TrajesManager ainda não existir.

const Bridge := preload("res://ui/bridge/system_bridge.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")

const TRAJES: Array[Dictionary] = [
	{"id": "dragao", "nome": "Traje do Dragão Escarlate", "preco": 150, "combo": "Warrior ou Trojan", "bonus": "+12% atk", "icon": "aprimorar"},
	{"id": "jade", "nome": "Manto de Jade Imperial", "preco": 150, "combo": "Monk ou Taoist", "bonus": "+120 vida", "icon": "jade"},
	{"id": "lua", "nome": "Vestes da Sombra Lunar", "preco": 150, "combo": "Ninja ou Archer", "bonus": "+25 vel +10% crit", "icon": "pular"},
	{"id": "fenix", "nome": "Armadura da Fênix Dourada", "preco": 300, "combo": "Arma equipada +9 ou mais", "bonus": "+15% atk +20 def", "icon": "qualidade"},
	{"id": "celeste", "nome": "Traje do Vazio Celestial", "preco": 600, "combo": "≥3 itens evoluídos equipados", "bonus": "+25% atk +200 vida", "icon": "essencia"},
]

static var preview_owned: Array[String] = []
static var preview_equipped: String = ""


static func by_id(id: String) -> Dictionary:
	for row in TRAJES:
		if str(row.get("id", "")) == id:
			return row
	return TRAJES[0]


static func owned(host: Node) -> Array:
	var mgr := Bridge.trajes()
	if mgr != null and mgr.has_method("desbloqueados"):
		var list: Variant = mgr.call("desbloqueados")
		return list if list is Array else []
	return preview_owned


static func equipped(host: Node) -> String:
	var mgr := Bridge.trajes()
	if mgr != null and mgr.has_method("equipado"):
		return str(mgr.call("equipado"))
	return preview_equipped


static func is_owned(host: Node, id: String) -> bool:
	return id in owned(host)


static func combo_active(host: Node, id: String) -> bool:
	var mgr := Bridge.trajes()
	if mgr != null and mgr.has_method("bonus_ativo") and equipped(host) == id:
		var bonus: Variant = mgr.call("bonus_ativo")
		return bonus is Dictionary and not (bonus as Dictionary).is_empty()
	return equipped(host) == id and _preview_combo(host, id)


static func buy(host: Node, id: String) -> Dictionary:
	var mgr := Bridge.trajes()
	if mgr != null and mgr.has_method("comprar"):
		var result: Variant = mgr.call("comprar", id)
		if result is Dictionary:
			return result
		return {"ok": false, "msg": "TrajesManager.comprar devolveu um resultado inválido."}
	var row := by_id(id)
	if is_owned(host, id):
		return {"ok": false, "preview": true, "msg": "Traje já desbloqueado no preview."}
	if Bridge.crystal_balance(host) < int(row.get("preco", 0)):
		return {"ok": false, "preview": true, "motivo": "faltam_cristais", "msg": "Cristais insuficientes para %s." % str(row.get("nome", id))}
	preview_owned.append(id)
	return {"ok": true, "preview": true, "msg": "Preview: %s desbloqueado. Save intacto até TrajesManager existir." % str(row.get("nome", id))}


static func equip(host: Node, id: String) -> Dictionary:
	var mgr := Bridge.trajes()
	if mgr != null and mgr.has_method("equipar"):
		var result: Variant = mgr.call("equipar", id)
		if result is Dictionary:
			return result
		return {"ok": false, "msg": "TrajesManager.equipar devolveu um resultado inválido."}
	if id != "" and not is_owned(host, id):
		return {"ok": false, "preview": true, "msg": "Compre o traje antes de equipar."}
	preview_equipped = id
	var combo := combo_active(host, id)
	return {"ok": true, "preview": true, "combo": combo, "msg": "Preview: %s equipado.%s" % [str(by_id(id).get("nome", id)), " Combo ativo." if combo else " Combo ainda não satisfeito."]}


static func icon_for(id: String) -> Texture2D:
	var row := by_id(id)
	var tex := Icons.texture_for_material(str(row.get("icon", "pontos")))
	if tex != null:
		return tex
	return Icons.texture_for_material("pontos")


static func _preview_combo(host: Node, id: String) -> bool:
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	var classe := "warrior"
	if save != null:
		classe = str(save.save_data.get("classe", "warrior")).to_lower()
	match id:
		"dragao":
			return classe in ["warrior", "trojan"]
		"jade":
			return classe in ["monk", "taoist"]
		"lua":
			return classe in ["ninja", "archer"]
		_:
			return false
