extends Node
## Trajes v99 — seção 1.5 do mapa.
## 5 trajes com preço em cristais, condição de combo e bônus.
## Sem autoload obrigatório: TrajesManager.obter().
##
## Persistência: save.trajes_desbloqueados (Array) + save.traje_equipado (String).

signal traje_desbloqueado(id: String)
signal traje_equipado(id: String)
signal combo_ativado(id: String, bonus: Dictionary)
signal falta_cristais(necessario: int, atual: int)

const TRAJES := {
	"dragao": {
		"nome": "Traje do Dragão Escarlate",
		"preco": 150,
		"moeda": "cristais",
		"condicao": "classe_warrior_ou_trojan",
		"bonus": {"atk_pct": 0.12},
	},
	"jade": {
		"nome": "Manto de Jade Imperial",
		"preco": 150,
		"moeda": "cristais",
		"condicao": "classe_monk_ou_taoist",
		"bonus": {"vida": 120},
	},
	"lua": {
		"nome": "Vestes da Sombra Lunar",
		"preco": 150,
		"moeda": "cristais",
		"condicao": "classe_ninja_ou_archer",
		"bonus": {"vel": 25, "crit_pct": 0.10},
	},
	"fenix": {
		"nome": "Armadura da Fênix Dourada",
		"preco": 300,
		"moeda": "cristais",
		"condicao": "arma_plus_9_ou_mais",
		"bonus": {"atk_pct": 0.15, "def": 20},
	},
	"celeste": {
		"nome": "Traje do Vazio Celestial",
		"preco": 600,
		"moeda": "cristais",
		"condicao": "tres_itens_evoluidos",
		"bonus": {"atk_pct": 0.25, "vida": 200},
	},
}

static var _instancia = null


static func obter():
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("TrajesManager")
		if n != null and n.get_script() == load("res://scripts/systems/TrajesManager.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/TrajesManager.gd").new()
	return _instancia


func desbloqueados() -> Array:
	var sd := _save_data()
	return sd.get("trajes_desbloqueados", []) if sd is Dictionary else []


func equipado() -> String:
	var sd := _save_data()
	return str(sd.get("traje_equipado", "")) if sd is Dictionary else ""


func pode_comprar(id: String) -> Dictionary:
	var t: Dictionary = TRAJES.get(id, {})
	if t.is_empty():
		return {"ok": false, "motivo": "traje_invalido"}
	if id in desbloqueados():
		return {"ok": false, "motivo": "ja_desbloqueado"}
	var preco := int(t.get("preco", 0))
	var eco := _economy()
	if eco == null:
		return {"ok": false, "motivo": "sem_economia"}
	var cristais := 0
	if eco.has_method("get_balance"):
		cristais = int(eco.get_balance("cristais"))
	elif eco.has_method("saldo"):
		cristais = int(eco.saldo("cristais"))
	if cristais < preco:
		return {"ok": false, "motivo": "faltam_cristais", "necessario": preco, "atual": cristais}
	return {"ok": true, "preco": preco}


func comprar(id: String) -> Dictionary:
	var check := pode_comprar(id)
	if not check.get("ok", false):
		if check.get("motivo") == "faltam_cristais":
			falta_cristais.emit(int(check.get("necessario", 0)), int(check.get("atual", 0)))
		return check

	var preco := int(check.get("preco", 0))
	var eco := _economy()
	if eco != null and eco.has_method("spend"):
		eco.spend("cristais", preco, "traje_" + id)
	elif eco != null and eco.has_method("gastar"):
		eco.gastar("cristais", preco, "traje_" + id)

	var sd := _save_data()
	var lista: Array = sd.get("trajes_desbloqueados", [])
	lista.append(id)
	sd["trajes_desbloqueados"] = lista
	_persist()
	traje_desbloqueado.emit(id)
	return {"ok": true, "id": id}


func equipar(id: String) -> Dictionary:
	if id not in desbloqueados() and id != "":
		return {"ok": false, "motivo": "nao_desbloqueado"}
	var sd := _save_data()
	sd["traje_equipado"] = id
	_persist()
	traje_equipado.emit(id)
	_verificar_combo()
	return {"ok": true, "id": id}


func bonus_ativo(_save_ref: Node = null) -> Dictionary:
	var id := equipado()
	if id == "" or id not in TRAJES:
		return {}
	if not _condicao_satisfeita(id):
		return {}
	return TRAJES[id].get("bonus", {})


func _verificar_combo() -> void:
	var id := equipado()
	if id == "" or not _condicao_satisfeita(id):
		return
	combo_ativado.emit(id, TRAJES[id].get("bonus", {}))


func _condicao_satisfeita(id: String) -> bool:
	var cond := str(TRAJES.get(id, {}).get("condicao", ""))
	var classe := _classe_atual()
	match cond:
		"classe_warrior_ou_trojan":
			return classe in ["warrior", "trojan"]
		"classe_monk_ou_taoist":
			return classe in ["monk", "taoist"]
		"classe_ninja_ou_archer":
			return classe in ["ninja", "archer"]
		"arma_plus_9_ou_mais":
			return _plus_arma() >= 9
		"tres_itens_evoluidos":
			return _itens_evoluidos() >= 3
	return false


func _classe_atual() -> String:
	var sd := _save_data()
	return str(sd.get("classe", "warrior")) if sd is Dictionary else "warrior"


func _plus_arma() -> int:
	var sd := _save_data()
	var eq: Dictionary = sd.get("eq", {}) if sd is Dictionary else {}
	var arma: Dictionary = eq.get("arma", {}) if eq is Dictionary else {}
	return int(arma.get("plus", arma.get("forge", 0)))


func _itens_evoluidos() -> int:
	var sd := _save_data()
	var eq: Dictionary = sd.get("eq", {}) if sd is Dictionary else {}
	var count := 0
	for slot in eq:
		var item: Dictionary = eq[slot] if eq[slot] is Dictionary else {}
		if int(item.get("evo", 0)) > 0:
			count += 1
	return count


func _save_data() -> Dictionary:
	var save := _save()
	if save == null:
		return {}
	return save.get("save_data") if save.has_method("get") else {}


func _persist() -> void:
	var save := _save()
	if _auto_store and save != null and save.has_method("store"):
		save.store()


func _economy() -> Node:
	if _economy_override != null:
		return _economy_override
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("EconomyManager") if t != null and t.root != null else null


func _save() -> Node:
	if _save_override != null:
		return _save_override
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null and t.root != null else null


var _save_override: Node = null
var _economy_override: Node = null
var _auto_store: bool = true


func configurar(save_ref: Node = null, eco_ref: Node = null) -> void:
	_save_override = save_ref
	_economy_override = eco_ref


func set_auto_store(enabled: bool) -> void:
	_auto_store = enabled


func listar_trajes() -> Array:
	var out: Array = []
	for id in TRAJES:
		var row: Dictionary = (TRAJES[id] as Dictionary).duplicate(true)
		row["id"] = str(id)
		out.append(row)
	return out


func traje(id: String) -> Dictionary:
	var row: Variant = TRAJES.get(id, {})
	return (row as Dictionary).duplicate(true) if row is Dictionary else {}


func serialize(_save_ref: Node = null) -> Dictionary:
	return {
		"trajes_desbloqueados": desbloqueados().duplicate(),
		"traje_equipado": equipado(),
	}


func deserialize(lista_raw: Variant, equipado_raw: Variant, save_ref: Node = null) -> void:
	var save := save_ref if save_ref != null else _save()
	var limpos: Array = []
	if lista_raw is Array:
		for item in lista_raw:
			var id := str(item)
			if TRAJES.has(id) and not limpos.has(id):
				limpos.append(id)
	var eq := str(equipado_raw) if equipado_raw is String else ""
	if eq != "" and not limpos.has(eq):
		eq = ""
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["trajes_desbloqueados"] = limpos
		save.save_data["traje_equipado"] = eq


func reset_estado() -> void:
	var save := _save()
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["trajes_desbloqueados"] = []
		save.save_data["traje_equipado"] = ""
