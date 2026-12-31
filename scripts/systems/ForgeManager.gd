extends Node
class_name ForgeManager
# ForgeSys (autoload) — forja do Último Refúgio v99.
# Refino +0..+12 sem falha: PEDRA_CUSTO[n] pedras +(n+1) e ouro (n+1)*60.
# Fusão: PEDRA_FUSAO = [10,3,3,3,3,3,3,3,3,3,3].
# Soquetes (mapa 3.3): 1º = 1 Pérola do Dragão (100%); 2º = 1 Broca Estelar (50%, gasta mesmo se falhar). Máximo 2.
# Gemas: Dragão, Fênix, Tartaruga, Fúria.

signal forged(item: Dictionary, success: bool)
signal item_refined(item: Dictionary, new_plus: int)
signal stones_fused(from_level: int, to_level: int, amount: int)
signal socket_opened(item: Dictionary, sockets: int)
signal gem_inserted(item: Dictionary, gem_id: String)
signal gem_removed(item: Dictionary, gem_id: String)
signal quality_upgraded(item: Dictionary, quality: int)
signal forge_failed(reason: String, msg: String)
signal materials_changed

const DATA_PATH := "res://data/materials.json"
const MAX_PLUS := 12
const MAX_SOCKETS := 2
const GOLD_PER_LEVEL := 60
const FALLBACK_PEDRA_CUSTO: Array[int] = [2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
const FALLBACK_PEDRA_FUSAO: Array[int] = [10, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
const GEM_IDS: Array[String] = ["dragao", "fenix", "tartaruga", "furia"]
const STONE_KEY_PLUS_1 := "pedra"
const STONE_ALIAS_PLUS_1 := "pedra_1"
const TOP_LEVEL_CURRENCIES: Array[String] = ["jade", "cristais", "pb"]
const QUALITY_MAX := 5
const QUALIDADE_BONUS := 0.05
const REFINE_BONUS := 0.12
const SPIRIT_MAX := 10

const MAT_NAMES := {
	"pedra": "Pedra +1",
	"pedra_1": "Pedra +1",
	"pedra_2": "Pedra +2",
	"pedra_3": "Pedra +3",
	"pedra_4": "Pedra +4",
	"pedra_5": "Pedra +5",
	"pedra_6": "Pedra +6",
	"pedra_7": "Pedra +7",
	"pedra_8": "Pedra +8",
	"pedra_9": "Pedra +9",
	"pedra_10": "Pedra +10",
	"pedra_11": "Pedra +11",
	"pedra_12": "Pedra +12",
	"frag": "Fragmento",
	"perola": "Pérola",
	"selo": "Selo",
	"broca": "Broca",
	"essencia": "Essência",
	"jade": "Jade",
	"cristais": "Cristais",
	"pb": "Pontos de Batalha",
	"dragao": "Gema do Dragão",
	"fenix": "Gema da Fênix",
	"tartaruga": "Gema da Tartaruga",
	"furia": "Gema da Fúria",
}

var data: Dictionary = {}
var pedra_custo: Array[int] = FALLBACK_PEDRA_CUSTO.duplicate()
var pedra_fusao: Array[int] = FALLBACK_PEDRA_FUSAO.duplicate()
var gem_defs: Dictionary = {}
var slot_ids: Array[String] = [
	"arma", "secundaria", "capacete", "armadura", "botas", "colar", "anel",
	"pulseira", "cinto", "luvas", "asas", "montaria", "reliquia", "mascote", "acessorio",
]


func _ready() -> void:
	load_data()
	_ensure_save_state()
	if not materials_changed.is_connected(_notify_inventory):
		materials_changed.connect(_notify_inventory)


func load_data() -> void:
	data = {}
	pedra_custo = FALLBACK_PEDRA_CUSTO.duplicate()
	pedra_fusao = FALLBACK_PEDRA_FUSAO.duplicate()
	gem_defs = {}
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("ForgeSys: %s ausente; usando tabelas v99 embutidas" % DATA_PATH)
		_load_fallback_gems()
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_warning("ForgeSys: não foi possível abrir %s" % DATA_PATH)
		_load_fallback_gems()
		return
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("ForgeSys: JSON inválido em %s" % DATA_PATH)
		_load_fallback_gems()
		return
	data = json.data
	pedra_custo = _int_array(data.get("PEDRA_CUSTO", FALLBACK_PEDRA_CUSTO), FALLBACK_PEDRA_CUSTO)
	pedra_fusao = _int_array(data.get("PEDRA_FUSAO", FALLBACK_PEDRA_FUSAO), FALLBACK_PEDRA_FUSAO)
	if data.get("gemas", null) is Dictionary:
		gem_defs = data["gemas"]
	elif data.get("gems", null) is Dictionary:
		gem_defs = data["gems"]
	else:
		_load_fallback_gems()
	if data.get("slots_equipamento", null) is Array:
		slot_ids.clear()
		for s in data["slots_equipamento"]:
			slot_ids.append(str(s))
	_assert_tables()


func _load_fallback_gems() -> void:
	gem_defs = {
		"dragao": {"nome": "Gema do Dragão", "bonus": 0.05, "bonus_grau": [0.05, 0.10, 0.15], "stat": "atk"},
		"fenix": {"nome": "Gema da Fênix", "bonus": 0.05, "bonus_grau": [0.05, 0.10, 0.15], "stat": "atk"},
		"tartaruga": {"nome": "Gema da Tartaruga", "bonus": 0.02, "bonus_grau": [0.02, 0.04, 0.06], "stat": "def"},
		"furia": {"nome": "Gema da Fúria", "bonus": 0.05, "bonus_grau": [0.05, 0.10, 0.15], "stat": "crit"},
	}


func _assert_tables() -> void:
	if pedra_custo.size() != 12:
		push_warning("ForgeSys: PEDRA_CUSTO deve ter 12 entradas")
		pedra_custo = FALLBACK_PEDRA_CUSTO.duplicate()
	if pedra_fusao.size() != 11:
		push_warning("ForgeSys: PEDRA_FUSAO deve ter 11 entradas")
		pedra_fusao = FALLBACK_PEDRA_FUSAO.duplicate()
	for i in 12:
		if pedra_custo[i] != FALLBACK_PEDRA_CUSTO[i]:
			push_warning("ForgeSys: PEDRA_CUSTO[%d]=%d diverge da regra v99 (%d)" % [i, pedra_custo[i], FALLBACK_PEDRA_CUSTO[i]])
	for i in 11:
		if pedra_fusao[i] != FALLBACK_PEDRA_FUSAO[i]:
			push_warning("ForgeSys: PEDRA_FUSAO[%d]=%d diverge da regra v99 (%d)" % [i, pedra_fusao[i], FALLBACK_PEDRA_FUSAO[i]])


func _int_array(raw: Variant, fallback: Array[int]) -> Array[int]:
	var out: Array[int] = []
	if raw is Array:
		for v in raw:
			out.append(int(v))
	if out.is_empty():
		return fallback.duplicate()
	return out


func stone_key(level: int) -> String:
	if level <= 1:
		return STONE_KEY_PLUS_1
	return "pedra_%d" % level


func stone_name(level: int) -> String:
	return str(MAT_NAMES.get(stone_key(level), "Pedra +%d" % level))


func is_equipment(item: Variant) -> bool:
	if not (item is Dictionary):
		return false
	var slot := str(item.get("slot", "")).strip_edges()
	if slot == "":
		return false
	# Qualquer item com slot é equipamento; slots desconhecidos continuam forjáveis
	# para não quebrar itens antigos fora da lista canônica.
	return true


func normalize_item(item: Dictionary) -> Dictionary:
	if str(item.get("slot", "")).strip_edges() == "":
		return item
	item["forge"] = clampi(int(item.get("forge", 0)), 0, MAX_PLUS)
	item["sockets"] = clampi(int(item.get("sockets", 0)), 0, MAX_SOCKETS)
	var gems: Array = []
	var raw_gems: Variant = item.get("gems", [])
	if raw_gems is Array:
		for g in raw_gems:
			var gid := str(g)
			if _gema_conhecida(gid):
				gems.append(gid)
	while gems.size() > int(item["sockets"]):
		gems.pop_back()
	item["gems"] = gems
	if not (item.get("stats", null) is Dictionary):
		item["stats"] = {}
	if not (item.get("stats_base", null) is Dictionary):
		item["stats_base"] = (item["stats"] as Dictionary).duplicate(true)
		# Se o item já vinha refinado sem stats_base, trata os stats atuais como base
		# apenas quando forge==0; caso contrário mantém os stats gravados.
		if int(item["forge"]) > 0:
			item["stats_base"] = _infer_base_stats(item["stats"], int(item["forge"]))
	_recompute_stats(item)
	item["qualidade_nivel"] = quality_level(item)
	if not item.has("raridade"):
		var q: Variant = item.get("qualidade", "comum")
		item["raridade"] = str(q) if q is String else "comum"
	return item


func quality_level(item: Dictionary) -> int:
	var q: Variant = item.get("qualidade", 0)
	if q is int or q is float:
		return clampi(int(q), 0, QUALITY_MAX)
	if item.has("qualidade_nivel"):
		return clampi(int(item.get("qualidade_nivel", 0)), 0, QUALITY_MAX)
	return 0


func make_item(nome: String, slot: String, stats: Dictionary, raridade: String = "comum") -> Dictionary:
	var item := {
		"nome": nome,
		"slot": slot,
		"stats": stats.duplicate(true),
		"stats_base": stats.duplicate(true),
		"forge": 0,
		"sockets": 0,
		"gems": [],
		"qualidade": 0,
		"qualidade_nivel": 0,
		"raridade": raridade,
	}
	return normalize_item(item)


func _infer_base_stats(stats: Dictionary, forge: int) -> Dictionary:
	var base: Dictionary = {}
	for k in stats:
		var cur := int(stats[k])
		if forge <= 0:
			base[k] = cur
			continue
		# Inverte o bônus linear aproximado usado no recompute.
		var guess := cur
		for _i in forge:
			var step := maxi(1, int(roundf(float(guess) * REFINE_BONUS)))
			guess = maxi(0, guess - step)
		base[k] = guess
	return base


func _recompute_stats(item: Dictionary) -> void:
	var base: Dictionary = item.get("stats_base", {})
	if not (base is Dictionary):
		return
	var forge := int(item.get("forge", 0))
	var stats: Dictionary = {}
	for k in base:
		var b := int(base[k])
		var bonus := 0
		if b > 0:
			for _i in forge:
				bonus += maxi(1, int(roundf(float(b + bonus) * REFINE_BONUS)))
		stats[k] = b + bonus
	# Preserva chaves extras que não estavam na base.
	if item.get("stats", null) is Dictionary:
		for k in item["stats"]:
			if not stats.has(k):
				stats[k] = item["stats"][k]
	item["stats"] = stats


func effective_stats(item: Dictionary) -> Dictionary:
	var stats: Dictionary = {}
	if item.get("stats", null) is Dictionary:
		stats = (item["stats"] as Dictionary).duplicate(true)
	var gems: Array = item.get("gems", []) if item.get("gems", []) is Array else []
	for g in gems:
		var parsed := _parse_gema(str(g))
		var def: Dictionary = gem_defs.get(str(parsed.get("tipo", "")), {})
		var stat := str(def.get("stat", ""))
		var bonus := bonus_gema(str(g))
		if stat == "" or bonus == 0.0:
			continue
		var cur := float(stats.get(stat, 0))
		stats[stat] = int(roundf(cur * (1.0 + bonus))) if cur >= 1.0 else cur + bonus
	return stats


func cost_for(item: Dictionary) -> int:
	var cur := int(item.get("forge", 0))
	if cur < 0 or cur >= MAX_PLUS:
		return 0
	return (cur + 1) * GOLD_PER_LEVEL


func stones_needed_for(item: Dictionary) -> int:
	var cur := int(item.get("forge", 0))
	if cur < 0 or cur >= MAX_PLUS:
		return 0
	if cur >= pedra_custo.size():
		return 1
	return int(pedra_custo[cur])


func stone_level_needed_for(item: Dictionary) -> int:
	var cur := int(item.get("forge", 0))
	if cur < 0 or cur >= MAX_PLUS:
		return 0
	return cur + 1


func materials_for(item: Dictionary) -> Dictionary:
	var need := stones_needed_for(item)
	var lv := stone_level_needed_for(item)
	if need <= 0 or lv <= 0:
		return {}
	return {stone_key(lv): need}


func chance_for(_item: Dictionary) -> float:
	# v99: refino sem chance de falha.
	return 1.0


func format_materials(req: Dictionary) -> String:
	var parts: Array[String] = []
	for k in req:
		parts.append("%dx %s" % [int(req[k]), str(MAT_NAMES.get(str(k), k))])
	return ", ".join(parts)


func fusion_cost(from_level: int) -> int:
	if from_level < 1 or from_level >= MAX_PLUS:
		return 0
	var idx := from_level - 1
	if idx < 0 or idx >= pedra_fusao.size():
		return 0
	return int(pedra_fusao[idx])


func get_stone_count(level: int) -> int:
	var save := _save()
	if save == null:
		return 0
	_ensure_save_state()
	return _stone_count(save.save_data, level)


func get_material_count(mat_id: String) -> int:
	var save := _save()
	if save == null:
		return 0
	_ensure_save_state()
	return _mat_count(save.save_data, mat_id)


func get_gem_count(gem_id: String) -> int:
	var save := _save()
	if save == null:
		return 0
	_ensure_save_state()
	var gems: Dictionary = save.save_data.get("gem", {})
	return maxi(0, int(gems.get(gem_id, 0)))


# Aliases usados pelo painel da Mochila/Forja (PR #1/#5).
func get_mat_count(key: String) -> int:
	return get_material_count(key)


func gem_count(gem_id: String) -> int:
	return get_gem_count(gem_id)


func fusion_ratio(from_level: int) -> int:
	return fusion_cost(from_level)


func stones_needed(item: Dictionary) -> int:
	return stones_needed_for(item)


func required_stone_level(item: Dictionary) -> int:
	return stone_level_needed_for(item)


func has_materials(item: Dictionary) -> bool:
	var save := _save()
	if save == null:
		return false
	_ensure_save_state()
	return _can_pay(cost_for(item), materials_for(item))


func can_forge(item: Dictionary) -> Dictionary:
	if not is_equipment(item):
		return {"ok": false, "msg": "Só equipamentos podem ser forjados"}
	var current := int(item.get("forge", 0))
	if current >= MAX_PLUS:
		return {"ok": false, "msg": "Máximo +12 atingido"}
	if _save() == null:
		return {"ok": false, "msg": "Sem save"}
	_ensure_save_state()
	var gold_cost := cost_for(item)
	if _gold_balance() < gold_cost:
		return {"ok": false, "msg": "Ouro insuficiente (%d)" % gold_cost}
	var req := materials_for(item)
	if not has_materials(item):
		return {"ok": false, "msg": "Material insuficiente: precisa de %s" % format_materials(req)}
	return {"ok": true, "msg": "Pronto para forjar"}


func preview_forge(item: Dictionary) -> Dictionary:
	var current := int(item.get("forge", 0))
	var req := materials_for(item)
	var stone_lv := stone_level_needed_for(item)
	var check := can_forge(item)
	return {
		"nivel_atual": current,
		"proximo_nivel": mini(current + 1, MAX_PLUS),
		"maximo": current >= MAX_PLUS,
		"ouro": cost_for(item),
		"materiais": req,
		"materiais_txt": format_materials(req),
		"pedra_nivel": stone_lv,
		"pedra_nome": stone_name(stone_lv) if stone_lv > 0 else "Pedra",
		"pedra_qtd": stones_needed_for(item) if current < MAX_PLUS else 0,
		"pedra_possui": get_stone_count(stone_lv) if stone_lv > 0 else 0,
		"chance": chance_for(item),
		"pode": bool(check.get("ok", false)),
		"motivo": str(check.get("msg", "")),
	}


func can_fuse(from_level: int) -> Dictionary:
	var ratio := fusion_cost(from_level)
	if ratio <= 0:
		return {"ok": false, "msg": "Pedra +%d não pode ser fundida" % from_level}
	var have := get_stone_count(from_level)
	if have < ratio:
		return {"ok": false, "msg": "Precisa de %d× %s (possui %d)" % [ratio, stone_name(from_level), have]}
	return {"ok": true, "msg": "Pronto para fundir"}


func can_refine(item_index: int) -> Dictionary:
	return _validate_refine(item_index)


func forge(item_index: int) -> Dictionary:
	return refine(item_index)


func refine(item_index: int) -> Dictionary:
	var check := _validate_refine(item_index)
	if not bool(check.get("ok", false)):
		return _fail(str(check.get("reason", "erro")), str(check.get("msg", "Falha")))
	var save := _save()
	var inv: Array = save.save_data["inv"]
	var item: Dictionary = inv[item_index]
	normalize_item(item)
	var current := int(item.get("forge", 0))
	var gold_cost := cost_for(item)
	var req := materials_for(item)
	# Consome de forma atômica: ouro + pedras, depois aplica o +1.
	if not _pay(gold_cost, req, "forja_refino"):
		return _fail("recursos", "Não foi possível debitar ouro e materiais")
	item["forge"] = current + 1
	_recompute_stats(item)
	inv[item_index] = item
	if save.has_method("add_stat"):
		save.add_stat("forges_total", 1)
	save.store()
	forged.emit(item, true)
	item_refined.emit(item, int(item["forge"]))
	materials_changed.emit()
	var ach := get_node_or_null("/root/Achievements")
	if ach and ach.has_method("check_all"):
		ach.check_all()
	return {
		"success": true,
		"msg": "Sucesso! %s +%d" % [item.get("nome", "Item"), int(item["forge"])],
		"item": item,
		"forge": int(item["forge"]),
	}


func fuse_stones(from_level: int, quantity: int = 1) -> Dictionary:
	if from_level < 1 or from_level >= MAX_PLUS:
		return _fail("nivel", "Só é possível fundir pedras +1 a +11")
	if quantity <= 0:
		return _fail("quantidade", "Quantidade inválida")
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var need_each := fusion_cost(from_level)
	if need_each <= 0:
		return _fail("nivel", "Pedra +%d não pode ser fundida" % from_level)
	var have := _stone_count(save.save_data, from_level)
	var max_qty := int(have / need_each)
	if quantity > max_qty:
		return _fail("recursos", "Material insuficiente: precisa de %dx %s" % [need_each * quantity, stone_name(from_level)])
	_set_stone_count(save.save_data, from_level, have - need_each * quantity)
	_set_stone_count(save.save_data, from_level + 1, _stone_count(save.save_data, from_level + 1) + quantity)
	save.store()
	stones_fused.emit(from_level, from_level + 1, quantity)
	materials_changed.emit()
	return {
		"success": true,
		"msg": "Fundiu %d× %s → %d× %s" % [need_each * quantity, stone_name(from_level), quantity, stone_name(from_level + 1)],
		"produzidas": quantity,
		"consumidas": need_each * quantity,
	}


func fuse_stones_max(from_level: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var need_each := fusion_cost(from_level)
	if need_each <= 0:
		return _fail("nivel", "Só é possível fundir pedras +1 a +11")
	var qty := int(_stone_count(save.save_data, from_level) / need_each)
	if qty <= 0:
		return _fail("recursos", "Material insuficiente: precisa de %dx %s" % [need_each, stone_name(from_level)])
	return fuse_stones(from_level, qty)


var _socket_rng := RandomNumberGenerator.new()
var _socket_chance_forcada: float = -1.0


func set_socket_seed(semente: int) -> void:
	_socket_rng.seed = semente


func set_socket_chance_forcada(chance: float) -> void:
	_socket_chance_forcada = chance


func clear_socket_chance_forcada() -> void:
	_socket_chance_forcada = -1.0


func open_socket(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var sockets := int(item.get("sockets", 0))
	if sockets >= MAX_SOCKETS:
		return _fail("max_soquete", "Máximo de soquetes (2)")
	# Mapa 3.3: 1º soquete gasta 1 Pérola (100%). 2º gasta 1 Broca (50%); a broca sai mesmo se falhar.
	if sockets <= 0:
		if _mat_count(save.save_data, "perola") < 1:
			return _fail("recursos", "Material insuficiente: Pérola do Dragão")
		_add_mat(save.save_data, "perola", -1)
		item["sockets"] = 1
		save.save_data["inv"][item_index] = item
		save.store()
		socket_opened.emit(item, 1)
		materials_changed.emit()
		return {"success": true, "msg": "1º soquete aberto com Pérola do Dragão.", "sockets": 1, "item": item, "material": "perola"}
	if _mat_count(save.save_data, "broca") < 1:
		return _fail("recursos", "Material insuficiente: Broca Estelar")
	_add_mat(save.save_data, "broca", -1)
	var rolagem := _socket_chance_forcada if _socket_chance_forcada >= 0.0 else _socket_rng.randf()
	if rolagem >= 0.5:
		save.store()
		materials_changed.emit()
		return {"success": false, "msg": "A Broca Estelar falhou (50%). A broca foi gasta.", "sockets": sockets, "item": item, "material": "broca", "reason": "falha"}
	item["sockets"] = sockets + 1
	save.save_data["inv"][item_index] = item
	save.store()
	socket_opened.emit(item, int(item["sockets"]))
	materials_changed.emit()
	return {"success": true, "msg": "2º soquete aberto com Broca Estelar.", "sockets": int(item["sockets"]), "item": item, "material": "broca"}


## Trocas do mapa 3.4. A Oficina ainda aponta API vazia; o método fica no ForgeSys e na Economia.
func trocar_fragmentos(destino: String, vezes: int = 1) -> Dictionary:
	var eco := get_node_or_null("/root/EconomyManager")
	if eco == null or not eco.has_method("trocar_fragmentos"):
		return _fail("economia", "EconomyManager sem trocar_fragmentos")
	var res: Variant = eco.call("trocar_fragmentos", destino, vezes)
	if res is Dictionary:
		return res
	return _fail("economia", "Troca sem retorno")


func insert_gem(item_index: int, gem_id: String) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var gid := gem_id.strip_edges().to_lower()
	if not _gema_conhecida(gid):
		return _fail("gema", "Gema inválida")
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var sockets := int(item.get("sockets", 0))
	var gems: Array = item.get("gems", [])
	if gems.size() >= sockets:
		return _fail("soquete", "Sem soquete livre")
	if get_gem_count(gid) < 1:
		return _fail("recursos", "Material insuficiente: %s" % str(MAT_NAMES.get(gid, gid)))
	var bag: Dictionary = save.save_data["gem"]
	bag[gid] = int(bag.get(gid, 0)) - 1
	var parsed_ins := _parse_gema(gid)
	_ajustar_gema_grau(str(parsed_ins.get("tipo", gid)), int(parsed_ins.get("grau", 0)), -1)
	gems.append(gid)
	item["gems"] = gems
	save.save_data["inv"][item_index] = item
	save.store()
	gem_inserted.emit(item, gid)
	materials_changed.emit()
	return {"success": true, "msg": "Gema encaixada!", "item": item, "gem": gid}


func remove_gem(item_index: int, socket_index: int = -1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var gems: Array = item.get("gems", [])
	if gems.is_empty():
		return _fail("gema", "Nenhuma gema encaixada")
	var idx := socket_index if socket_index >= 0 else gems.size() - 1
	if idx < 0 or idx >= gems.size():
		return _fail("gema", "Soquete inválido")
	var gid := str(gems[idx])
	gems.remove_at(idx)
	item["gems"] = gems
	var bag: Dictionary = save.save_data["gem"]
	bag[gid] = int(bag.get(gid, 0)) + 1
	var parsed_rm := _parse_gema(gid)
	_ajustar_gema_grau(str(parsed_rm.get("tipo", gid)), int(parsed_rm.get("grau", 0)), 1)
	save.save_data["inv"][item_index] = item
	save.store()
	gem_removed.emit(item, gid)
	materials_changed.emit()
	return {"success": true, "msg": "Gema removida!", "item": item, "gem": gid}


func upgrade_quality(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var qual := quality_level(item)
	if qual >= QUALITY_MAX:
		return _fail("max_qualidade", "Qualidade máxima")
	var prox := qual + 1
	var jade := 5 * prox
	var frag := 20 * prox
	if not _can_pay(0, {"jade": jade, "frag": frag}):
		return _fail("recursos", "Material insuficiente: Jade ou Fragmentos")
	if not _pay(0, {"jade": jade, "frag": frag}, "forja_qualidade"):
		return _fail("recursos", "Não foi possível debitar")
	item["qualidade"] = prox
	item["qualidade_nivel"] = prox
	save.save_data["inv"][item_index] = item
	save.store()
	quality_upgraded.emit(item, prox)
	materials_changed.emit()
	return {"success": true, "msg": "Qualidade %d (+5%%)" % prox, "item": item, "qualidade": prox}


func forge_spiritual(item_index: int, attribute: String) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	var key := "esp_" + attribute
	var current := int(item.get(key, 0))
	if current >= 20:
		return _fail("max_espiritual", "Máximo 20")
	var frag := 1 + int(current / 4.0)
	var ouro := 100 * (current + 1)
	if not _can_pay(ouro, {"frag": frag}):
		return _fail("recursos", "Material insuficiente")
	if not _pay(ouro, {"frag": frag}, "forja_espiritual"):
		return _fail("recursos", "Não foi possível debitar")
	item[key] = current + 1
	save.save_data["inv"][item_index] = item
	save.store()
	materials_changed.emit()
	return {"success": true, "msg": "%s espiritual +1" % attribute.capitalize(), "item": item}


func add_stones(level: int, amount: int) -> void:
	var save := _save()
	if save == null or amount == 0:
		return
	_ensure_save_state()
	_set_stone_count(save.save_data, level, _stone_count(save.save_data, level) + amount)
	save.store()
	materials_changed.emit()


func add_gems(gem_id: String, amount: int) -> void:
	var save := _save()
	if save == null or amount == 0:
		return
	_ensure_save_state()
	var bag: Dictionary = save.save_data["gem"]
	bag[gem_id] = maxi(0, int(bag.get(gem_id, 0)) + amount)
	_sincronizar_gemas_por_grau()
	if GEM_IDS.has(gem_id) and save.save_data.get("gemas_por_grau", {}) is Dictionary:
		var bloco: Dictionary = save.save_data["gemas_por_grau"]
		if not (bloco.get(gem_id, null) is Dictionary):
			bloco[gem_id] = {"0": 0, "1": 0, "2": 0}
		var por: Dictionary = bloco[gem_id]
		por["0"] = maxi(0, int(por.get("0", 0)) + amount)
		bloco[gem_id] = por
		save.save_data["gemas_por_grau"] = bloco
		_espelhar_gemas_legado()
		gemas_por_grau_mudou.emit(get_gemas_por_grau())
	save.store()
	materials_changed.emit()


func _validate_refine(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return {"ok": false, "reason": "save", "msg": "Sem save"}
	_ensure_save_state()
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {"ok": false, "reason": "item", "msg": "Item inválido"}
	var item: Variant = inv[item_index]
	if not is_equipment(item):
		return {"ok": false, "reason": "item", "msg": "Só equipamentos podem ser forjados"}
	normalize_item(item)
	inv[item_index] = item
	var current := int(item.get("forge", 0))
	if current >= MAX_PLUS:
		return {"ok": false, "reason": "max", "msg": "Máximo +12 atingido"}
	var gold_cost := cost_for(item)
	if _gold_balance() < gold_cost:
		return {"ok": false, "reason": "recursos", "msg": "Ouro insuficiente (%d)" % gold_cost}
	var req := materials_for(item)
	for k in req:
		if _mat_count(save.save_data, str(k)) < int(req[k]):
			return {"ok": false, "reason": "recursos", "msg": "Material insuficiente: precisa de %s" % format_materials(req)}
	if not _can_pay(gold_cost, req):
		return {"ok": false, "reason": "recursos", "msg": "Ouro ou materiais insuficientes"}
	return {"ok": true, "item": item, "cost": gold_cost, "req": req}


func _equipment_at(save: Node, item_index: int) -> Dictionary:
	var inv: Array = save.save_data.get("inv", [])
	if item_index < 0 or item_index >= inv.size():
		return {}
	var item: Variant = inv[item_index]
	if not is_equipment(item):
		return {}
	return item


func _save() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/SaveManager")
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null and t.root != null else null


func _economy() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/EconomyManager")


func _notify_inventory() -> void:
	var inv_sys := get_node_or_null("/root/InventorySys")
	if inv_sys != null and inv_sys.has_signal("inventory_changed"):
		inv_sys.inventory_changed.emit()


func _currency_id(raw: String) -> String:
	var eco := _economy()
	if eco != null and eco.has_method("canonical_id") and eco.has_method("currency_def"):
		var cid := str(eco.canonical_id(raw))
		if cid != "" and not eco.currency_def(cid).is_empty():
			return cid
		return ""
	const FALLBACK := {
		"ouro": "ouro", "gold": "ouro", "jade": "jade",
		"cristais": "cristais", "cristal": "cristais",
		"frag": "frag", "essencia": "essencia", "pb": "pb",
		"esp": "pontos_espirituais", "pontos_espirituais": "pontos_espirituais",
		"frag_menor": "frag_menor", "frag_medio": "frag_medio", "frag_maior": "frag_maior",
	}
	return str(FALLBACK.get(raw, ""))


func _gold_balance() -> int:
	var eco := _economy()
	if eco != null and eco.has_method("get_ouro"):
		return int(eco.get_ouro())
	var save := _save()
	if save == null:
		return 0
	return maxi(0, int(save.save_data.get("ouro", 0)))


func _split_payment(gold: int, mats: Dictionary) -> Dictionary:
	var currencies: Dictionary = {}
	var materials: Dictionary = {}
	if gold > 0:
		currencies["ouro"] = gold
	for k in mats:
		var key := str(k)
		var need := int(mats[k])
		if need <= 0:
			continue
		var cid := _currency_id(key)
		if cid != "":
			currencies[cid] = int(currencies.get(cid, 0)) + need
		else:
			materials[key] = int(materials.get(key, 0)) + need
	return {"currencies": currencies, "materials": materials}


func _can_pay(gold: int, mats: Dictionary) -> bool:
	var save := _save()
	if save == null:
		return false
	var split := _split_payment(gold, mats)
	var materials: Dictionary = split["materials"]
	for k in materials:
		if _mat_count(save.save_data, str(k)) < int(materials[k]):
			return false
	var currencies: Dictionary = split["currencies"]
	if currencies.is_empty():
		return true
	var eco := _economy()
	if eco != null and eco.has_method("can_afford"):
		return bool(eco.can_afford(currencies))
	if int(currencies.get("ouro", 0)) > _gold_balance():
		return false
	for cid in currencies:
		if str(cid) == "ouro":
			continue
		if _legacy_currency_balance(str(cid)) < int(currencies[cid]):
			return false
	return true


func _pay(gold: int, mats: Dictionary, motivo: String) -> bool:
	if not _can_pay(gold, mats):
		return false
	var save := _save()
	if save == null:
		return false
	var split := _split_payment(gold, mats)
	var currencies: Dictionary = split["currencies"]
	var materials: Dictionary = split["materials"]
	if not currencies.is_empty():
		var eco := _economy()
		if eco != null and eco.has_method("spend_many"):
			var res: Dictionary = eco.spend_many(currencies, motivo)
			if not bool(res.get("ok", false)):
				return false
		else:
			if int(currencies.get("ouro", 0)) > 0:
				save.save_data["ouro"] = int(save.save_data.get("ouro", 0)) - int(currencies["ouro"])
			for cid in currencies:
				if str(cid) == "ouro":
					continue
				_legacy_currency_spend(str(cid), int(currencies[cid]))
	for k in materials:
		_add_mat(save.save_data, str(k), -int(materials[k]))
	return true


func _legacy_currency_balance(cid: String) -> int:
	var save := _save()
	if save == null:
		return 0
	match cid:
		"ouro":
			return maxi(0, int(save.save_data.get("ouro", 0)))
		"jade", "cristais", "pb":
			return _mat_count(save.save_data, cid)
		"pontos_espirituais":
			return maxi(0, int(save.save_data.get("esp", 0)))
		_:
			return _mat_count(save.save_data, cid)


func _legacy_currency_spend(cid: String, amount: int) -> void:
	var save := _save()
	if save == null or amount <= 0:
		return
	match cid:
		"jade", "cristais", "pb":
			_add_mat(save.save_data, cid, -amount)
		"pontos_espirituais":
			save.save_data["esp"] = maxi(0, int(save.save_data.get("esp", 0)) - amount)
		_:
			_add_mat(save.save_data, cid, -amount)


func _ensure_save_state() -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	var mats: Dictionary = save.save_data["mat"]
	_sync_plus1(mats)
	for lv in range(1, MAX_PLUS + 1):
		var key := stone_key(lv)
		if not mats.has(key):
			mats[key] = 0
		else:
			mats[key] = maxi(0, int(mats[key]))
	if not mats.has(STONE_ALIAS_PLUS_1):
		mats[STONE_ALIAS_PLUS_1] = int(mats.get(STONE_KEY_PLUS_1, 0))
	for extra in ["frag", "perola", "selo", "broca", "essencia"]:
		if not mats.has(extra):
			mats[extra] = 0
		else:
			mats[extra] = maxi(0, int(mats[extra]))
	var gems: Dictionary = save.save_data["gem"]
	for gid in GEM_IDS:
		if not gems.has(gid):
			gems[gid] = 0
		else:
			gems[gid] = maxi(0, int(gems[gid]))
	_sincronizar_gemas_por_grau()
	for i in save.save_data["inv"].size():
		var it: Variant = save.save_data["inv"][i]
		if it is Dictionary and is_equipment(it):
			normalize_item(it)
			save.save_data["inv"][i] = it
	if save.save_data.get("eq", null) is Dictionary:
		for slot in save.save_data["eq"]:
			var eq_it: Variant = save.save_data["eq"][slot]
			if eq_it is Dictionary and is_equipment(eq_it):
				normalize_item(eq_it)
				save.save_data["eq"][slot] = eq_it


func _sync_plus1(mats: Dictionary) -> void:
	# `pedra` é a chave canônica de Pedra +1 (loot, loja, testes, saves antigos).
	if mats.has(STONE_KEY_PLUS_1):
		mats[STONE_KEY_PLUS_1] = maxi(0, int(mats[STONE_KEY_PLUS_1]))
		mats[STONE_ALIAS_PLUS_1] = int(mats[STONE_KEY_PLUS_1])
	elif mats.has(STONE_ALIAS_PLUS_1):
		mats[STONE_ALIAS_PLUS_1] = maxi(0, int(mats[STONE_ALIAS_PLUS_1]))
		mats[STONE_KEY_PLUS_1] = int(mats[STONE_ALIAS_PLUS_1])
	else:
		mats[STONE_KEY_PLUS_1] = 0
		mats[STONE_ALIAS_PLUS_1] = 0


func _stone_count(sd: Dictionary, level: int) -> int:
	var mats: Dictionary = sd.get("mat", {})
	_sync_plus1(mats)
	return maxi(0, int(mats.get(stone_key(level), 0)))


func _set_stone_count(sd: Dictionary, level: int, value: int) -> void:
	var mats: Dictionary = sd["mat"]
	var v := maxi(0, value)
	mats[stone_key(level)] = v
	if level == 1:
		mats[STONE_ALIAS_PLUS_1] = v
		mats[STONE_KEY_PLUS_1] = v


func _mat_count(sd: Dictionary, mat_id: String) -> int:
	if mat_id == STONE_ALIAS_PLUS_1 or mat_id == STONE_KEY_PLUS_1:
		return _stone_count(sd, 1)
	if mat_id.begins_with("pedra_"):
		return _stone_count(sd, int(mat_id.substr(6)))
	if TOP_LEVEL_CURRENCIES.has(mat_id):
		var top := int(sd.get(mat_id, 0))
		var in_mat := int(sd.get("mat", {}).get(mat_id, 0))
		return maxi(0, maxi(top, in_mat))
	if GEM_IDS.has(mat_id):
		return maxi(0, int(sd.get("gem", {}).get(mat_id, 0)))
	return maxi(0, int(sd.get("mat", {}).get(mat_id, 0)))


func _add_mat(sd: Dictionary, mat_id: String, delta: int) -> void:
	if mat_id == STONE_ALIAS_PLUS_1 or mat_id == STONE_KEY_PLUS_1:
		_set_stone_count(sd, 1, _stone_count(sd, 1) + delta)
		return
	if mat_id.begins_with("pedra_"):
		var lv := int(mat_id.substr(6))
		_set_stone_count(sd, lv, _stone_count(sd, lv) + delta)
		return
	if TOP_LEVEL_CURRENCIES.has(mat_id):
		sd[mat_id] = maxi(0, int(sd.get(mat_id, 0)) + delta)
		if sd.get("mat", null) is Dictionary:
			sd["mat"][mat_id] = int(sd[mat_id])
		return
	if GEM_IDS.has(mat_id):
		if not (sd.get("gem", null) is Dictionary):
			sd["gem"] = {}
		sd["gem"][mat_id] = maxi(0, int(sd["gem"].get(mat_id, 0)) + delta)
		return
	if not (sd.get("mat", null) is Dictionary):
		sd["mat"] = {}
	sd["mat"][mat_id] = maxi(0, int(sd["mat"].get(mat_id, 0)) + delta)


func _fail(reason: String, msg: String) -> Dictionary:
	forge_failed.emit(reason, msg)
	return {"success": false, "msg": msg, "reason": reason}

# Bênção v99 (mapa seção 3.6) — redução de dano 1/3/5/7%, custos exatos.
const BENCAO_REDUCAO := [0, 1, 3, 5, 7]
const BENCAO_SELOS := [0, 1, 2, 3, 4]
const BENCAO_OURO := [0, 200, 400, 600, 800]

func bless_item(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var nivel := int(item.get("bencao", 0))
	if nivel >= 4:
		return _fail("max_bencao", "Bênção máxima (4)")
	var prox := nivel + 1
	var selos: int = BENCAO_SELOS[prox]
	var ouro: int = BENCAO_OURO[prox]
	if not _can_pay(ouro, {"selo": selos}):
		return _fail("recursos", "Material insuficiente: Selo Sagrado ou ouro")
	if not _pay(ouro, {"selo": selos}, "forja_bencao"):
		return _fail("recursos", "Não foi possível debitar")
	item["bencao"] = prox
	item["bencao_reducao"] = BENCAO_REDUCAO[prox]
	save.save_data["inv"][item_index] = item
	save.store()
	materials_changed.emit()
	return {"success": true, "msg": "Bênção +%d (%d%% redução)" % [prox, BENCAO_REDUCAO[prox]], "item": item, "bencao": prox}

# Evolução de Raridade v99 (mapa 3.10) — só Divino r=5.
const EVO_REQUISITOS := [
	{}, # 0
	{"plus": 9, "xp": 1000, "ess": 3, "mult": 1.35, "nome": "Celestial"},
	{"plus": 11, "xp": 4000, "ess": 8, "mult": 1.8, "nome": "Ancestral"},
	{"plus": 12, "xp": 12000, "ess": 20, "mult": 2.5, "nome": "Primordial"}
]

func evolve_rarity(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var rar := str(item.get("raridade", "comum")).to_lower()
	if rar != "divino" and not item.has("evo"):
		return _fail("raridade", "Só itens Divinos podem evoluir")
	var evo := int(item.get("evo", 0))
	if evo >= 3:
		return _fail("max_evo", "Evolução máxima")
	var req: Dictionary = EVO_REQUISITOS[evo + 1]
	if int(item.get("forge", 0)) < int(req.plus):
		return _fail("plus", "Precisa de +%d" % int(req.plus))
	if int(item.get("xp", 0)) < int(req.xp):
		return _fail("xp", "XP insuficiente")
	if not _can_pay(0, {"essencia": int(req.ess)}):
		return _fail("recursos", "Essência insuficiente")
	if not _pay(0, {"essencia": int(req.ess)}, "forja_evo"):
		return _fail("recursos", "Não foi possível debitar")
	item["evo"] = evo + 1
	item["raridade"] = str(req.nome).to_lower()
	item["evo_mult"] = float(req.mult)
	save.save_data["inv"][item_index] = item
	save.store()
	materials_changed.emit()
	return {"success": true, "msg": "Evoluiu para %s" % req.nome, "item": item, "evo": evo + 1}

# Compose Espiritual v99 (mapa 3.11) — +13 a +20 com Pontos Espirituais.
const COMPOSE_PONTOS := [
	0,0,0,0,0,0,0,0,0,0,0,0, # +0 a +11
	826686000, 1157360400, 1620304560, 2268426384, 3175796938, 4446115713, 6224561998, 8714386797
]

func compose_spiritual(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var forge := int(item.get("forge", 0))
	if forge < 12 or forge >= 20:
		return _fail("plus", "Compose só de +12 a +19")
	var pontos_nec: int = COMPOSE_PONTOS[forge]
	var pontos := int(save.save_data.get("pontos_espirituais", 0))
	if pontos < pontos_nec:
		return _fail("pontos", "Pontos Espirituais insuficientes")
	save.save_data["pontos_espirituais"] = pontos - pontos_nec
	item["forge"] = forge + 1
	save.save_data["inv"][item_index] = item
	save.store()
	materials_changed.emit()
	return {"success": true, "msg": "Compose +%d" % (forge + 1), "item": item}

# Pedra Encaixada v99 (mapa 3.2) — pd 0-5.
const PD_BONUS := [0.0, 0.05, 0.10, 0.18, 0.28, 0.40]
const PD_CHANCE := [0.9, 0.7, 0.5, 0.3, 0.15]

func polish_pd(item_index: int) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	var item := _equipment_at(save, item_index)
	if item.is_empty():
		return _fail("item", "Item inválido")
	normalize_item(item)
	var pd := int(item.get("pd", 0))
	if pd >= 5:
		return _fail("max_pd", "Pedra máxima")
	var pedra_nivel := pd + 1
	if get_stone_count(pedra_nivel) < 1:
		return _fail("recursos", "Pedra +%d insuficiente" % pedra_nivel)
	# gasta a pedra sempre
	add_stones(pedra_nivel, -1)
	var chance: float = PD_CHANCE[pd]
	if randf() > chance:
		save.store()
		return _fail("falha", "Falhou (pedra perdida)")
	item["pd"] = pd + 1
	item["pd_bonus"] = PD_BONUS[pd + 1]
	save.save_data["inv"][item_index] = item
	save.store()
	materials_changed.emit()
	return {"success": true, "msg": "Pedra encaixada +%d" % (pd + 1), "item": item}

# Fusão de Gemas v99 (mapa 3.3) — 3 iguais → 1 do grau seguinte.
func fuse_gems(gem_id: String, grau: int, quantity: int = 1) -> Dictionary:
	var save := _save()
	if save == null:
		return _fail("save", "Sem save")
	_ensure_save_state()
	if not GEM_IDS.has(gem_id) or grau < 0 or grau >= 2:
		return _fail("gema", "Gema inválida")
	var chave := "%s_%d" % [gem_id, grau]
	var tem := int(save.save_data.get("gem", {}).get(chave, 0))
	var precisa := 3 * quantity
	if tem < precisa:
		return _fail("recursos", "Gemas insuficientes")
	save.save_data["gem"][chave] = tem - precisa
	_ajustar_gema_grau(gem_id, grau, -precisa)
	var nova := "%s_%d" % [gem_id, grau + 1]
	save.save_data["gem"][nova] = int(save.save_data["gem"].get(nova, 0)) + quantity
	_ajustar_gema_grau(gem_id, grau + 1, quantity)
	save.store()
	materials_changed.emit()
	return {"success": true, "msg": "Fundiu %d → %s" % [quantity, nova], "nova": nova}


# Gemas por grau (mapa 3.3: 4 tipos × 3 graus). Chave pública: save.gemas_por_grau.
signal gemas_por_grau_mudou(estado: Dictionary)

const GEM_GRAUS: Array[int] = [0, 1, 2]


func get_gemas_por_grau() -> Dictionary:
	_ensure_save_state()
	_sincronizar_gemas_por_grau()
	var save := _save()
	if save == null or not (save.save_data.get("gemas_por_grau", null) is Dictionary):
		return _gemas_por_grau_padrao()
	return (save.save_data["gemas_por_grau"] as Dictionary).duplicate(true)


func get_gema_por_grau(tipo: String, grau: int) -> int:
	var bloco: Dictionary = get_gemas_por_grau()
	var por_tipo: Variant = bloco.get(tipo, {})
	if not (por_tipo is Dictionary):
		return 0
	return maxi(0, int((por_tipo as Dictionary).get(str(grau), 0)))


func serialize_gemas_por_grau() -> Dictionary:
	return get_gemas_por_grau()


func deserialize_gemas_por_grau(raw: Variant) -> void:
	var save := _save()
	if save == null:
		return
	_ensure_save_state()
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		save.save_data["gemas_por_grau"] = {}
		_sincronizar_gemas_por_grau()
	else:
		save.save_data["gemas_por_grau"] = _sanitizar_gemas_por_grau(raw)
		_espelhar_gemas_legado()
	gemas_por_grau_mudou.emit(get_gemas_por_grau())


func _gemas_por_grau_padrao() -> Dictionary:
	var out: Dictionary = {}
	for gid in GEM_IDS:
		out[gid] = {"0": 0, "1": 0, "2": 0}
	return out


func _sanitizar_gemas_por_grau(raw: Variant) -> Dictionary:
	var out := _gemas_por_grau_padrao()
	if not (raw is Dictionary):
		return out
	var d: Dictionary = raw
	var parece_por_tipo := false
	for gid in GEM_IDS:
		if d.has(gid):
			parece_por_tipo = true
			break
	if parece_por_tipo:
		for gid in GEM_IDS:
			var bloco: Variant = d.get(gid, {})
			if bloco is Dictionary:
				for g in GEM_GRAUS:
					var chave := str(g)
					var v: Variant = (bloco as Dictionary).get(chave, (bloco as Dictionary).get(g, 0))
					out[gid][chave] = maxi(0, int(v)) if (v is int or v is float) else 0
			elif bloco is int or bloco is float:
				out[gid]["0"] = maxi(0, int(bloco))
		return out
	for g in GEM_GRAUS:
		var v2: Variant = d.get(str(g), d.get(g, 0))
		if v2 is int or v2 is float:
			out["dragao"][str(g)] = maxi(0, int(v2))
	return out


func _sincronizar_gemas_por_grau() -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	var gems: Dictionary = save.save_data["gem"]
	var atual: Variant = save.save_data.get("gemas_por_grau", null)
	if not (atual is Dictionary) or (atual as Dictionary).is_empty():
		var migrado := _gemas_por_grau_padrao()
		for gid in GEM_IDS:
			migrado[gid]["0"] = maxi(0, int(gems.get(gid, 0)))
			for g in GEM_GRAUS:
				var chave := "%s_%d" % [gid, g]
				if gems.has(chave):
					migrado[gid][str(g)] = maxi(0, int(gems.get(chave, 0)))
		save.save_data["gemas_por_grau"] = migrado
	else:
		save.save_data["gemas_por_grau"] = _sanitizar_gemas_por_grau(atual)
	_espelhar_gemas_legado()


func _ajustar_gema_grau(tipo: String, grau: int, delta: int) -> void:
	var save := _save()
	if save == null or not GEM_IDS.has(tipo):
		return
	_sincronizar_gemas_por_grau()
	var bloco: Dictionary = save.save_data.get("gemas_por_grau", _gemas_por_grau_padrao())
	if not (bloco.get(tipo, null) is Dictionary):
		bloco[tipo] = {"0": 0, "1": 0, "2": 0}
	var por: Dictionary = bloco[tipo]
	var chave := str(clampi(grau, 0, 2))
	por[chave] = maxi(0, int(por.get(chave, 0)) + delta)
	bloco[tipo] = por
	save.save_data["gemas_por_grau"] = bloco
	_espelhar_gemas_legado()
	gemas_por_grau_mudou.emit(bloco.duplicate(true))


func _espelhar_gemas_legado() -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("gem", null) is Dictionary):
		save.save_data["gem"] = {}
	var gems: Dictionary = save.save_data["gem"]
	var bloco: Dictionary = save.save_data.get("gemas_por_grau", _gemas_por_grau_padrao())
	for gid in GEM_IDS:
		var por: Dictionary = bloco.get(gid, {}) if bloco.get(gid, {}) is Dictionary else {}
		var soma := 0
		for g in GEM_GRAUS:
			var q := maxi(0, int(por.get(str(g), 0)))
			gems["%s_%d" % [gid, g]] = q
			soma += q
		gems[gid] = soma


func preco_compra_pedra(nivel: int) -> int:
	var Precos := load("res://scripts/systems/ForjaPrecosV99.gd")
	if Precos != null:
		return int(Precos.preco_pedra(nivel))
	return 0


func precos_compra_pedras() -> Array:
	var Precos := load("res://scripts/systems/ForjaPrecosV99.gd")
	if Precos != null:
		return Precos.precos()
	return [500, 2000, 6000, 18000, 50000]


func _parse_gema(gem_id: String) -> Dictionary:
	var gid := gem_id.strip_edges().to_lower()
	for tipo in GEM_IDS:
		if gid == tipo or gid == "%s_0" % tipo:
			return {"tipo": tipo, "grau": 0}
		if gid == "%s_1" % tipo:
			return {"tipo": tipo, "grau": 1}
		if gid == "%s_2" % tipo:
			return {"tipo": tipo, "grau": 2}
	return {"tipo": gid, "grau": 0}


func _gema_conhecida(gem_id: String) -> bool:
	var parsed := _parse_gema(gem_id)
	var tipo := str(parsed.get("tipo", ""))
	return GEM_IDS.has(tipo) or gem_defs.has(tipo)


func bonus_gema(gem_id: String) -> float:
	var parsed := _parse_gema(gem_id)
	var tipo := str(parsed.get("tipo", ""))
	var grau := clampi(int(parsed.get("grau", 0)), 0, 2)
	var def: Dictionary = gem_defs.get(tipo, {})
	var tabela: Variant = def.get("bonus_grau", [])
	if tabela is Array and (tabela as Array).size() > grau:
		return float((tabela as Array)[grau])
	# Mapa 3.3: Normal/Refinada/Super.
	const MAPA := {
		"dragao": [0.05, 0.10, 0.15],
		"fenix": [0.05, 0.10, 0.15],
		"tartaruga": [0.02, 0.04, 0.06],
		"furia": [0.05, 0.10, 0.15],
	}
	if MAPA.has(tipo):
		return float(MAPA[tipo][grau])
	return float(def.get("bonus", 0.0))
