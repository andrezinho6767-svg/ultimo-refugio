extends Node
class_name SetManager
# Sets v99 — detecta peças equipadas e calcula bônus ativos.
# Limiares 3/5/8. O bônus do limiar é multiplicado pelo mult_evo da peça
# de menor raridade do conjunto.
# Sem autoload: SetManager.obter(). Registro futuro:
#   SetManager="*res://scripts/systems/SetManager.gd"
#
# Persistência: item.set_id (ou item.conjunto) e item.raridade.
# data/sets.json mantém nome/pecas/bonus para a aba Set do lobby.
# Este sistema não consome recurso; sem_recurso existe para a API comum.

signal sucesso(resultado: Dictionary)
signal falha(motivo: String, msg: String, resultado: Dictionary)
signal sem_recurso(custos: Dictionary, faltando: Dictionary)
signal bonus_mudou(bonus: Dictionary)

const Pay := preload("res://scripts/systems/ItemUpgradePay.gd")
const DATA_PATH := "res://data/sets.json"
const LIMIARES_PADRAO: Array[int] = [3, 5, 8]
const MULT_RARIDADE := {
	"comum": 1.0, "incomum": 1.12, "raro": 1.25, "elite": 1.4, "super": 1.55,
	"epico": 1.75, "lendario": 2.0, "divino": 2.3, "celestial": 2.7,
	"ancestral": 3.15, "primordial": 3.65, "transcendente": 2.7, "mitico": 2.3,
}

static var _instancia = null

var data: Dictionary = {}


static func obter():
	var t := Pay.tree()
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("SetManager")
		if n != null and n.get_script() == load("res://scripts/systems/SetManager.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/SetManager.gd").new()
		_instancia.load_data()
	return _instancia


func _init() -> void:
	load_data()


func load_data() -> void:
	data = Pay.read_json(DATA_PATH)
	if data.is_empty():
		push_warning("SetManager: %s ausente" % DATA_PATH)


func set_ids() -> Array:
	var out: Array = []
	for k in data:
		if data[k] is Dictionary and (data[k] as Dictionary).has("nome"):
			out.append(str(k))
	out.sort()
	return out


func def_set(set_id: String) -> Dictionary:
	var row: Variant = data.get(set_id, {})
	return row if row is Dictionary else {}


func _norm(s: String) -> String:
	return s.strip_edges().to_lower()


func set_id_de(item: Dictionary) -> String:
	var marcado := _norm(str(item.get("set_id", item.get("conjunto", ""))))
	if marcado != "" and data.has(marcado):
		return marcado
	var nome := _norm(str(item.get("nome", "")))
	var slot := _norm(str(item.get("slot", "")))
	var iid := _norm(str(item.get("id", "")))
	for sid in set_ids():
		var def := def_set(sid)
		var pecas: Variant = def.get("pecas_ids", [])
		if pecas is Array:
			for p in pecas:
				if not (p is Dictionary):
					continue
				if iid != "" and _norm(str(p.get("id", ""))) == iid:
					return sid
				if nome != "" and _norm(str(p.get("nome", ""))) == nome:
					return sid
				# Nome parcial: "Arma do Dragão Celestial" contém o set se o slot bate.
		if nome.contains(_norm(str(def.get("nome", sid)).replace("set d", "").replace("set da ", "").replace("set do ", ""))):
			if slot != "":
				return sid
	# Fallback por palavra-chave no nome.
	if nome.contains("drag"):
		return "dragao"
	if nome.contains("fenix") or nome.contains("fênix"):
		return "fenix"
	if nome.contains("tartaruga"):
		return "tartaruga"
	return ""


func marcar_peca(item: Dictionary, set_id: String) -> Dictionary:
	if not Pay.is_equipment(item):
		return _emit_falha("item", "Só equipamentos entram em set", {})
	if not data.has(set_id) or not (data[set_id] is Dictionary):
		return _emit_falha("set", "Set desconhecido: %s" % set_id, {})
	item["set_id"] = set_id
	item["conjunto"] = set_id
	var res := {"success": true, "ok": true, "item": item, "set_id": set_id, "msg": "Peça marcada no set %s" % set_id}
	sucesso.emit(res)
	return res


func raridade_id(item: Dictionary) -> String:
	var raw := _norm(str(item.get("raridade", "comum")))
	raw = raw.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o")
	if raw == "transcendente" or bool(item.get("evoluido", false)) and raw == "divino":
		return "celestial" if raw == "transcendente" else raw
	if MULT_RARIDADE.has(raw):
		return raw
	return "comum"


func mult_raridade(item: Dictionary) -> float:
	if item.has("mult_evo"):
		return float(item.get("mult_evo", 1.0))
	return float(MULT_RARIDADE.get(raridade_id(item), 1.0))


func pecas_equipadas(equipados: Dictionary = {}) -> Dictionary:
	var eq := equipados if not equipados.is_empty() else Pay.equipped()
	var por_set: Dictionary = {}
	for sid in set_ids():
		por_set[sid] = []
	for slot in eq:
		var it: Variant = eq[slot]
		if not (it is Dictionary) or not Pay.is_equipment(it):
			continue
		var sid := set_id_de(it)
		if sid == "":
			continue
		if not por_set.has(sid):
			por_set[sid] = []
		(por_set[sid] as Array).append(it)
	return por_set


func limiar_ativo(qtd: int, limiares: Array = LIMIARES_PADRAO) -> int:
	var ativo := 0
	for L in limiares:
		if qtd >= int(L):
			ativo = int(L)
	return ativo


func _menor_mult(pecas: Array) -> float:
	if pecas.is_empty():
		return 1.0
	var menor := 999.0
	for p in pecas:
		if p is Dictionary:
			menor = minf(menor, mult_raridade(p))
	return menor if menor < 999.0 else 1.0


func _escalar(bonus: Dictionary, mult: float) -> Dictionary:
	var out: Dictionary = {}
	for k in bonus:
		var v: Variant = bonus[k]
		if v is int or v is float:
			out[k] = float(v) * mult
		else:
			out[k] = v
	return out


func avaliar(equipados: Dictionary = {}) -> Dictionary:
	var por_set := pecas_equipadas(equipados)
	var ativos: Array = []
	var bonus_total: Dictionary = {}
	for sid in set_ids():
		var pecas: Array = por_set.get(sid, [])
		var def := def_set(sid)
		var limiares: Array = def.get("limiares", LIMIARES_PADRAO)
		var qtd := pecas.size()
		var limiar := limiar_ativo(qtd, limiares)
		var entrada := {
			"set_id": sid,
			"nome": str(def.get("nome", sid)),
			"pecas": qtd,
			"limiar": limiar,
			"ativo": limiar > 0,
			"mult_raridade": _menor_mult(pecas),
			"bonus": {},
		}
		if limiar > 0:
			var tabela: Dictionary = def.get("bonus_limiar", {})
			var base: Dictionary = {}
			if tabela.has(str(limiar)):
				base = tabela[str(limiar)]
			elif limiar == 3 and def.get("bonus", null) is Dictionary:
				base = def["bonus"]
			var escalado := _escalar(base, float(entrada["mult_raridade"]))
			entrada["bonus"] = escalado
			for k in escalado:
				bonus_total[k] = float(bonus_total.get(k, 0.0)) + float(escalado[k])
			ativos.append(entrada)
		else:
			ativos.append(entrada)
	var res := {"sets": ativos, "bonus": bonus_total}
	return res


func bonus_personagem(equipados: Dictionary = {}) -> Dictionary:
	return avaliar(equipados).get("bonus", {})


func bonus_item(item: Dictionary) -> Dictionary:
	var sid := set_id_de(item)
	return {
		"set_id": sid,
		"pertence": sid != "",
		"raridade": raridade_id(item),
		"mult_raridade": mult_raridade(item),
	}


func aplicar(equipados: Dictionary = {}) -> Dictionary:
	# Sets não gastam recurso. Recalcula e publica o bônus ativo.
	var res := avaliar(equipados)
	res["success"] = true
	res["ok"] = true
	res["msg"] = "Bônus de set recalculados"
	sucesso.emit(res)
	bonus_mudou.emit(res.get("bonus", {}))
	return res


func _emit_falha(motivo: String, msg: String, extra: Dictionary) -> Dictionary:
	var res := {"success": false, "ok": false, "motivo": motivo, "msg": msg}
	for k in extra:
		res[k] = extra[k]
	falha.emit(motivo, msg, res)
	return res
