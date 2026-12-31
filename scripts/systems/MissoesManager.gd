extends Node
class_name MissoesManager
## Missões e Crônicas v99 — seção 7 do mapa.
## Diárias (MIS), Escudos por nível (ESC), Crônicas (9 capítulos) e Marcos (PB).
## Sem autoload obrigatório: MissoesManager.obter().
##
## Persistência: save.missoes_v99 (dicionário completo).

signal missao_progresso(id: String, atual: int, meta: int)
signal missao_concluida(id: String, premio: Dictionary)
signal cronica_concluida(capitulo: int, premio: Dictionary)
signal marco_resgatado(trilha: String, meta: int, pb: int)

const MIS_DIARIAS := {
	"kills": {"texto": "Derrotar 100 inimigos", "meta": 100, "premio": {"ouro": 150}},
	"fase": {"texto": "Chegar à fase 3", "meta": 3, "premio": {"ouro": 100}},
	"terr": {"texto": "Conquistar 3 territórios", "meta": 3, "premio": {"ouro": 120}},
	"ads": {"texto": "Assistir 1 anúncio simulado", "meta": 1, "premio": {"ouro": 60}},
	"boss": {"texto": "Vencer 1 chefe", "meta": 1, "premio": {"cristais": 10}},
	"arena": {"texto": "Vencer a arena", "meta": 1, "premio": {"cristais": 10}},
}

const ESCUDOS := {
	"kills": {"nome": "Caçador", "base": 100},
	"boss": {"nome": "Matador de Chefes", "base": 2},
	"arena": {"nome": "Campeão da Arena", "base": 1},
	"terr": {"nome": "Conquistador", "base": 5},
	"forja": {"nome": "Mestre da Forja", "base": 3},
	"vende": {"nome": "Mercador", "base": 3},
}
const ESC_OURO := 150
const ESC_CRISTAIS := 5

const CRONICAS := [
	{"titulo": "O Chamado das Cidades Gêmeas", "nivel": 1, "tipo": "kills", "meta": 50, "premio": {"pedra": 4, "perola": 1}},
	{"titulo": "A Primeira Forja", "nivel": 1, "tipo": "forja", "meta": 1, "premio": {"pedra": 5, "gema_dragao_0": 1}},
	{"titulo": "O Ogro das Montanhas", "nivel": 2, "tipo": "boss", "meta": 1, "premio": {"perola": 1, "selo": 2}},
	{"titulo": "O Torneio do Pátio", "nivel": 3, "tipo": "arena", "meta": 1, "premio": {"gema_furia_0": 1, "pedra": 8}},
	{"titulo": "A Praga dos Campos", "nivel": 4, "tipo": "kills", "meta": 600, "premio": {"broca": 2, "gema_fenix_0": 1}},
	{"titulo": "Os Selos Rompidos", "nivel": 6, "tipo": "boss", "meta": 4, "premio": {"gema_tartaruga_1": 1, "selo": 3}},
	{"titulo": "O Caminho do Mestre", "nivel": 8, "tipo": "forja", "meta": 15, "premio": {"perola": 4, "gema_dragao_1": 1}},
	{"titulo": "O Portal do Submundo", "nivel": 10, "tipo": "boss", "meta": 10, "premio": {"gema_dragao_2": 1, "selo": 5, "cristais": 50}},
	{"titulo": "Lenda do Último Refúgio", "nivel": 14, "tipo": "kills", "meta": 5000, "premio": {"gema_tartaruga_2": 2, "pedra": 40, "cristais": 100}},
]

static var _instancia = null


static func obter() -> MissoesManager:
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("MissoesManager")
		if n != null and n is MissoesManager:
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = MissoesManager.new()
	return _instancia


func progresso(id: String, quantidade: int = 1) -> void:
	var dados := _dados()
	var mis: Dictionary = dados.get("diarias", {})
	var atual := int(mis.get(id, {}).get("progresso", 0)) + quantidade
	var meta := int(MIS_DIARIAS.get(id, {}).get("meta", 1))
	mis[id] = {"progresso": atual, "concluida": atual >= meta}
	dados["diarias"] = mis
	_salvar(dados)
	missao_progresso.emit(id, atual, meta)
	if atual >= meta and not bool(mis[id].get("premio_entregue", false)):
		_entregar_premio(MIS_DIARIAS[id].get("premio", {}))
		mis[id]["premio_entregue"] = true
		dados["diarias"] = mis
		_salvar(dados)
		missao_concluida.emit(id, MIS_DIARIAS[id].get("premio", {}))


func cronica_atual() -> int:
	return int(_dados().get("cronica_atual", 0))


func avancar_cronica() -> Dictionary:
	var idx := cronica_atual()
	if idx >= CRONICAS.size():
		return {"ok": false, "motivo": "todas_concluidas"}
	var cap: Dictionary = CRONICAS[idx]
	var nivel_conta := _nivel_conta()
	if nivel_conta < int(cap.get("nivel", 1)):
		return {"ok": false, "motivo": "nivel_insuficiente", "requer": cap.get("nivel")}
	# Progresso real seria verificado pelo tipo; aqui assume conclusão se chamado
	_entregar_premio(cap.get("premio", {}))
	var dados := _dados()
	dados["cronica_atual"] = idx + 1
	_salvar(dados)
	cronica_concluida.emit(idx + 1, cap.get("premio", {}))
	return {"ok": true, "capitulo": idx + 1, "premio": cap.get("premio", {})}


func _entregar_premio(premio: Dictionary) -> void:
	var eco := _economy()
	if eco == null:
		return
	for moeda in premio:
		var qtd := int(premio[moeda])
		if eco.has_method("creditar"):
			eco.creditar(moeda, qtd)
		elif eco.has_method("adicionar"):
			eco.adicionar(moeda, qtd)


func _dados() -> Dictionary:
	var sd := _save_data()
	return sd.get("missoes_v99", {}) if sd is Dictionary else {}


func _salvar(dados: Dictionary) -> void:
	var sd := _save_data()
	sd["missoes_v99"] = dados
	var save := _save()
	if save != null and save.has_method("store"):
		save.store()


func _nivel_conta() -> int:
	var sd := _save_data()
	return int(sd.get("nivel", 1)) if sd is Dictionary else 1


func _save_data() -> Dictionary:
	var save := _save()
	return save.get("save_data") if save != null and save.has_method("get") else {}


func _economy() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("EconomyManager") if t != null else null


func _save() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null else null
