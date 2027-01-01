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


func r_base_de(item: Dictionary) -> int:
	if item.has("r"):
		return clampi(int(item.get("r", 0)), 0, 5)
	var raw := _norm(str(item.get("raridade", "comum")))
	raw = raw.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o").replace("ú", "u")
	match raw:
		"refinado", "incomum":
			return 1
		"unico", "raro":
			return 2
		"elite":
			return 3
		"super", "epico":
			return 4
		"divino", "lendario", "celestial", "ancestral", "primordial", "transcendente":
			return 5
		_:
			return 0


func evo_de(item: Dictionary) -> int:
	if item.has("evo"):
		return clampi(int(item.get("evo", 0)), 0, 3)
	var raw := _norm(str(item.get("raridade", "")))
	match raw:
		"celestial", "transcendente":
			return 1
		"ancestral":
			return 2
		"primordial":
			return 3
		_:
			return 1 if bool(item.get("evoluido", false)) else 0


func eff_r(item: Dictionary) -> int:
	# v99 seção 2.4: effR = raridade + evo.
	return r_base_de(item) + evo_de(item)


func raridade_id(item: Dictionary) -> String:
	var nomes := ["comum", "refinado", "unico", "elite", "super", "divino", "celestial", "ancestral", "primordial"]
	var n := clampi(eff_r(item), 0, 8)
	return nomes[n]


func mult_raridade(item: Dictionary) -> float:
	const MULT := [1.0, 1.6, 2.3, 3.1, 4.0, 5.0]
	const EVO := [1.0, 1.35, 1.8, 2.5]
	return float(MULT[r_base_de(item)]) * float(EVO[evo_de(item)])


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


func itens_equipados(equipados: Dictionary = {}) -> Array:
	var eq := equipados if not equipados.is_empty() else Pay.equipped()
	var out: Array = []
	for slot in eq:
		var it: Variant = eq[slot]
		if it is Dictionary and Pay.is_equipment(it):
			out.append(it)
	return out


func contar_eff_r(itens: Array, raridade: int) -> int:
	var n := 0
	for it in itens:
		if it is Dictionary and eff_r(it) >= raridade:
			n += 1
	return n


func melhor_combinacao(equipados: Dictionary = {}) -> Dictionary:
	# v99 seção 2.4: limiares 3/5/8; escolhe quantidade × raridade de maior produto.
	var itens := itens_equipados(equipados)
	var melhor := {"quantidade": 0, "raridade": 0, "produto": 0, "pecas": 0, "ativo": false}
	for quantidade in LIMIARES_PADRAO:
		for raridade in range(0, 9):
			var pecas := contar_eff_r(itens, raridade)
			if pecas < quantidade:
				continue
			var produto := quantidade * raridade
			if produto > int(melhor["produto"]) or (produto == int(melhor["produto"]) and quantidade > int(melhor["quantidade"])):
				melhor = {
					"quantidade": quantidade,
					"raridade": raridade,
					"produto": produto,
					"pecas": pecas,
					"ativo": true,
				}
	return melhor


func avaliar(equipados: Dictionary = {}) -> Dictionary:
	var combo := melhor_combinacao(equipados)
	var por_set := pecas_equipadas(equipados)
	var catalogo: Array = []
	for sid in set_ids():
		var def := def_set(sid)
		catalogo.append({
			"set_id": sid,
			"nome": str(def.get("nome", sid)),
			"pecas": (por_set.get(sid, []) as Array).size(),
		})
	return {
		"regra": "v99 seção 2.4",
		"combinacao": combo,
		"quantidade": int(combo.get("quantidade", 0)),
		"raridade": int(combo.get("raridade", 0)),
		"produto": int(combo.get("produto", 0)),
		"sets": catalogo,
		"bonus": {
			"quantidade": int(combo.get("quantidade", 0)),
			"raridade": int(combo.get("raridade", 0)),
			"produto": int(combo.get("produto", 0)),
		},
	}


func bonus_personagem(equipados: Dictionary = {}) -> Dictionary:
	return avaliar(equipados).get("bonus", {})


func bonus_item(item: Dictionary) -> Dictionary:
	var sid := set_id_de(item)
	return {
		"set_id": sid,
		"pertence": sid != "",
		"r": r_base_de(item),
		"evo": evo_de(item),
		"effR": eff_r(item),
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


func serialize(save_ref: Node = null) -> Dictionary:
	var eq := {}
	if save_ref != null and save_ref.get("save_data") is Dictionary:
		eq = save_ref.save_data.get("eq", {})
	return avaliar(eq if eq is Dictionary else {})


func get_estado_ativo() -> Dictionary:
	return avaliar()


func deserialize(raw: Variant, save_ref: Node = null) -> void:
	var estado := serialize(save_ref)
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		# Recalcula a partir do equipamento atual; o bloco salvo só é aceito se for dicionário.
		estado = serialize(save_ref)
	if save_ref != null and save_ref.get("save_data") is Dictionary:
		save_ref.save_data["sets_ativos"] = estado


func _emit_falha(motivo: String, msg: String, extra: Dictionary) -> Dictionary:
	var res := {"success": false, "ok": false, "motivo": motivo, "msg": msg}
	for k in extra:
		res[k] = extra[k]
	falha.emit(motivo, msg, res)
	return res
