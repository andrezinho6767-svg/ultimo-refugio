extends RefCounted
# Pipeline único de dano do combate v99. A ordem está em data/combate.json.

const _Data := preload("res://scripts/systems/CombatData.gd")


static func ordem() -> Array:
	var raw: Variant = _Data.pipeline().get("ordem", [])
	return raw if raw is Array else []


static func resolver(ataque: Dictionary, defesa: Dictionary, golpe: Dictionary, rng) -> Dictionary:
	_Data.ensure_loaded()
	var pipe := _Data.pipeline()
	var crit_cfg := _Data.section("critico")
	var dodge_cfg := _Data.section("esquiva")
	var pen_cfg := _Data.section("penetracao")
	var red_cfg := _Data.section("reducao")
	var kind := str(golpe.get("kind", "hit"))
	var tick := kind == "tick" and bool(pipe.get("ticks_pulam_esquiva_e_critico", true))
	var dano := float(golpe.get("dano", 0.0))
	var resultado := {
		"acertou": false,
		"esquivou": false,
		"invulneravel": false,
		"critico": false,
		"dano_bruto": dano,
		"dano_pos_crit": dano,
		"armadura_efetiva": 0.0,
		"mitigacao": 0.0,
		"reducao": 0.0,
		"dano_final": 0.0,
		"absorvido_escudo": 0.0,
		"dano_vida": 0.0,
		"ordem": ordem(),
		"kind": kind,
	}
	if dano <= 0.0:
		return resultado
	if bool(defesa.get("invulneravel", false)):
		resultado["invulneravel"] = true
		resultado["esquivou"] = true
		return resultado
	if not tick:
		var chance_esq := chance_esquiva(ataque, defesa, dodge_cfg)
		if rng.randf() < chance_esq:
			resultado["esquivou"] = true
			return resultado
	resultado["acertou"] = true
	var is_crit := bool(golpe.get("is_crit", false))
	var crit_resolvido := bool(golpe.get("crit_resolvido", false))
	if tick:
		is_crit = false
	elif not crit_resolvido:
		var chance_crit := chance_critico(ataque, defesa, crit_cfg)
		is_crit = rng.randf() < chance_crit
	if is_crit:
		var ja_aplicado := bool(golpe.get("crit_ja_aplicado", false))
		if not ja_aplicado:
			var mult := float(ataque.get("crit_dano", crit_cfg.get("mult_dano", 1.5)))
			if golpe.has("mult_crit"):
				mult = float(golpe.get("mult_crit"))
			dano *= mult
		resultado["critico"] = true
	resultado["dano_pos_crit"] = dano
	var armadura := maxf(0.0, float(defesa.get("armadura", 0.0)))
	var pen_flat := maxf(0.0, float(ataque.get("penetracao_flat", 0.0)))
	var pen_pct := clampf(float(ataque.get("penetracao_pct", 0.0)), 0.0, float(pen_cfg.get("pct_max", 0.5)))
	var efetiva := maxf(0.0, armadura * (1.0 - pen_pct) - pen_flat)
	resultado["armadura_efetiva"] = efetiva
	var k := maxf(1.0, float(red_cfg.get("k_armadura", 100.0)))
	var mitig := 0.0
	if efetiva > 0.0:
		mitig = clampf(efetiva / (efetiva + k), 0.0, float(red_cfg.get("max_armadura", 0.75)))
	resultado["mitigacao"] = mitig
	dano *= (1.0 - mitig)
	var reducao := clampf(float(defesa.get("reducao", 0.0)), 0.0, float(red_cfg.get("max_reducao_pct", 0.75)))
	resultado["reducao"] = reducao
	dano *= (1.0 - reducao)
	if not tick and dano > 0.0:
		dano = maxf(float(pipe.get("dano_minimo_golpe", 1.0)), dano)
	var escudo := maxf(0.0, float(defesa.get("escudo", 0.0)))
	var absorvido := minf(escudo, dano)
	resultado["absorvido_escudo"] = absorvido
	dano -= absorvido
	resultado["dano_vida"] = dano
	resultado["dano_final"] = dano + absorvido
	return resultado


static func chance_esquiva(ataque: Dictionary, defesa: Dictionary, cfg: Dictionary = {}) -> float:
	if cfg.is_empty():
		cfg = _Data.section("esquiva")
	var esquiva := float(defesa.get("esquiva", 0.0))
	var precisao := float(ataque.get("precisao", cfg.get("precisao_base", 0.92)))
	var base_p := float(cfg.get("precisao_base", 0.92))
	var chance := esquiva - (precisao - base_p)
	return clampf(chance, float(cfg.get("min", 0.0)), float(cfg.get("max", 0.45)))


static func chance_critico(ataque: Dictionary, defesa: Dictionary, cfg: Dictionary = {}) -> float:
	if cfg.is_empty():
		cfg = _Data.section("critico")
	var chance := float(ataque.get("crit", cfg.get("base", 0.05))) - float(defesa.get("resist_crit", 0.0))
	return clampf(chance, 0.0, float(cfg.get("max", 0.75)))


static func cura_roubo(dano_vida: float, taxa: float) -> float:
	var cfg := _Data.section("roubo_vida")
	var t := clampf(taxa, 0.0, float(cfg.get("max", 0.25)))
	if dano_vida <= 0.0 or t <= 0.0:
		return 0.0
	return dano_vida * t
