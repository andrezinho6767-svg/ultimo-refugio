extends Node
class_name PoderBatalha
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


static func obter() -> PoderBatalha:
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("PoderBatalha")
		if n != null and n is PoderBatalha:
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = PoderBatalha.new()
	return _instancia


func calcular() -> int:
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
		var r := float(item.get("raridade_idx", 0))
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
	var arvore := ArvoreLinhagem.obter()
	if arvore == null:
		return 0
	var total := 0
	for id in arvore.niveis():
		total += int(arvore.niveis()[id])
	return total


func _bonus_atributos() -> float:
	var arvore := ArvoreLinhagem.obter()
	var trajes := TrajesManager.obter()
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
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null else null
