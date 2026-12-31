extends RefCounted
## Leitura de slots, classes, stats, gemas e sets. Não grava save.

const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

const SLOT_ALIASES := {
	"elmo": "capacete",
	"capacete": "capacete",
	"escudo": "secundaria",
	"secundaria": "secundaria",
}

const CLASS_GLYPHS := {
	"warrior": "🛡",
	"trojan": "⚔",
	"archer": "🏹",
	"taoist": "☯",
	"ninja": "✦",
}

const CLASS_BLURB := {
	"warrior": "Tanque de linha de frente. Lança e onda de choque, com muita vida.",
	"trojan": "Duelista agressivo. Lâminas duplas e corte em área curta.",
	"archer": "Atirador de longo alcance. Flechas e crítico elevado.",
	"taoist": "Conjurador. Talismãs, alcance médio e dano mágico.",
	"ninja": "Assassino veloz. Katana, shuriken e alta mobilidade.",
}

const STAT_ORDER := ["atk", "def", "vida", "vel", "crit"]

const STAT_LABELS := {
	"atk": "Ataque",
	"def": "Defesa",
	"vida": "Vida",
	"hp": "Vida",
	"vel": "Velocidade",
	"crit": "Crítico",
	"atk_mag": "Ataque mágico",
	"reducao": "Redução",
}


static func load_json(path: String) -> Variant:
	return Catalog.load_json(path)


static func save_data(host: Node) -> Dictionary:
	return Catalog.save_data(host)


static func slot_defs() -> Dictionary:
	var raw: Variant = load_json("res://data/slots.json")
	return raw if raw is Dictionary else {}


static func slot_ids() -> Array[String]:
	var ids: Array[String] = []
	var defs := slot_defs()
	for k in defs.keys():
		ids.append(str(k))
	if ids.is_empty():
		ids = ["capacete", "armadura", "arma", "secundaria", "colar", "anel", "pulseira", "botas", "acessorio", "asas", "montaria", "reliquia", "mascote", "cinto", "luvas"]
	return ids


static func slot_label(slot: String) -> String:
	var defs := slot_defs()
	if defs.has(slot) and defs[slot] is Dictionary:
		return str((defs[slot] as Dictionary).get("nome", slot.capitalize()))
	return str(ItemData.SLOT_LABELS.get(slot, slot.capitalize()))


static func canonical_slot(slot: String) -> String:
	var key := slot.strip_edges().to_lower()
	return str(SLOT_ALIASES.get(key, key))


static func slots_match(a: String, b: String) -> bool:
	if a == "" or b == "":
		return false
	return canonical_slot(a) == canonical_slot(b)


static func class_defs() -> Dictionary:
	var raw: Variant = load_json("res://data/classes.json")
	return raw if raw is Dictionary else {}


static func class_ids() -> Array[String]:
	var ids: Array[String] = []
	var defs := class_defs()
	for k in defs.keys():
		ids.append(str(k))
	if ids.is_empty():
		ids = ["warrior", "trojan", "archer", "taoist", "ninja"]
	return ids


static func class_multipliers() -> Dictionary:
	var raw: Variant = load_json("res://data/class_multipliers.json")
	return raw if raw is Dictionary else {}


static func skills_defs() -> Dictionary:
	var raw: Variant = load_json("res://data/skills.json")
	return raw if raw is Dictionary else {}


static func sets_defs() -> Dictionary:
	var raw: Variant = load_json("res://data/sets.json")
	return raw if raw is Dictionary else {}


static func gems_defs() -> Dictionary:
	var raw: Variant = load_json("res://data/gems.json")
	return raw if raw is Dictionary else {}


static func class_name_pt(key: String) -> String:
	return String(Catalog.CLASS_PT.get(key, key.capitalize()))


static func class_glyph(key: String) -> String:
	return str(CLASS_GLYPHS.get(key, "♛"))


static func equipped_map(host: Node) -> Dictionary:
	# Não chama EquipSys._load_from_save: save() grava a mesma referência de
	# `equipped` em save_data.eq, e o reload faz equipped.clear() e apaga o save.
	var merged: Dictionary = {}
	var sd := save_data(host)
	var saved: Variant = sd.get("eq", {})
	if saved is Dictionary:
		for slot in (saved as Dictionary).keys():
			merged[str(slot)] = (saved as Dictionary)[slot]
	var eq_sys := host.get_node_or_null("/root/EquipSys")
	if eq_sys != null and eq_sys.get("equipped") is Dictionary:
		var live: Dictionary = eq_sys.get("equipped")
		for slot in live.keys():
			var item: Variant = live[slot]
			if item is Dictionary and not (item as Dictionary).is_empty() and str((item as Dictionary).get("nome", "")) != "":
				merged[str(slot)] = item
	return merged


static func equipped_item(host: Node, slot: String) -> Dictionary:
	var eq := equipped_map(host)
	var raw: Variant = eq.get(slot, {})
	if raw is Dictionary and not (raw as Dictionary).is_empty() and str((raw as Dictionary).get("nome", "")) != "":
		return raw
	# Compatibilidade: item gravado sob alias (elmo/capacete).
	for k in eq.keys():
		if slots_match(str(k), slot):
			var alt: Variant = eq[k]
			if alt is Dictionary and not (alt as Dictionary).is_empty() and str((alt as Dictionary).get("nome", "")) != "":
				return alt
	return {}


static func item_from_raw(raw: Dictionary, index: int = -1) -> ItemData:
	return ItemData.from_dict(raw, index)


static func compatible_bag_items(host: Node, slot: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var inv := host.get_node_or_null("/root/InventorySys")
	if inv == null:
		return out
	if inv.has_method("ensure_ready"):
		inv.call("ensure_ready")
	var entries: Array = inv.call("get_entries", "equipamento")
	for entry in entries:
		if not (entry is Dictionary):
			continue
		var item: ItemData = entry.get("item") as ItemData
		if item == null or not item.is_equipment():
			continue
		if slots_match(item.slot, slot) or item.slot == "":
			out.append({
				"inv_index": int(entry.get("inv_index", -1)),
				"item": item,
			})
	return out


static func xp_needed(level: int) -> int:
	var cfg: Variant = load_json("res://data/xp.json")
	var formula := "100 * nivel^1.5"
	if cfg is Dictionary:
		formula = str((cfg as Dictionary).get("xp_para_nivel", formula))
	if formula.find("^") >= 0:
		return int(round(100.0 * pow(float(maxi(1, level)), 1.5)))
	return 100 * maxi(1, level)


static func current_xp(sd: Dictionary) -> int:
	if sd.has("xp_prog"):
		return int(sd.get("xp_prog", 0))
	return int(sd.get("xp", 0))


static func stat_key(key: String) -> String:
	var k := key.strip_edges().to_lower()
	if k == "hp":
		return "vida"
	if k == "speed":
		return "vel"
	return k


static func empty_stats() -> Dictionary:
	return {"atk": 0.0, "def": 0.0, "vida": 0.0, "vel": 0.0, "crit": 0.0}


static func add_stats(dst: Dictionary, src: Dictionary, scale: float = 1.0) -> void:
	for k in src.keys():
		var nk := stat_key(str(k))
		dst[nk] = float(dst.get(nk, 0.0)) + float(src[k]) * scale


static func item_stats(raw: Dictionary) -> Dictionary:
	var out := empty_stats()
	var stats: Variant = raw.get("stats", {})
	if stats is Dictionary:
		add_stats(out, stats)
	return out


static func class_base_stats(class_key: String, level: int) -> Dictionary:
	var cdef: Dictionary = class_defs().get(class_key, {})
	var vida_m := float(cdef.get("vida", 1.0))
	var dano_m := float(cdef.get("dano", 1.0))
	var vel_m := float(cdef.get("vel", 1.0))
	var crit := float(cdef.get("crit", 0.0))
	var stats := {
		"atk": 18.0 * dano_m,
		"def": 0.0,
		"vida": 120.0 * vida_m,
		"vel": 5.2 * vel_m,
		"crit": crit * 100.0,
	}
	var passiva: Variant = cdef.get("passiva", [])
	if passiva is Array and (passiva as Array).size() >= 2 and (passiva as Array)[1] is Array:
		var tiers: Array = (passiva as Array)[1]
		if not tiers.is_empty():
			var tier := 2 if level >= 10 else (1 if level >= 5 else 0)
			tier = clampi(tier, 0, tiers.size() - 1)
			var v := float(tiers[tier])
			match str((passiva as Array)[0]):
				"vida":
					stats["vida"] = float(stats["vida"]) + v
				"ataque %":
					stats["atk"] = float(stats["atk"]) * (1.0 + v / 100.0)
				"crítico %":
					stats["crit"] = float(stats["crit"]) + v
				"defesa":
					stats["def"] = float(stats["def"]) + v
				"velocidade":
					stats["vel"] = minf(7.8, float(stats["vel"]) * (1.0 + v / 100.0))
	return stats


static func equipment_flat_stats(host: Node) -> Dictionary:
	var total := empty_stats()
	var eq_sys := host.get_node_or_null("/root/EquipSys")
	if eq_sys != null and eq_sys.has_method("get_total_stats"):
		var raw: Variant = eq_sys.call("get_total_stats")
		if raw is Dictionary:
			add_stats(total, raw)
			return total
	for slot in slot_ids():
		var item := equipped_item(host, slot)
		if not item.is_empty():
			add_stats(total, item_stats(item))
	return total


static func gem_bonus_stats(host: Node) -> Dictionary:
	var total := empty_stats()
	var catalog := gems_defs()
	for slot in slot_ids():
		var item := equipped_item(host, slot)
		if item.is_empty():
			continue
		var gems: Variant = item.get("gems", [])
		if not (gems is Array):
			continue
		for gid in gems:
			var info: Variant = catalog.get(str(gid), {})
			if not (info is Dictionary):
				continue
			var tipo := str((info as Dictionary).get("tipo", ""))
			var bonus := float((info as Dictionary).get("bonus", 0.0))
			match tipo:
				"atk_fisico":
					total["atk"] = float(total["atk"]) + bonus * 100.0
				"atk_magico":
					total["atk_mag"] = float(total.get("atk_mag", 0.0)) + bonus * 100.0
				"reducao":
					total["reducao"] = float(total.get("reducao", 0.0)) + bonus * 100.0
					total["def"] = float(total["def"]) + bonus * 100.0
				"crit":
					total["crit"] = float(total["crit"]) + bonus * 100.0
				_:
					total[stat_key(tipo)] = float(total.get(stat_key(tipo), 0.0)) + bonus * 100.0
	return total


static func item_set_id(raw: Dictionary) -> String:
	for key in ["set", "set_id", "conjunto"]:
		var v := str(raw.get(key, "")).strip_edges().to_lower()
		if v != "":
			return v
	var nome := str(raw.get("nome", "")).to_lower()
	if "drag" in nome:
		return "dragao"
	if "fênix" in nome or "fenix" in nome:
		return "fenix"
	if "tartaruga" in nome:
		return "tartaruga"
	return ""


static func set_progress(host: Node) -> Array[Dictionary]:
	var counts: Dictionary = {}
	for slot in slot_ids():
		var item := equipped_item(host, slot)
		if item.is_empty():
			continue
		var sid := item_set_id(item)
		if sid == "":
			continue
		counts[sid] = int(counts.get(sid, 0)) + 1
	var out: Array[Dictionary] = []
	var defs := sets_defs()
	for k in defs.keys():
		var s: Dictionary = defs[k]
		var need := int(s.get("pecas", 3))
		var have := int(counts.get(str(k), 0))
		out.append({
			"id": str(k),
			"nome": str(s.get("nome", k)),
			"pecas": need,
			"equipadas": have,
			"ativo": have >= need,
			"bonus": s.get("bonus", {}),
		})
	return out


static func set_bonus_stats(host: Node) -> Dictionary:
	var total := empty_stats()
	for row in set_progress(host):
		if not bool(row.get("ativo", false)):
			continue
		var bonus: Variant = row.get("bonus", {})
		if not (bonus is Dictionary):
			continue
		for k in (bonus as Dictionary).keys():
			var nk := stat_key(str(k))
			var val := float((bonus as Dictionary)[k])
			if absf(val) <= 1.0 and nk in ["atk", "def", "crit", "atk_mag", "reducao"]:
				total[nk] = float(total.get(nk, 0.0)) + val * 100.0
			else:
				total[nk] = float(total.get(nk, 0.0)) + val
	return total


static func snapshot(host: Node) -> Dictionary:
	var sd := save_data(host)
	var key := Catalog.class_key(sd)
	var level := int(sd.get("nivel", 1))
	var base := class_base_stats(key, level)
	var equip := equipment_flat_stats(host)
	var gems := gem_bonus_stats(host)
	var sets := set_bonus_stats(host)
	var total := empty_stats()
	add_stats(total, base)
	add_stats(total, equip)
	# Gemas e sets entram como percentual sobre base+equipamento quando o valor é %.
	for k in ["atk", "def", "crit"]:
		var pct := float(gems.get(k, 0.0)) + float(sets.get(k, 0.0))
		if pct != 0.0:
			total[k] = float(total[k]) * (1.0 + pct / 100.0)
	total["vida"] = float(total["vida"]) + float(sets.get("vida", 0.0))
	var power := int(sd.get("pb", 0))
	if power <= 0:
		power = int(round(float(total["atk"]) * 2.0 + float(total["def"]) * 2.0 + float(total["vida"]) + float(total["vel"]) * 4.0 + float(total["crit"])))
	return {
		"save": sd,
		"class_key": key,
		"level": level,
		"xp": current_xp(sd),
		"xp_needed": xp_needed(level),
		"power": power,
		"base": base,
		"equip": equip,
		"gems": gems,
		"sets": sets,
		"total": total,
		"set_rows": set_progress(host),
	}


static func compare_stats(equipped_raw: Dictionary, candidate: ItemData) -> Array[Dictionary]:
	var left := item_stats(equipped_raw) if not equipped_raw.is_empty() else empty_stats()
	var right := empty_stats()
	if candidate != null:
		add_stats(right, candidate.stats)
	var keys: Array[String] = []
	for k in STAT_ORDER:
		keys.append(k)
	for k in left.keys():
		if not keys.has(str(k)):
			keys.append(str(k))
	for k in right.keys():
		if not keys.has(str(k)):
			keys.append(str(k))
	var rows: Array[Dictionary] = []
	for k in keys:
		var a := float(left.get(k, 0.0))
		var b := float(right.get(k, 0.0))
		if a == 0.0 and b == 0.0:
			continue
		rows.append({
			"key": k,
			"label": str(STAT_LABELS.get(k, k.capitalize())),
			"equipped": a,
			"candidate": b,
			"delta": b - a,
		})
	return rows


static func format_num(v: float) -> String:
	if absf(v - roundf(v)) < 0.05:
		return str(int(round(v)))
	return "%.1f" % v


static func can_equip_api(host: Node) -> bool:
	var eq := host.get_node_or_null("/root/ItemEquip")
	return eq != null and eq.has_method("equip_from_inventory") and eq.has_method("unequip_to_inventory")


static func can_change_class(host: Node) -> bool:
	return host.get_node_or_null("/root/SaveManager") != null
