extends RefCounted
# Coleta stats de combate a partir da classe, equipamento, gemas, talentos e buffs.
# Não altera a fórmula base de ItemStats / ForgeSys.

const _Data := preload("res://scripts/systems/CombatData.gd")
const _ItemAdvanced := preload("res://scripts/systems/ItemAdvanced.gd")


static func coletar(hero_class: String, equipamento: Dictionary = {}, extras: Dictionary = {}) -> Dictionary:
	_Data.ensure_loaded()
	var classe := hero_class.to_lower()
	var crit_cfg := _Data.section("critico")
	var dodge_cfg := _Data.section("esquiva")
	var ls_cfg := _Data.section("roubo_vida")
	var pen_cfg := _Data.section("penetracao")
	var red_cfg := _Data.section("reducao")
	var mana_cfg := _Data.section("mana")
	var fury_cfg := _Data.section("furia")
	var crit_cls: Dictionary = crit_cfg.get("por_classe", {})
	var dodge_cls: Dictionary = dodge_cfg.get("por_classe", {})
	var prec_cls: Dictionary = dodge_cfg.get("precisao_por_classe", {})
	var ls_cls: Dictionary = ls_cfg.get("por_classe", {})
	var pen_cls: Dictionary = pen_cfg.get("por_classe", {})
	var red_cls: Dictionary = red_cfg.get("por_classe", {})
	var mana_cls: Dictionary = mana_cfg.get("por_classe", {})
	var fury_cls: Dictionary = fury_cfg.get("por_classe", {})
	var pen_row: Dictionary = pen_cls.get(classe, {})
	var red_row: Dictionary = red_cls.get(classe, {})
	var mana_row: Dictionary = mana_cls.get(classe, {})
	var fury_row: Dictionary = fury_cls.get(classe, {})
	var out := {
		"classe": classe,
		"crit": float(crit_cls.get(classe, crit_cfg.get("base", 0.05))),
		"crit_dano": float((crit_cfg.get("mult_dano_por_classe", {}) as Dictionary).get(classe, crit_cfg.get("mult_dano", 1.5))),
		"resist_crit": 0.0,
		"esquiva": float(dodge_cls.get(classe, dodge_cfg.get("chance_base", 0.03))),
		"precisao": float(prec_cls.get(classe, dodge_cfg.get("precisao_base", 0.92))),
		"roubo_vida": float(ls_cls.get(classe, ls_cfg.get("base", 0.0))),
		"penetracao_flat": float(pen_row.get("flat", pen_cfg.get("flat_base", 0.0))),
		"penetracao_pct": float(pen_row.get("pct", pen_cfg.get("pct_base", 0.0))),
		"armadura": float(red_row.get("armadura", 0.0)),
		"reducao": float(red_row.get("reducao", 0.0)),
		"mana_max": float(mana_row.get("max", mana_cfg.get("fallback_max", 100.0))),
		"mana_regen": float(mana_row.get("regen", mana_cfg.get("fallback_regen", 5.0))),
		"furia_max": float(fury_row.get("max", fury_cfg.get("max", 100))),
		"furia_ganho": float(fury_row.get("ganho_mult", 1.0)),
	}
	_somar_equipamento(out, equipamento)
	_somar_gemas(out, extras.get("gemas", []))
	_somar_extras(out, extras)
	_tetos(out)
	return out


static func de_nos(hero_class: String) -> Dictionary:
	var eq_stats := {}
	var gemas: Array = []
	var extras := {}
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var eq := tree.root.get_node_or_null("EquipSys")
		if eq != null and eq.has_method("get_total_stats"):
			eq_stats = eq.get_total_stats()
		if eq != null and eq.has_method("list_slots") and eq.has_method("get_equipped"):
			for slot in eq.list_slots():
				var item: Dictionary = eq.get_equipped(str(slot))
				var gems: Variant = item.get("gems", [])
				if gems is Array:
					for g in gems:
						gemas.append(str(g))
		var talents := tree.root.get_node_or_null("Talents")
		if talents != null and talents.has_method("get_bonuses"):
			var b: Dictionary = talents.get_bonuses(hero_class)
			extras["crit"] = float(b.get("crit_flat", 0.0))
			extras["mana"] = float(b.get("mana_max", 0.0))
		var buffs := tree.root.get_node_or_null("Buffs")
		if buffs != null and buffs.has_method("get_bonus"):
			extras["crit"] = float(extras.get("crit", 0.0)) + float(buffs.get_bonus("crit"))
	extras["gemas"] = gemas
	return coletar(hero_class, eq_stats, extras)


static func stats_inimigo(onda: int = 1, elite: bool = false, chefe: bool = false) -> Dictionary:
	_Data.ensure_loaded()
	var cfg := _Data.section("inimigos")
	var arm := float(cfg.get("armadura_base", 8.0)) + float(cfg.get("armadura_por_onda", 1.2)) * float(maxi(0, onda - 1))
	var resist := float(cfg.get("resist_crit", 0.0))
	if elite:
		arm += float(cfg.get("armadura_elite", 10.0))
		resist = float(cfg.get("resist_crit_elite", 0.05))
	if chefe:
		arm += float(cfg.get("armadura_chefe", 22.0))
		resist = float(cfg.get("resist_crit_chefe", 0.1))
	return {
		"armadura": arm,
		"reducao": float(cfg.get("reducao", 0.0)),
		"esquiva": float(cfg.get("esquiva", 0.02)),
		"precisao": float(cfg.get("precisao", 0.88)),
		"crit": float(cfg.get("crit", 0.04)),
		"resist_crit": resist,
		"penetracao_flat": 0.0,
		"penetracao_pct": 0.0,
		"roubo_vida": 0.0,
		"crit_dano": 1.5,
	}


static func _somar_equipamento(out: Dictionary, equipamento: Dictionary) -> void:
	if equipamento.is_empty():
		return
	var aliases: Dictionary = _Data.section("itens_stats").get("aliases", {})
	var perc: Array = _Data.section("itens_stats").get("percentuais", [])
	var norm := {}
	for k in equipamento:
		var key := str(k)
		if aliases.has(key):
			key = str(aliases[key])
		norm[key] = equipamento[k]
	if norm.has("crit"):
		out["crit"] = float(out["crit"]) + _como_fracao(float(norm["crit"]), perc.has("crit"))
	if norm.has("esquiva"):
		out["esquiva"] = float(out["esquiva"]) + _como_fracao(float(norm["esquiva"]), true)
	if norm.has("precisao"):
		out["precisao"] = float(out["precisao"]) + _como_fracao(float(norm["precisao"]), true)
	if norm.has("roubo_vida"):
		out["roubo_vida"] = float(out["roubo_vida"]) + _como_fracao(float(norm["roubo_vida"]), true)
	if norm.has("penetracao_flat"):
		out["penetracao_flat"] = float(out["penetracao_flat"]) + float(norm["penetracao_flat"])
	if norm.has("penetracao_pct"):
		out["penetracao_pct"] = float(out["penetracao_pct"]) + _como_fracao(float(norm["penetracao_pct"]), true)
	if norm.has("reducao"):
		out["reducao"] = float(out["reducao"]) + _como_fracao(float(norm["reducao"]), true)
	if norm.has("resist_crit"):
		out["resist_crit"] = float(out["resist_crit"]) + _como_fracao(float(norm["resist_crit"]), true)
	if norm.has("mana"):
		out["mana_max"] = float(out["mana_max"]) + float(norm["mana"])
	if norm.has("furia"):
		out["furia_max"] = float(out["furia_max"]) + float(norm["furia"])
	if norm.has("armadura"):
		out["armadura"] = float(out["armadura"]) + float(norm["armadura"])
	if norm.has("def"):
		var fator := float(_Data.section("reducao").get("def_equip_para_armadura", 1.0))
		out["armadura"] = float(out["armadura"]) + float(norm["def"]) * fator


static func _somar_gemas(out: Dictionary, gemas: Array) -> void:
	var tabela: Dictionary = _Data.section("gemas_combate")
	for g in gemas:
		var parsed: Dictionary = _ItemAdvanced.parse_gem(str(g))
		var gid := str(parsed.get("id", str(g)))
		var grau := int(parsed.get("grau", 1))
		var row: Variant = tabela.get(gid, {})
		if not (row is Dictionary):
			continue
		var escala := 1.0 + 0.25 * float(maxi(0, grau - 1))
		for k in row:
			if str(k) == "descricao":
				continue
			var dest := str(k)
			if dest == "mana":
				out["mana_max"] = float(out["mana_max"]) + float(row[k]) * escala
			elif dest == "furia_ganho":
				out["furia_ganho"] = float(out["furia_ganho"]) + float(row[k]) * escala
			elif out.has(dest):
				out[dest] = float(out[dest]) + float(row[k]) * escala


static func _somar_extras(out: Dictionary, extras: Dictionary) -> void:
	if extras.has("crit"):
		out["crit"] = float(out["crit"]) + float(extras["crit"])
	if extras.has("mana"):
		out["mana_max"] = float(out["mana_max"]) + float(extras["mana"])
	if extras.has("esquiva"):
		out["esquiva"] = float(out["esquiva"]) + float(extras["esquiva"])
	if extras.has("roubo_vida"):
		out["roubo_vida"] = float(out["roubo_vida"]) + float(extras["roubo_vida"])


static func _tetos(out: Dictionary) -> void:
	var crit_cfg := _Data.section("critico")
	var dodge_cfg := _Data.section("esquiva")
	var ls_cfg := _Data.section("roubo_vida")
	var pen_cfg := _Data.section("penetracao")
	var red_cfg := _Data.section("reducao")
	out["crit"] = clampf(float(out["crit"]), 0.0, float(crit_cfg.get("max", 0.75)))
	out["esquiva"] = clampf(float(out["esquiva"]), float(dodge_cfg.get("min", 0.0)), float(dodge_cfg.get("max", 0.45)))
	out["roubo_vida"] = clampf(float(out["roubo_vida"]), 0.0, float(ls_cfg.get("max", 0.25)))
	out["penetracao_pct"] = clampf(float(out["penetracao_pct"]), 0.0, float(pen_cfg.get("pct_max", 0.5)))
	out["reducao"] = clampf(float(out["reducao"]), 0.0, float(red_cfg.get("max_reducao_pct", 0.75)))
	out["resist_crit"] = clampf(float(out["resist_crit"]), 0.0, float(crit_cfg.get("resist_max", 0.5)))
	out["precisao"] = clampf(float(out["precisao"]), 0.5, 1.2)


static func _como_fracao(valor: float, percentual: bool) -> float:
	if not percentual:
		return valor
	if valor > 1.0:
		return valor * 0.01
	return valor
