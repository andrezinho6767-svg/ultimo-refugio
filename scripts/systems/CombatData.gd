extends RefCounted
# Carrega data/combate.json e completa com as tabelas já existentes no repositório.

const PATH := "res://data/combate.json"
const CRITICAL_PATH := "res://data/critical.json"
const DODGE_PATH := "res://data/dodge.json"
const FURY_PATH := "res://data/fury.json"
const FURY_LEVELS_PATH := "res://data/fury_levels.json"
const MANA_PATH := "res://data/mana.json"
const LIFESTEAL_PATH := "res://data/lifesteal.json"
const PENETRATION_PATH := "res://data/penetration.json"
const REDUCTION_PATH := "res://data/reduction.json"
const PROJECTILES_PATH := "res://data/projectiles.json"
const CLASSES_PATH := "res://data/classes.json"

static var _loaded: bool = false
static var data: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	reload()


static func reload() -> void:
	data = _read_json(PATH)
	_merge_legacy()
	_loaded = true


static func section(name: String) -> Dictionary:
	ensure_loaded()
	var raw: Variant = data.get(name, {})
	return raw if raw is Dictionary else {}


static func pipeline() -> Dictionary:
	return section("pipeline")


static func class_ids() -> Array[String]:
	return ["warrior", "trojan", "archer", "taoist", "ninja"]


static func _merge_legacy() -> void:
	var crit := _read_json(CRITICAL_PATH)
	if not crit.is_empty():
		var c: Dictionary = data.get("critico", {})
		if not c.has("base"):
			c["base"] = float(crit.get("base", 0.05))
		if not c.has("mult_dano"):
			c["mult_dano"] = float(crit.get("mult_dano", 1.5))
		if not c.has("max"):
			c["max"] = float(crit.get("max", 0.75))
		data["critico"] = c
	var mana := _read_json(MANA_PATH)
	if not mana.is_empty():
		var m: Dictionary = data.get("mana", {})
		if not m.has("fallback_max"):
			m["fallback_max"] = float(mana.get("base", 100))
		if not m.has("fallback_regen"):
			m["fallback_regen"] = float(mana.get("regen_por_segundo", 5))
		data["mana"] = m
	var fury := _read_json(FURY_PATH)
	if not fury.is_empty():
		var f: Dictionary = data.get("furia", {})
		if not f.has("max"):
			f["max"] = int(fury.get("max", 100))
		if not f.has("ganho_por_golpe"):
			f["ganho_por_golpe"] = int(fury.get("ganho_por_golpe", 5))
		if not f.has("ganho_por_esquiva"):
			f["ganho_por_esquiva"] = int(fury.get("ganho_por_esquiva", 10))
		if not f.has("duracao_estado"):
			f["duracao_estado"] = float(fury.get("duracao", 15))
		data["furia"] = f
	var levels := _read_json(FURY_LEVELS_PATH)
	if not levels.is_empty():
		var f2: Dictionary = data.get("furia", {})
		var niveis: Dictionary = f2.get("niveis", {})
		for k in levels:
			if levels[k] is Dictionary and not niveis.has(str(k)):
				niveis[str(k)] = {"min": 0, "mult": float(levels[k].get("mult", 1.0))}
		f2["niveis"] = niveis
		data["furia"] = f2
	var ls := _read_json(LIFESTEAL_PATH)
	if not ls.is_empty():
		var l: Dictionary = data.get("roubo_vida", {})
		if not l.has("base"):
			l["base"] = float(ls.get("base", 0.0))
		if not l.has("max"):
			l["max"] = float(ls.get("max", 0.25))
		data["roubo_vida"] = l
	var pen := _read_json(PENETRATION_PATH)
	if not pen.is_empty():
		var p: Dictionary = data.get("penetracao", {})
		if not p.has("pct_max"):
			p["pct_max"] = float(pen.get("max", 0.5))
		data["penetracao"] = p
	var red := _read_json(REDUCTION_PATH)
	if not red.is_empty():
		var r: Dictionary = data.get("reducao", {})
		if not r.has("max_reducao_pct"):
			r["max_reducao_pct"] = float(red.get("max", 0.75))
		data["reducao"] = r
	var proj := _read_json(PROJECTILES_PATH)
	if not proj.is_empty():
		var pr: Dictionary = data.get("projeteis", {})
		var tipos: Dictionary = pr.get("por_tipo", {})
		for tipo in proj:
			if not (proj[tipo] is Dictionary):
				continue
			var row: Dictionary = tipos.get(tipo, {})
			if not row.has("velocidade"):
				row["velocidade"] = float(proj[tipo].get("velocidade", 0.0))
			if not row.has("alcance"):
				row["alcance"] = float(proj[tipo].get("alcance", 0.0))
			tipos[tipo] = row
		pr["por_tipo"] = tipos
		data["projeteis"] = pr
	var classes := _read_json(CLASSES_PATH)
	if not classes.is_empty():
		var c2: Dictionary = data.get("critico", {})
		var por: Dictionary = c2.get("por_classe", {})
		for cid in classes:
			if classes[cid] is Dictionary and not por.has(str(cid)):
				por[str(cid)] = float(classes[cid].get("crit", 0.0))
		c2["por_classe"] = por
		data["critico"] = c2
		var pr2: Dictionary = data.get("projeteis", {})
		var mapa: Dictionary = pr2.get("por_classe", {})
		for cid2 in classes:
			if classes[cid2] is Dictionary and not mapa.has(str(cid2)):
				mapa[str(cid2)] = str(classes[cid2].get("tiro", "corte"))
		pr2["por_classe"] = mapa
		data["projeteis"] = pr2


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
