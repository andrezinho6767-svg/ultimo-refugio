class_name V99Service
extends RefCounted
## Fachada visual: lê InventorySys / ForgeSys / EvolutionSystem / data/*.json
## e as tabelas locais em ui/v99/. Não grava estado quando a API falta.

const TABLES_PATH := "res://ui/v99/v99_tables.json"
const SETS_PATH := "res://data/sets.json"
const MATERIALS_PATH := "res://data/materials.json"
const BLESSING_PATH := "res://data/blessing.json"
const STATS_PATH := "res://data/stats_reference.json"

var host: Node = null
var _tables: Dictionary = {}
var _evolution: Node = null


func bind(node: Node) -> void:
	host = node
	_tables = load_json(TABLES_PATH)


func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func tables() -> Dictionary:
	if _tables.is_empty():
		_tables = load_json(TABLES_PATH)
	return _tables


func blessing_table() -> Dictionary:
	return tables().get("bencao", {}) as Dictionary


func quality_table() -> Dictionary:
	return tables().get("qualidade", {}) as Dictionary


func spirit_table() -> Dictionary:
	return tables().get("espiritual", {}) as Dictionary


func evolution_table() -> Dictionary:
	return tables().get("evolucao", {}) as Dictionary


func sets_table() -> Dictionary:
	var live := load_json(SETS_PATH)
	if not live.is_empty():
		return live
	return {}


func materials_table() -> Dictionary:
	return load_json(MATERIALS_PATH)


func inventory() -> Node:
	return _autoload("InventorySys")


func forge() -> Node:
	return _autoload("ForgeSys")


func equip_sys() -> Node:
	return _autoload("EquipSys")


func save_node() -> Node:
	return _autoload("SaveManager")


func _autoload(name: String) -> Node:
	if host != null:
		return host.get_node_or_null("/root/" + name)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		return tree.root.get_node_or_null(name)
	return null


func ensure_inventory() -> void:
	var inv := inventory()
	if inv != null and inv.has_method("ensure_ready"):
		inv.ensure_ready()


func equipment_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var raw: Array = []
	var save := save_node()
	if save != null and save.save_data.get("inv", null) is Array:
		raw = save.save_data["inv"]
	else:
		var inv := inventory()
		if inv != null and inv.has_method("get_raw_inventory"):
			raw = inv.get_raw_inventory()
	for i in raw.size():
		if raw[i] is Dictionary and str((raw[i] as Dictionary).get("slot", "")) != "":
			var item := ItemData.from_dict(raw[i], i)
			out.append({"kind": "inv", "inv_index": i, "item": item})
	return out


func item_dict(index: int) -> Dictionary:
	# Lê o save direto para não passar por InventorySys.normalize_inventory,
	# que reduz raridades como "divino" ao enum visual do ItemData deste branch.
	var save := save_node()
	if save != null:
		var raw: Variant = save.save_data.get("inv", [])
		if raw is Array and index >= 0 and index < (raw as Array).size() and (raw as Array)[index] is Dictionary:
			return (raw as Array)[index]
	var inv := inventory()
	if inv != null and inv.has_method("get_item_dict"):
		return inv.get_item_dict(index)
	return {}


func item_data(index: int) -> ItemData:
	var raw := item_dict(index)
	if raw.is_empty():
		return null
	return ItemData.from_dict(raw, index)


func gold() -> int:
	var save := save_node()
	if save != null:
		return int(save.save_data.get("ouro", 0))
	var inv := inventory()
	if inv != null and inv.has_method("get_gold"):
		return int(inv.get_gold())
	return 0


func jade() -> int:
	var save := save_node()
	if save == null:
		return 0
	var sd: Dictionary = save.save_data
	if sd.has("jade"):
		return int(sd.get("jade", 0))
	var mat: Variant = sd.get("mat", {})
	if mat is Dictionary:
		return int((mat as Dictionary).get("jade", 0))
	return 0


func mat_count(key: String) -> int:
	var save := save_node()
	if save != null:
		var mat: Variant = save.save_data.get("mat", {})
		if mat is Dictionary and (mat as Dictionary).has(key):
			return int((mat as Dictionary).get(key, 0))
	var inv := inventory()
	if inv != null and inv.has_method("get_materials"):
		var mats: Dictionary = inv.get_materials()
		if mats.has(key):
			return int(mats.get(key, 0))
	return 0


func material_name(key: String) -> String:
	var table := materials_table()
	var outros: Variant = table.get("outros", {})
	if outros is Dictionary and (outros as Dictionary).has(key):
		return str(((outros as Dictionary)[key] as Dictionary).get("nome", key))
	match key:
		"ouro":
			return "Ouro"
		"jade":
			return "Jade"
		"frag_maior":
			return "Fragmento Maior"
		"selo":
			return "Selo Sagrado"
		"frag":
			return "Fragmento Espiritual"
		"essencia":
			return "Essência Celestial"
		"perola":
			return "Pérola do Dragão"
		_:
			return key.capitalize()


func dash(value: Variant) -> String:
	if value == null:
		return "—"
	var s := str(value)
	return "—" if s.strip_edges() == "" else s


func blessing_level(item: Dictionary) -> int:
	return maxi(0, int(item.get("bencao", item.get("bless", 0))))


func quality_level(item: Dictionary) -> int:
	var q: Variant = item.get("qualidade_nivel", item.get("qualidade", 0))
	if q is String and not str(q).is_valid_int():
		return 0
	return clampi(int(q), 0, int(quality_table().get("max", 5)))


func quality_name(level: int) -> String:
	var nomes: Array = quality_table().get("nomes", [])
	if level >= 0 and level < nomes.size():
		return str(nomes[level])
	return "—"


func spirit_level(item: Dictionary, attr: String) -> int:
	var key := _spirit_key(attr)
	var spirit: Variant = item.get("espiritual", {})
	if spirit is Dictionary and (spirit as Dictionary).has(key):
		return int((spirit as Dictionary).get(key, 0))
	return int(item.get("esp_" + key, item.get("esp_" + attr, 0)))


func _spirit_key(attr: String) -> String:
	var aliases: Dictionary = spirit_table().get("aliases", {})
	var k := attr.to_lower()
	return str(aliases.get(k, k))


func rarity_id(item: Dictionary) -> String:
	return str(item.get("raridade", "comum")).to_lower()


func rarity_name(rid: String) -> String:
	var rar: Dictionary = evolution_table().get("raridades", {})
	if rar.has(rid):
		return str((rar[rid] as Dictionary).get("nome", rid.capitalize()))
	return rid.capitalize()


func rarity_mult(rid: String) -> String:
	var rar: Dictionary = evolution_table().get("raridades", {})
	if rar.has(rid):
		return str((rar[rid] as Dictionary).get("mult_evo", "—"))
	return "—"


func preview_bless(item: Dictionary) -> Dictionary:
	var table := blessing_table()
	var current := blessing_level(item)
	var bmax := int(table.get("max", 4))
	var nxt := current + 1
	var row: Dictionary = {}
	var niveis: Dictionary = table.get("niveis", {})
	if niveis.has(str(nxt)):
		row = niveis[str(nxt)]
	var per := float(table.get("bonus_def_vida_por_nivel", 0.02))
	var live := forge() != null and (forge().has_method("bless_item") or forge().has_method("bless"))
	var at_max := current >= bmax
	return {
		"atual": current,
		"proximo": mini(nxt, bmax),
		"max": bmax,
		"efeito_atual": "+%.0f%% DEF e Vida" % (current * per * 100.0),
		"efeito_proximo": "—" if at_max else "+%.0f%% DEF e Vida" % (nxt * per * 100.0),
		"bonus_por_nivel": per,
		"selo": int(row.get("selo", 0)),
		"ouro": int(row.get("ouro", 0)),
		"at_max": at_max,
		"live": live,
		"todo": "" if live else "TODO: implementar ForgeSys.bless_item(item_index).",
		"botao": "Bênção máxima" if at_max else "Abençoar +1",
		"niveis_lista": _bless_level_lines(table),
	}


func _bless_level_lines(table: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	var niveis: Dictionary = table.get("niveis", {})
	var per := float(table.get("bonus_def_vida_por_nivel", 0.02))
	lines.append("Nível 0: sem bênção")
	for i in range(1, int(table.get("max", 4)) + 1):
		var row: Dictionary = niveis.get(str(i), {})
		lines.append("Nível %d: %s selo · %s ouro · +%.0f%% DEF/Vida" % [
			i,
			dash(row.get("selo", "—")),
			dash(row.get("ouro", "—")),
			i * per * 100.0,
		])
	return lines


func preview_quality(item: Dictionary) -> Dictionary:
	var table := quality_table()
	var current := quality_level(item)
	var qmax := int(table.get("max", 5))
	var nxt := current + 1
	var row: Dictionary = {}
	var niveis: Dictionary = table.get("niveis", {})
	if niveis.has(str(nxt)):
		row = niveis[str(nxt)]
	var live := forge() != null and forge().has_method("upgrade_quality")
	var at_max := current >= qmax
	var nome_atual := quality_name(current)
	var nome_prox := quality_name(nxt) if not at_max else "—"
	var botao := "Qualidade máxima" if at_max else "Melhorar Qualidade: %s → %s" % [nome_atual, nome_prox]
	return {
		"atual": current,
		"proximo": mini(nxt, qmax),
		"max": qmax,
		"nome_atual": nome_atual,
		"nome_proximo": nome_prox,
		"bonus_atual": current * float(table.get("bonus_por_nivel", 0.03)),
		"bonus_proximo": 0.0 if at_max else nxt * float(table.get("bonus_por_nivel", 0.03)),
		"frag": int(row.get("frag", 0)),
		"jade": int(row.get("jade", 0)),
		"ouro": int(row.get("ouro", 0)),
		"api_frag": int(table.get("api_custo_frag_fixo", 2)),
		"at_max": at_max,
		"live": live,
		"todo": "" if live else "TODO: implementar ForgeSys.upgrade_quality(item_index).",
		"botao": botao,
	}


func preview_spirit(item: Dictionary, attr: String) -> Dictionary:
	var table := spirit_table()
	var current := spirit_level(item, attr)
	var smax_table := int(table.get("max", 20))
	var smax_api := int(table.get("max_api_neste_branch", 10))
	var live := forge() != null and forge().has_method("forge_spiritual")
	var cap := smax_api if live else smax_table
	var at_max := current >= cap
	var ouro := int(table.get("ouro_base", 50)) + current * int(table.get("ouro_por_nivel", 30))
	return {
		"attr": attr,
		"atual": current,
		"proximo": current if at_max else current + 1,
		"max_tabela": smax_table,
		"max_api": smax_api,
		"flat": int(table.get("flat_por_nivel", 1)),
		"essencia": int(table.get("custo_essencia", 1)),
		"ouro": ouro,
		"at_max": at_max,
		"live": live,
		"todo": "" if live else "TODO: implementar ForgeSys.forge_spiritual(item_index, attribute).",
		"botao": "Refino máximo" if at_max else "Refinar +1",
		"efeito_atual": "+%d %s" % [current * int(table.get("flat_por_nivel", 1)), attr],
		"efeito_proximo": "—" if at_max else "+%d %s" % [(current + 1) * int(table.get("flat_por_nivel", 1)), attr],
	}


func preview_evolve(item: Dictionary) -> Dictionary:
	var table := evolution_table()
	var rid := rarity_id(item)
	var plus := int(item.get("forge", item.get("plus", 0)))
	var live_node := _evolution_node()
	var live := live_node != null and live_node.has_method("evolve_item")
	var passo_api: Dictionary = table.get("passo_api_neste_branch", {})
	var next_id := "—"
	var custos := {"essencia": 0, "frag_maior": 0, "perola": 0, "ouro": 0, "plus_min": 0}
	var cadeia: Array = table.get("cadeia_compose", [])
	var idx := cadeia.find(rid)
	if idx >= 0 and idx < cadeia.size() - 1:
		next_id = str(cadeia[idx + 1])
		var rar: Dictionary = table.get("raridades", {})
		var next_lv := int((rar.get(next_id, {}) as Dictionary).get("nivel", 0))
		var passos: Dictionary = table.get("passos_compose", {})
		if passos.has(str(next_lv)):
			var row: Dictionary = passos[str(next_lv)]
			custos = {
				"essencia": int(row.get("essencia", 0)),
				"frag_maior": int(row.get("frag_maior", 0)),
				"perola": int(row.get("perola", 0)),
				"ouro": int(row.get("ouro", 0)),
				"plus_min": int(row.get("plus_min", 0)),
			}
	elif rid == str(passo_api.get("de", "divino")):
		next_id = str(passo_api.get("para", "transcendente"))
		custos["essencia"] = int(passo_api.get("essencia", 1))
		custos["plus_min"] = int(passo_api.get("plus_min", 12))
	var at_max := next_id == "—"
	var can_api := live and rid == "divino" and plus >= 12
	var plus_min := int(custos.get("plus_min", 0))
	var bloqueio := ""
	if rid != "divino" and cadeia.find(rid) < 0:
		bloqueio = "A evolução da tabela começa em Divino +12."
		next_id = "celestial" if (table.get("cadeia_compose", []) as Array).has("celestial") else str(passo_api.get("para", "transcendente"))
		at_max = false
		custos["plus_min"] = 12
		custos["essencia"] = 1
		plus_min = 12
	elif at_max:
		bloqueio = "Raridade máxima"
	elif plus < plus_min:
		bloqueio = "Precisa de +%d." % plus_min
	return {
		"atual_id": rid,
		"atual_nome": rarity_name(rid),
		"atual_mult": rarity_mult(rid),
		"proximo_id": next_id,
		"proximo_nome": "—" if next_id == "—" else rarity_name(next_id),
		"proximo_mult": "—" if next_id == "—" else rarity_mult(next_id),
		"plus": plus,
		"custos": custos,
		"at_max": at_max,
		"bloqueio": bloqueio,
		"live": live,
		"can_api": can_api,
		"todo": "" if live else "TODO: EvolutionSystem.evolve_item(item_index) indisponível.",
		"botao": "Evolução máxima" if at_max else "Evoluir Raridade",
		"api_destino": str(passo_api.get("para", "transcendente")),
	}


func _evolution_node() -> Node:
	var existing := _autoload("EvolutionSystem")
	if existing != null:
		return existing
	if host == null:
		return null
	if _evolution != null and is_instance_valid(_evolution):
		return _evolution
	if not ResourceLoader.exists("res://scripts/systems/EvolutionSystem.gd"):
		return null
	var script: Script = load("res://scripts/systems/EvolutionSystem.gd")
	if script == null:
		return null
	_evolution = script.new()
	_evolution.name = "V99EvolutionAdapter"
	host.add_child(_evolution)
	return _evolution


func execute_bless(index: int) -> Dictionary:
	var item := item_dict(index)
	var prev := preview_bless(item)
	if prev.get("at_max", false):
		return {"success": false, "preview": true, "msg": "Bênção já está no nível 4."}
	var f := forge()
	if f != null and f.has_method("bless_item"):
		return f.bless_item(index)
	if f != null and f.has_method("bless"):
		return f.bless(index)
	return {
		"success": false,
		"preview": true,
		"msg": "Preview: bênção não gravada. %s" % str(prev.get("todo", "")),
	}


func execute_quality(index: int) -> Dictionary:
	var f := forge()
	if f != null and f.has_method("upgrade_quality"):
		return f.upgrade_quality(index)
	return {"success": false, "preview": true, "msg": "Preview: ForgeSys.upgrade_quality ausente."}


func execute_spirit(index: int, attr: String) -> Dictionary:
	var f := forge()
	if f != null and f.has_method("forge_spiritual"):
		return f.forge_spiritual(index, attr)
	return {"success": false, "preview": true, "msg": "Preview: ForgeSys.forge_spiritual ausente."}


func execute_evolve(index: int) -> Dictionary:
	var node := _evolution_node()
	if node != null and node.has_method("evolve_item"):
		return node.evolve_item(index)
	return {"success": false, "preview": true, "msg": "Preview: EvolutionSystem.evolve_item ausente."}


func equipped_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var eq := equip_sys()
	if eq != null:
		var bag: Variant = eq.get("equipped")
		if bag is Dictionary:
			for slot in bag:
				var it: Variant = bag[slot]
				if it is Dictionary and not (it as Dictionary).is_empty():
					out.append(it)
	var save := save_node()
	if out.is_empty() and save != null:
		var saved: Variant = save.save_data.get("eq", {})
		if saved is Dictionary:
			for slot in saved:
				var it2: Variant = saved[slot]
				if it2 is Dictionary and not (it2 as Dictionary).is_empty():
					out.append(it2)
	return out


func owned_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var save := save_node()
	if save != null:
		var raw_inv: Variant = save.save_data.get("inv", [])
		if raw_inv is Array:
			for raw in raw_inv:
				if raw is Dictionary:
					out.append(raw)
			return out
	var inv := inventory()
	if inv != null and inv.has_method("get_raw_inventory"):
		for raw in inv.get_raw_inventory():
			if raw is Dictionary:
				out.append(raw)
	return out


func item_set_id(item: Dictionary) -> String:
	for key in ["set", "set_id", "conjunto", "setId"]:
		if item.has(key) and str(item.get(key, "")).strip_edges() != "":
			return str(item.get(key)).to_lower()
	var nome := str(item.get("nome", "")).to_lower()
	var sets := sets_table()
	for sid in sets:
		var info: Dictionary = sets[sid] if sets[sid] is Dictionary else {}
		var snome := str(info.get("nome", sid)).to_lower()
		if str(sid) in nome or snome in nome:
			return str(sid)
	return ""


func sets_status() -> Array[Dictionary]:
	var sets := sets_table()
	var equipped := equipped_items()
	var owned := owned_items()
	var out: Array[Dictionary] = []
	for sid in sets:
		var info: Dictionary = sets[sid] if sets[sid] is Dictionary else {}
		var need := int(info.get("pecas", 0))
		var eq_n := 0
		var own_n := 0
		for it in equipped:
			if item_set_id(it) == str(sid):
				eq_n += 1
		for it in owned:
			if item_set_id(it) == str(sid):
				own_n += 1
		var bonus: Dictionary = info.get("bonus", {}) if info.get("bonus", {}) is Dictionary else {}
		out.append({
			"id": str(sid),
			"nome": str(info.get("nome", sid)),
			"pecas": need,
			"equipadas": eq_n,
			"possuidas": own_n,
			"bonus": bonus,
			"ativo": eq_n >= need and need > 0,
			"bonus_2": "—",
			"bonus_4": "—",
			"bonus_6": "—",
		})
	return out


func format_bonus(bonus: Dictionary) -> String:
	if bonus.is_empty():
		return "—"
	var parts: PackedStringArray = []
	for k in bonus:
		var v: Variant = bonus[k]
		var num := float(v)
		if absf(num) > 0.0 and absf(num) < 1.0:
			parts.append("%s +%.0f%%" % [str(k), num * 100.0])
		else:
			parts.append("%s +%s" % [str(k), str(int(num) if is_equal_approx(num, roundf(num)) else num)])
	return ", ".join(parts)
