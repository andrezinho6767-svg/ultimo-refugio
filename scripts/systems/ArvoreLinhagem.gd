extends Node
## Árvore da Linhagem v99 — seção 8.2 do mapa.
## Custo 5×(L+1) PB por nível. Nós com pais, nível máx e bônus por nível.
## Sem autoload obrigatório: ArvoreLinhagem.obter().
##
## Persistência: save.arvore_linhagem (dicionário de níveis por nó).

signal no_atualizado(id: String, nivel: int)
signal falta_pb(necessario: int, atual: int)

const NOS := {
	"raiz": {"nome": "Sobrevivente", "pai": "", "max": 10, "ganho": 0.02, "atributo": "hp"},
	"forca": {"nome": "Força", "pai": "raiz", "max": 10, "ganho": 0.03, "atributo": "dmg"},
	"vigor": {"nome": "Vigor", "pai": "raiz", "max": 10, "ganho": 0.04, "atributo": "hp"},
	"agil": {"nome": "Agilidade", "pai": "raiz", "max": 10, "ganho": 0.02, "atributo": "v"},
	"olho": {"nome": "Precisão", "pai": "forca", "max": 10, "ganho": 0.01, "atributo": "crit"},
	"furia": {"nome": "Fúria", "pai": "forca", "max": 10, "ganho": 0.05, "atributo": "critx"},
	"cura": {"nome": "Cura", "pai": "vigor", "max": 5, "ganho": 0.4, "atributo": "regen"},
	"pele": {"nome": "Fortaleza", "pai": "vigor", "max": 10, "ganho": 0.03, "atributo": "hp"},
	"passo": {"nome": "Passo leve", "pai": "agil", "max": 5, "ganho": 0.02, "atributo": "v"},
	"mira": {"nome": "Golpe certo", "pai": "agil", "max": 10, "ganho": 0.02, "atributo": "dmg"},
}

static var _instancia = null


static func obter():
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("ArvoreLinhagem")
		if n != null and n.get_script() == load("res://scripts/systems/ArvoreLinhagem.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/ArvoreLinhagem.gd").new()
	return _instancia


func niveis() -> Dictionary:
	return _dados().duplicate()


func nivel(id: String) -> int:
	return int(_dados().get(id, 0))


func custo_proximo(id: String) -> int:
	var atual := nivel(id)
	return pb_custo_base * (atual + 1)


func pode_upar(id: String) -> Dictionary:
	if id not in NOS:
		return {"ok": false, "motivo": "no_invalido"}
	var no: Dictionary = NOS[id]
	if nivel(id) >= int(no.get("max", 10)):
		return {"ok": false, "motivo": "nivel_maximo"}
	var pai := str(no.get("pai", ""))
	if pai != "" and nivel(pai) <= 0:
		return {"ok": false, "motivo": "pai_nao_desbloqueado"}
	var custo := custo_proximo(id)
	var pb := _pb_atual()
	if pb < custo:
		return {"ok": false, "motivo": "faltam_pb", "necessario": custo, "atual": pb}
	return {"ok": true, "custo": custo}


func upar(id: String) -> Dictionary:
	var check := pode_upar(id)
	if not check.get("ok", false):
		if check.get("motivo") == "faltam_pb":
			falta_pb.emit(int(check.get("necessario", 0)), int(check.get("atual", 0)))
		return check

	var custo := int(check.get("custo", 0))
	_gastar_pb(custo)
	var dados := _dados()
	dados[id] = nivel(id) + 1
	_salvar(dados)
	no_atualizado.emit(id, dados[id])
	return {"ok": true, "id": id, "nivel": dados[id]}


func bonus_total() -> Dictionary:
	var bonus := {}
	for id in NOS:
		var lv := nivel(id)
		if lv <= 0:
			continue
		var no: Dictionary = NOS[id]
		var atr := str(no.get("atributo", ""))
		var ganho := float(no.get("ganho", 0.0)) * lv
		bonus[atr] = float(bonus.get(atr, 0.0)) + ganho
	return bonus


func _dados() -> Dictionary:
	var sd := _save_data()
	return sd.get("arvore_linhagem", {}) if sd is Dictionary else {}


func _salvar(dados: Dictionary) -> void:
	var sd := _save_data()
	sd["arvore_linhagem"] = dados
	var save := _save()
	if _auto_store and save != null and save.has_method("store"):
		save.store()


func _pb_atual() -> int:
	var eco := _economy()
	if eco != null and eco.has_method("get_balance"):
		return int(eco.get_balance("pb"))
	if eco != null and eco.has_method("saldo"):
		return int(eco.saldo("pb"))
	var sd := _save_data()
	return int(sd.get("pb", 0)) if sd is Dictionary else 0


func _gastar_pb(qtd: int) -> void:
	var eco := _economy()
	if eco != null and eco.has_method("spend"):
		eco.spend("pb", qtd, "arvore")
	elif eco != null and eco.has_method("gastar"):
		eco.gastar("pb", qtd, "arvore")
	elif eco != null and eco.has_method("debitar"):
		eco.debitar("pb", qtd)


func _save_data() -> Dictionary:
	var save := _save()
	return save.get("save_data") if save != null and save.has_method("get") else {}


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


var pb_custo_base: int = 5
var _save_override: Node = null
var _economy_override: Node = null
var _auto_store: bool = true


func configurar(save_ref: Node = null, eco_ref: Node = null) -> void:
	_save_override = save_ref
	_economy_override = eco_ref


func set_auto_store(enabled: bool) -> void:
	_auto_store = enabled


func listar_nos() -> Array:
	var out: Array = []
	for id in NOS:
		var row: Dictionary = (NOS[id] as Dictionary).duplicate(true)
		row["id"] = str(id)
		out.append(row)
	return out


func no_def(id: String) -> Dictionary:
	var row: Variant = NOS.get(id, {})
	return (row as Dictionary).duplicate(true) if row is Dictionary else {}


func total_niveis() -> int:
	var total := 0
	for id in niveis():
		total += int(niveis()[id])
	return total


func serialize() -> Dictionary:
	return niveis().duplicate(true)


func deserialize(raw: Variant, save_ref: Node = null) -> void:
	var save := save_ref if save_ref != null else _save()
	var limpo: Dictionary = {}
	if raw is Dictionary:
		for id in raw:
			var key := str(id)
			if not NOS.has(key):
				continue
			var nv: Variant = raw[id]
			if not (nv is int or nv is float):
				continue
			var max_n := int((NOS[key] as Dictionary).get("max", 10))
			var nivel_n := clampi(int(nv), 0, max_n)
			if nivel_n > 0:
				limpo[key] = nivel_n
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["arvore_linhagem"] = limpo


func reset_estado() -> void:
	var save := _save()
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["arvore_linhagem"] = {}
