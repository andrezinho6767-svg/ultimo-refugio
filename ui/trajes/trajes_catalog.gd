extends RefCounted
## Trajes v99 §1.5. Preview local se TrajesManager ainda não existir.

const Bridge := preload("res://ui/bridge/system_bridge.gd")
const Icons := preload("res://ui/icons/IconCatalog.gd")
const Glyphs := preload("res://ui/icons/glyph_icons.gd")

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
			return _with_msg(result, "Compra de %s." % str(row_name(id)))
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
			var packed := _with_msg(result, "Traje %s equipado." % row_name(id))
			packed["combo"] = combo_active(host, id)
			packed["combo_detail"] = combo_detail(host, id)
			return packed
		return {"ok": false, "msg": "TrajesManager.equipar devolveu um resultado inválido."}
	if id != "" and not is_owned(host, id):
		return {"ok": false, "preview": true, "msg": "Compre o traje antes de equipar."}
	preview_equipped = id
	var combo := combo_active(host, id)
	var detail := combo_detail(host, id)
	return {"ok": true, "preview": true, "combo": combo, "combo_detail": detail, "msg": "Preview: %s equipado. %s" % [str(by_id(id).get("nome", id)), detail]}


static func icon_for(id: String) -> Texture2D:
	return Glyphs.traje_icon(id)


static func combo_detail(host: Node, id: String) -> String:
	var state := combo_state(host, id)
	return str(state.get("texto", ""))


static func combo_state(host: Node, id: String) -> Dictionary:
	var save := _save_data(host)
	var classe := str(save.get("classe", "warrior")).to_lower()
	var arma := _equipped_weapon(save)
	var plus := int(arma.get("plus", arma.get("forge", 0)))
	var evolved := _evolved_count(save)
	match id:
		"dragao":
			var ok := classe in ["warrior", "trojan"]
			return {"ok": ok, "texto": "Combo Dragão: classe %s. Precisa Warrior ou Trojan." % classe}
		"jade":
			var ok_j := classe in ["monk", "taoist"]
			return {"ok": ok_j, "texto": "Combo Jade: classe %s. Precisa Monk ou Taoist." % classe}
		"lua":
			var ok_l := classe in ["ninja", "archer"]
			return {"ok": ok_l, "texto": "Combo Lua: classe %s. Precisa Ninja ou Archer." % classe}
		"fenix":
			var ok_f := plus >= 9
			return {"ok": ok_f, "plus": plus, "texto": "Combo Fênix: arma equipada +%d. Precisa +9 ou mais." % plus}
		"celeste":
			var ok_c := evolved >= 3
			return {"ok": ok_c, "evoluidos": evolved, "texto": "Combo Celeste: %d itens evoluídos equipados. Precisa 3 ou mais." % evolved}
		_:
			return {"ok": false, "texto": "Combo desconhecido."}


static func row_name(id: String) -> String:
	return str(by_id(id).get("nome", id))


static func _preview_combo(host: Node, id: String) -> bool:
	return bool(combo_state(host, id).get("ok", false))


static func _save_data(host: Node) -> Dictionary:
	var save := host.get_node_or_null("/root/SaveManager") if host != null else null
	if save == null:
		return {}
	var sd: Variant = save.get("save_data")
	return sd if sd is Dictionary else {}


static func _equipped_weapon(save: Dictionary) -> Dictionary:
	var eq: Variant = save.get("eq", {})
	if not (eq is Dictionary):
		return {}
	var arma: Variant = (eq as Dictionary).get("arma", {})
	return arma if arma is Dictionary else {}


static func _evolved_count(save: Dictionary) -> int:
	var eq: Variant = save.get("eq", {})
	if not (eq is Dictionary):
		return 0
	var count := 0
	for slot in eq:
		var item: Variant = eq[slot]
		if item is Dictionary and int((item as Dictionary).get("evo", 0)) > 0:
			count += 1
	return count


static func _with_msg(result: Dictionary, fallback: String) -> Dictionary:
	var packed := result.duplicate(true)
	if str(packed.get("msg", "")) == "":
		if bool(packed.get("ok", false)):
			packed["msg"] = fallback
		else:
			packed["msg"] = "TrajesManager recusou: %s." % str(packed.get("motivo", "sem motivo"))
	return packed
