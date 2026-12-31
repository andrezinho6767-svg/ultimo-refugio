extends Node
## Poder de Batalha v99 — seção 8.1 do mapa.
## Fórmula poderHeroi com pesos exatos e teto de 50.000.000.
## Sem autoload obrigatório: PoderBatalha.obter().
##
## Persistência: save.poder (int).

signal poder_mudou(novo: int, antigo: int)

const TETO := 50000000
const PESOS := {
	"mais": 65,
	"qualidade": 10,
	"grau_gema": 7,
	"nivel": 6,
	"arvore": 4,
	"bonus": 8,
}
const NIVEL_MAX := 100
const ARVORE_MAX := 90
const BONUS_REFERENCIA := 2000

static var _instancia = null


static func obter():
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("PoderBatalha")
		if n != null and n.get_script() == load("res://scripts/systems/PoderBatalha.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/PoderBatalha.gd").new()
	return _instancia


func calcular(_save_ref: Node = null) -> int:
	var valores := _coletar_valores()
	var soma_peso := 0.0
	var soma_ponderada := 0.0
	for k in PESOS:
		var p := float(PESOS[k])
		soma_peso += p
		soma_ponderada += p * float(valores.get(k, 0.0))
	var normalizado := soma_ponderada / soma_peso if soma_peso > 0 else 0.0
	var poder := int(round(1 + 49999999 * normalizado))
	return mini(TETO, maxi(1, poder))


func atualizar_e_salvar() -> int:
	var antigo := _poder_salvo()
	var novo := calcular()
	if novo != antigo:
		_salvar(novo)
		poder_mudou.emit(novo, antigo)
	return novo


func _coletar_valores() -> Dictionary:
	return {
		"mais": _media_mais(),
		"qualidade": _media_qualidade(),
		"grau_gema": _media_grau(),
		"nivel": minf(1.0, float(_nivel()) / float(NIVEL_MAX)),
		"arvore": minf(1.0, float(_soma_arvore()) / float(ARVORE_MAX)),
		"bonus": minf(1.0, float(_bonus_atributos()) / float(BONUS_REFERENCIA)),
	}


func _media_mais() -> float:
	var eq := _eq()
	if eq.is_empty():
		return 0.0
	var soma := 0.0
	var count := 0
	for slot in eq:
		var item: Dictionary = eq[slot] if eq[slot] is Dictionary else {}
		var plus := float(item.get("plus", item.get("forge", 0)))
		soma += pow(plus / 20.0, 1.5)
		count += 1
	return soma / float(count) if count > 0 else 0.0


func _media_qualidade() -> float:
	var eq := _eq()
	if eq.is_empty():
		return 0.0
	var soma := 0.0
	var count := 0
	for slot in eq:
		var item: Dictionary = eq[slot] if eq[slot] is Dictionary else {}
		var r := float(item.get("raridade_idx", item.get("r", 0)))
		var evo := float(item.get("evo", 0))
		soma += (r + evo) / 8.0
		count += 1
	return minf(1.0, soma / float(count)) if count > 0 else 0.0


func _media_grau() -> float:
	var eq := _eq()
	if eq.is_empty():
		return 0.0
	var soma := 0.0
	var count := 0
	for slot in eq:
		var item: Dictionary = eq[slot] if eq[slot] is Dictionary else {}
		var g := float(item.get("grau", 0)) + float(item.get("pd", 0))
		soma += g / 5.0
		count += 1
	return minf(1.0, soma / float(count)) if count > 0 else 0.0


func _nivel() -> int:
	var sd := _save_data()
	return int(sd.get("nivel", 1)) if sd is Dictionary else 1


func _soma_arvore() -> int:
	var arvore: Node = load("res://scripts/systems/ArvoreLinhagem.gd").obter()
	if arvore == null:
		return 0
	var total := 0
	for id in arvore.niveis():
		total += int(arvore.niveis()[id])
	return total


func _bonus_atributos() -> float:
	var arvore: Node = load("res://scripts/systems/ArvoreLinhagem.gd").obter()
	var trajes: Node = load("res://scripts/systems/TrajesManager.gd").obter()
	var soma := 0.0
	if arvore != null:
		for v in arvore.bonus_total().values():
			soma += float(v) * 100.0
	if trajes != null:
		for v in trajes.bonus_ativo().values():
			soma += float(v)
	return soma


func _eq() -> Dictionary:
	var sd := _save_data()
	return sd.get("eq", {}) if sd is Dictionary else {}


func _poder_salvo() -> int:
	var sd := _save_data()
	return int(sd.get("poder", 0)) if sd is Dictionary else 0


func _salvar(poder: int) -> void:
	var sd := _save_data()
	sd["poder"] = poder
	var save := _save()
	if save != null and save.has_method("store"):
		save.store()


func _save_data() -> Dictionary:
	var save := _save()
	return save.get("save_data") if save != null and save.has_method("get") else {}


func _save() -> Node:
	if _save_override != null:
		return _save_override
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null and t.root != null else null


var config: Dictionary = {
	"pesos": PESOS,
	"teto": TETO,
	"nivel_max": NIVEL_MAX,
	"arvore_max": ARVORE_MAX,
	"bonus_referencia": BONUS_REFERENCIA,
}
var _save_override: Node = null
var _economy_override: Node = null
var _arvore_override: Node = null
var _trajes_override: Node = null
var _auto_store: bool = true
var _dia_override: String = ""
var _poder_mem: int = 0
var _caixa_dia: String = ""
var _caixa_usadas: int = 0


func configurar(save_ref: Node = null, eco_ref: Node = null, arvore_ref: Node = null, trajes_ref: Node = null) -> void:
	_save_override = save_ref
	_economy_override = eco_ref
	_arvore_override = arvore_ref
	_trajes_override = trajes_ref


func set_auto_store(enabled: bool) -> void:
	_auto_store = enabled


func set_dia_override(dia: String) -> void:
	_dia_override = dia


func poder_atual() -> int:
	if _poder_mem > 0:
		return _poder_mem
	return _poder_salvo()


func pb_ganho_vitoria() -> int:
	return 2


func pb_ganho_arena() -> int:
	return 5


func pb_ganho_chefe(poder: int) -> int:
	var t := clampf(float(poder) / float(TETO), 0.0, 1.0)
	return int(round(lerpf(100.0, 2000.0, t)))


func serialize(_save_ref: Node = null) -> int:
	var atual := calcular()
	_poder_mem = atual
	return atual


func deserialize(raw: Variant, save_ref: Node = null) -> void:
	var save := save_ref if save_ref != null else _save()
	var valor := 0
	if raw is int or raw is float:
		valor = int(raw)
	if valor <= 0:
		valor = calcular(save)
	valor = clampi(valor, 1, TETO)
	_poder_mem = valor
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["poder"] = valor


func reset_estado() -> void:
	_poder_mem = 0
	_caixa_dia = ""
	_caixa_usadas = 0
	var save := _save()
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["poder"] = 0


func comprar_caixa_batalha(save_ref: Node = null) -> Dictionary:
	var save := save_ref if save_ref != null else _save()
	var hoje := _dia_override if _dia_override != "" else Time.get_date_string_from_system()
	if _caixa_dia != hoje:
		_caixa_dia = hoje
		_caixa_usadas = 0
	if _caixa_usadas >= 3:
		return {"ok": false, "motivo": "limite_diario"}
	var eco := _economy_override
	if eco == null:
		var t := Engine.get_main_loop() as SceneTree
		eco = t.root.get_node_or_null("EconomyManager") if t != null and t.root != null else null
	if eco != null and eco.has_method("spend"):
		var spend_res: Dictionary = eco.spend("cristais", 20, "caixa_batalha")
		if not bool(spend_res.get("ok", false)):
			return {"ok": false, "motivo": "faltam_cristais"}
	elif save != null and save.get("save_data") is Dictionary:
		if int(save.save_data.get("cristais", 0)) < 20:
			return {"ok": false, "motivo": "faltam_cristais"}
		save.save_data["cristais"] = int(save.save_data.get("cristais", 0)) - 20
	if eco != null and eco.has_method("add"):
		eco.add("pb", 10, "caixa_batalha")
	elif save != null and save.get("save_data") is Dictionary:
		save.save_data["pb"] = int(save.save_data.get("pb", 0)) + 10
	_caixa_usadas += 1
	return {"ok": true, "pb_ganho": 10, "usadas": _caixa_usadas}
