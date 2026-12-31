extends Node
class_name SetBonusDefinido
## Bônus de Sets definidos (mapa seção 2.4 — valores não especificados no mapa original).
## Limiares 3/5/8. Bônus aplicados conforme raridade efetiva.
## Complementa SetManager. Sem autoload obrigatório.

const BONUS_POR_LIMIAR := {
	3: {"atk_pct": 0.05, "def": 5},
	5: {"atk_pct": 0.10, "vida": 50, "crit_pct": 0.05},
	8: {"atk_pct": 0.18, "vida": 120, "def": 15, "vel": 10},
}

static func calcular(itens_equipados: Array) -> Dictionary:
	# Seção 2.4: conta itens com effR >= r (effR = raridade + evo), limiares 3/5/8,
	# escolhe o maior produto quantidade × raridade.
	var bonus := {}
	var melhor_produto := 0
	var melhor_limiar := 0
	var melhor_r := 0
	for raridade in range(1, 9):
		var count := 0
		for item in itens_equipados:
			if not item is Dictionary:
				continue
			var r := 0
			if item.has("r"):
				r = int(item.get("r", 0))
			elif item.has("raridade_idx"):
				r = int(item.get("raridade_idx", 0))
			var eff := r + int(item.get("evo", 0))
			if eff >= raridade:
				count += 1
		for limiar in [3, 5, 8]:
			if count < limiar:
				continue
			var produto: int = int(limiar) * raridade
			if produto > melhor_produto or (produto == melhor_produto and raridade > melhor_r):
				melhor_produto = produto
				melhor_limiar = limiar
				melhor_r = raridade

	if melhor_limiar > 0 and BONUS_POR_LIMIAR.has(melhor_limiar):
		bonus = BONUS_POR_LIMIAR[melhor_limiar].duplicate()
		bonus["limiar"] = melhor_limiar
		bonus["raridade"] = melhor_r
		bonus["produto"] = melhor_produto
	return bonus


signal set_bonus_mudou(resultado: Dictionary)

const _SELF_PATH := "res://scripts/systems/SetBonusDefinido.gd"
const LIMIARES: Array[int] = [3, 5, 8]

static var _instancia = null
var _estado: Dictionary = {}
var _save_override: Node = null


func _ready() -> void:
	_instancia = self
	if _estado.is_empty():
		_estado = estado_padrao()


static func obter() -> Node:
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("SetBonusDefinido")
		if n != null and n.get_script() == load(_SELF_PATH):
			_instancia = n
			return _instancia
	_instancia = load(_SELF_PATH).new()
	_instancia._estado = _instancia.estado_padrao()
	return _instancia


func configurar(save_ref: Node = null) -> void:
	_save_override = save_ref


func estado_padrao() -> Dictionary:
	return {
		"ativo": false,
		"tier": 0,
		"quantidade": 0,
		"raridade": 0,
		"produto": 0,
		"bonus": {},
	}


func estado_atual() -> Dictionary:
	if _estado.is_empty():
		_estado = estado_padrao()
	return _estado.duplicate(true)


func bonus_ativo(save_ref: Node = null) -> Dictionary:
	var res := calcular_estado(null, save_ref)
	var b: Variant = res.get("bonus", {})
	return (b as Dictionary).duplicate(true) if b is Dictionary else {}


func calcular_estado(equipados: Variant = null, save_ref: Node = null) -> Dictionary:
	var itens := _extrair_itens(equipados, save_ref)
	var combo := _melhor_produto(itens)
	var tier := int(combo.get("quantidade", 0))
	var raridade := int(combo.get("raridade", 0))
	var ativo := bool(combo.get("ativo", false)) and tier > 0
	var bonus := {}
	if ativo and BONUS_POR_LIMIAR.has(tier):
		bonus = BONUS_POR_LIMIAR[tier].duplicate()
		bonus["limiar"] = tier
	var res := {
		"ativo": ativo,
		"tier": tier if ativo else 0,
		"quantidade": tier if ativo else 0,
		"pecas": int(combo.get("pecas", 0)),
		"raridade": raridade if ativo else 0,
		"produto": int(combo.get("produto", 0)) if ativo else 0,
		"bonus": bonus,
		"legado": calcular(itens),
	}
	if res != _estado:
		_estado = res.duplicate(true)
		set_bonus_mudou.emit(_estado.duplicate(true))
	return res


func aplicar_em_stats(stats: Dictionary, equipados: Variant = null, save_ref: Node = null) -> Dictionary:
	var out := stats.duplicate(true)
	var res := calcular_estado(equipados, save_ref)
	if not bool(res.get("ativo", false)):
		return out
	var b: Dictionary = res.get("bonus", {})
	var atk_pct := float(b.get("atk_pct", 0.0))
	if atk_pct > 0.0:
		for k in ["atk", "dano"]:
			if out.has(k):
				out[k] = roundf(float(out[k]) * (1.0 + atk_pct))
	if b.has("def") and out.has("def"):
		out["def"] = float(out["def"]) + float(b["def"])
	if b.has("vida"):
		if out.has("vida"):
			out["vida"] = float(out["vida"]) + float(b["vida"])
		elif out.has("hp"):
			out["hp"] = float(out["hp"]) + float(b["vida"])
	if b.has("vel") and out.has("vel"):
		out["vel"] = float(out["vel"]) + float(b["vel"])
	if b.has("crit_pct") and out.has("crit"):
		out["crit"] = float(out["crit"]) + float(b["crit_pct"])
	return out


func serialize(save_ref: Node = null) -> Dictionary:
	return calcular_estado(null, save_ref).duplicate(true)


func deserialize(raw: Variant, save_ref: Node = null) -> void:
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		_estado = calcular_estado(null, save_ref)
		return
	_estado = calcular_estado(null, save_ref)


func reset_estado() -> void:
	_estado = estado_padrao()


func _eff_r_item(item: Dictionary) -> int:
	var r := 0
	if item.has("r"):
		r = int(item.get("r", 0))
	elif item.has("raridade_idx"):
		r = int(item.get("raridade_idx", 0))
	var evo := int(item.get("evo", 0))
	return maxi(0, r) + maxi(0, evo)


func _melhor_produto(itens: Array) -> Dictionary:
	var melhor := {"quantidade": 0, "raridade": 0, "produto": 0, "pecas": 0, "ativo": false}
	for quantidade in LIMIARES:
		for raridade in range(1, 9):
			var pecas := 0
			for it in itens:
				if it is Dictionary and _eff_r_item(it) >= raridade:
					pecas += 1
			if pecas < quantidade:
				continue
			var produto: int = int(quantidade) * raridade
			if produto > int(melhor["produto"]) or (produto == int(melhor["produto"]) and int(quantidade) > int(melhor["quantidade"])):
				melhor = {
					"quantidade": quantidade,
					"raridade": raridade,
					"produto": produto,
					"pecas": pecas,
					"ativo": true,
				}
	return melhor


func _extrair_itens(equipados: Variant, save_ref: Node = null) -> Array:
	var fonte: Variant = equipados
	if fonte == null:
		fonte = _save_data(save_ref).get("eq", {})
	var out: Array = []
	if fonte is Dictionary:
		for k in fonte:
			if fonte[k] is Dictionary:
				out.append(fonte[k])
	elif fonte is Array:
		for v in fonte:
			if v is Dictionary:
				out.append(v)
	return out


func _save_data(save_ref: Node = null) -> Dictionary:
	var save := save_ref if save_ref != null else _save()
	if save == null:
		return {}
	var sd: Variant = save.get("save_data")
	return sd if sd is Dictionary else {}


func _save() -> Node:
	if _save_override != null:
		return _save_override
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null and t.root != null else null
