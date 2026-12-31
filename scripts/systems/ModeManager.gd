extends Node
# ModeManager (autoload) — modos de jogo e fases do mapa v99.
# Catálogo: res://data/modes.json
# Persistência: chaves extras no SaveManager (saves antigos continuam válidos).
# A UI existente de seleção de fases/infinito permanece no GameFlow; este
# gerenciador é a API completa de modos, progressão, infinito e ranking.

signal modo_iniciado(modo_id: String, fase: int)
signal fase_concluida(modo_id: String, fase: int, estrelas: int, recompensas: Dictionary)
signal fase_desbloqueada(modo_id: String, fase: int)
signal modo_desbloqueado(modo_id: String)
signal novo_recorde(modo_id: String, entrada: Dictionary)
signal ranking_atualizado(modo_id: String, ranking: Array)
signal modo_finalizado(modo_id: String, resultado: Dictionary)
signal onda_avancada(modo_id: String, onda: int, escala: Dictionary)

const MODES_PATH := "res://data/modes.json"
const ENERGY_PATH := "res://data/energy.json"
const SAVE_UNLOCKS := "modos_desbloqueados"
const SAVE_PROGRESS := "modos_progresso"
const SAVE_RANKING := "modos_ranking"
const SAVE_RECORDS := "modos_recordes"
const SAVE_CURRENT := "modo_atual"
const SAVE_CAMP := "acampamento_ondas"

var catalog: Dictionary = {}
var meta: Dictionary = {}
var energy_cfg: Dictionary = {}
var current_mode: String = ""
var current_phase: int = 1
var current_wave: int = 1
var configured_waves: int = 5
var in_run: bool = false
var run_stats: Dictionary = {}
var last_result: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_catalog()
	ensure_save_fields()
	sync_legacy_progress()
	refresh_unlocks()


func load_catalog() -> Dictionary:
	catalog.clear()
	meta = {}
	energy_cfg = _read_json(ENERGY_PATH)
	var raw := _read_json(MODES_PATH)
	if raw.is_empty() and has_node("/root/GameData"):
		var gd = get_node("/root/GameData")
		if "modes" in gd and gd.modes is Dictionary:
			raw = gd.modes
	if raw.has("_meta") and raw["_meta"] is Dictionary:
		meta = raw["_meta"]
	for key in raw:
		if str(key).begins_with("_"):
			continue
		if raw[key] is Dictionary:
			var mode: Dictionary = (raw[key] as Dictionary).duplicate(true)
			if not mode.has("id"):
				mode["id"] = str(key)
			catalog[str(key)] = mode
	return catalog


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	file.close()
	if err != OK or not (json.data is Dictionary):
		push_warning("ModeManager: JSON inválido: " + path)
		return {}
	return json.data


func resolve_id(modo_id: String) -> String:
	var aliases: Dictionary = meta.get("aliases", {}) if meta.get("aliases", {}) is Dictionary else {}
	var key := modo_id.strip_edges().to_lower()
	if aliases.has(key):
		return str(aliases[key])
	return key


func list_mode_ids() -> Array:
	var ids: Array = catalog.keys()
	ids.sort()
	return ids


func list_modes() -> Array:
	var out: Array = []
	for id in list_mode_ids():
		out.append(get_mode(str(id)))
	return out


func get_mode(modo_id: String) -> Dictionary:
	var id := resolve_id(modo_id)
	if catalog.has(id) and catalog[id] is Dictionary:
		return (catalog[id] as Dictionary).duplicate(true)
	return {}


func has_mode(modo_id: String) -> bool:
	return catalog.has(resolve_id(modo_id))


func ranking_top_n() -> int:
	return maxi(1, int(meta.get("ranking_top_n", 10)))


func estrelas_max() -> int:
	return clampi(int(meta.get("estrelas_max", 3)), 1, 5)


# ---------------------------------------------------------------- save

func _save() -> Node:
	return get_node_or_null("/root/SaveManager")


func ensure_save_fields() -> void:
	var s := _save()
	if s == null:
		return
	var sd: Dictionary = s.save_data
	if not (sd.get(SAVE_UNLOCKS, null) is Array):
		sd[SAVE_UNLOCKS] = []
	if not (sd.get(SAVE_PROGRESS, null) is Dictionary):
		sd[SAVE_PROGRESS] = {}
	if not (sd.get(SAVE_RANKING, null) is Dictionary):
		sd[SAVE_RANKING] = {}
	if not (sd.get(SAVE_RECORDS, null) is Dictionary):
		sd[SAVE_RECORDS] = {}
	if not sd.has(SAVE_CURRENT):
		sd[SAVE_CURRENT] = "campanha"
	if not sd.has(SAVE_CAMP):
		sd[SAVE_CAMP] = int(get_mode("acampamento").get("regras", {}).get("ondas_base", 5))
	_sanitize_progress()


func persist() -> void:
	ensure_save_fields()
	var s := _save()
	if s != null and s.has_method("store"):
		s.store()


func _sanitize_progress() -> void:
	var s := _save()
	if s == null:
		return
	var sd: Dictionary = s.save_data
	var unlocks: Array = []
	for v in sd[SAVE_UNLOCKS]:
		var id := resolve_id(str(v))
		if catalog.has(id) and not unlocks.has(id):
			unlocks.append(id)
	sd[SAVE_UNLOCKS] = unlocks
	var prog: Dictionary = {}
	for k in sd[SAVE_PROGRESS]:
		var id := resolve_id(str(k))
		if not catalog.has(id) or not (sd[SAVE_PROGRESS][k] is Dictionary):
			continue
		prog[id] = _sanitize_mode_progress(id, sd[SAVE_PROGRESS][k])
	sd[SAVE_PROGRESS] = prog
	var ranks: Dictionary = {}
	for k in sd[SAVE_RANKING]:
		var id := resolve_id(str(k))
		if not catalog.has(id) or not (sd[SAVE_RANKING][k] is Array):
			continue
		ranks[id] = _sorted_ranking(sd[SAVE_RANKING][k], ranking_top_n())
	sd[SAVE_RANKING] = ranks
	var recs: Dictionary = {}
	for k in sd[SAVE_RECORDS]:
		var id := resolve_id(str(k))
		if catalog.has(id) and sd[SAVE_RECORDS][k] is Dictionary:
			recs[id] = sd[SAVE_RECORDS][k]
	sd[SAVE_RECORDS] = recs
	var camp_rules: Dictionary = get_mode("acampamento").get("regras", {})
	sd[SAVE_CAMP] = clampi(int(sd.get(SAVE_CAMP, 5)), int(camp_rules.get("ondas_min", 3)), int(camp_rules.get("ondas_max", 20)))


func _sanitize_mode_progress(modo_id: String, raw: Dictionary) -> Dictionary:
	var out := {
		"fase_atual": maxi(1, int(raw.get("fase_atual", 1))),
		"melhor_fase": maxi(0, int(raw.get("melhor_fase", 0))),
		"melhor_onda": maxi(0, int(raw.get("melhor_onda", 0))),
		"concluido": bool(raw.get("concluido", false)),
		"fases": {},
	}
	var fases_in = raw.get("fases", {})
	if fases_in is Dictionary:
		for fk in fases_in:
			if not (fases_in[fk] is Dictionary):
				continue
			var fp: Dictionary = fases_in[fk]
			out["fases"][str(fk)] = {
				"estrelas": clampi(int(fp.get("estrelas", 0)), 0, estrelas_max()),
				"melhor_onda": maxi(0, int(fp.get("melhor_onda", 0))),
				"concluida": bool(fp.get("concluida", false)),
				"tentativas": maxi(0, int(fp.get("tentativas", 0))),
			}
	var total := phase_count(modo_id)
	if total > 0:
		out["fase_atual"] = clampi(int(out["fase_atual"]), 1, total)
		out["melhor_fase"] = clampi(int(out["melhor_fase"]), 0, total)
	return out


func _mode_progress(modo_id: String) -> Dictionary:
	ensure_save_fields()
	var id := resolve_id(modo_id)
	var s := _save()
	if s == null:
		return _sanitize_mode_progress(id, {})
	var all: Dictionary = s.save_data[SAVE_PROGRESS]
	if not all.has(id) or not (all[id] is Dictionary):
		all[id] = _sanitize_mode_progress(id, {})
	return all[id]


func sync_legacy_progress() -> void:
	var s := _save()
	if s == null:
		return
	ensure_save_fields()
	var sd: Dictionary = s.save_data
	var camp := _mode_progress("campanha")
	var unlocked_legacy = sd.get("fases_desbloqueadas", [1])
	if unlocked_legacy is Array:
		for v in unlocked_legacy:
			var n := int(v)
			if n >= 1:
				camp["fase_atual"] = maxi(int(camp.get("fase_atual", 1)), n)
	var fp_legacy = sd.get("fases_progresso", {})
	if fp_legacy is Dictionary:
		for sk in fp_legacy:
			if not (fp_legacy[sk] is Dictionary):
				continue
			var src: Dictionary = fp_legacy[sk]
			var key := str(int(sk))
			var dst: Dictionary = camp["fases"].get(key, {"estrelas": 0, "melhor_onda": 0, "concluida": false, "tentativas": 0})
			dst["estrelas"] = maxi(int(dst.get("estrelas", 0)), clampi(int(src.get("estrelas", 0)), 0, estrelas_max()))
			dst["melhor_onda"] = maxi(int(dst.get("melhor_onda", 0)), int(src.get("melhor_onda", 0)))
			dst["concluida"] = bool(dst.get("concluida", false)) or bool(src.get("concluida", false))
			camp["fases"][key] = dst
			if bool(dst["concluida"]):
				camp["melhor_fase"] = maxi(int(camp.get("melhor_fase", 0)), int(sk))
	s.save_data[SAVE_PROGRESS]["campanha"] = camp
	var endless = sd.get("endless_ranking", [])
	if endless is Array and not endless.is_empty():
		var surv := _mode_progress("sobrevivencia")
		for row in endless:
			if not (row is Dictionary):
				continue
			var onda := int(row.get("onda", 0))
			surv["melhor_onda"] = maxi(int(surv.get("melhor_onda", 0)), onda)
			var entry := {
				"pontuacao": _score_for("sobrevivencia", {"onda": onda, "mortes": int(row.get("mortes", 0)), "estrelas": 0, "fase": 1, "ciclo": 1 + int(onda / 27)}),
				"onda": onda,
				"fase": 1,
				"mortes": int(row.get("mortes", 0)),
				"estrelas": 0,
				"tempo": 0.0,
				"classe": str(row.get("classe", sd.get("classe", "warrior"))),
				"nivel": int(row.get("nivel", sd.get("nivel", 1))),
				"timestamp": str(row.get("timestamp", "")),
			}
			_insert_ranking("sobrevivencia", entry, false)
		s.save_data[SAVE_PROGRESS]["sobrevivencia"] = surv
		var rec: Dictionary = s.save_data[SAVE_RECORDS].get("sobrevivencia", {})
		rec["melhor_onda"] = maxi(int(rec.get("melhor_onda", 0)), int(surv.get("melhor_onda", 0)))
		s.save_data[SAVE_RECORDS]["sobrevivencia"] = rec
	var torre_best := int(sd.get("torre", 0))
	if torre_best > 0:
		var tp := _mode_progress("torre")
		tp["melhor_fase"] = maxi(int(tp.get("melhor_fase", 0)), torre_best)
		s.save_data[SAVE_PROGRESS]["torre"] = tp


# ---------------------------------------------------------------- desbloqueio

func refresh_unlocks() -> Array:
	ensure_save_fields()
	var newly: Array = []
	var s := _save()
	var stored: Array = s.save_data.get(SAVE_UNLOCKS, []) if s else []
	for id in list_mode_ids():
		if stored.has(str(id)):
			continue
		if _meets_unlock(str(id)):
			_unlock_mode_internal(str(id), true)
			newly.append(str(id))
	if not newly.is_empty():
		persist()
	return newly


func _meets_unlock(modo_id: String) -> bool:
	var mode := get_mode(modo_id)
	if mode.is_empty():
		return false
	var req: Dictionary = mode.get("desbloqueio", {"tipo": "sempre"})
	var tipo := str(req.get("tipo", "sempre"))
	var s := _save()
	var nivel := int(s.save_data.get("nivel", 1)) if s else 1
	match tipo:
		"sempre":
			return true
		"nivel":
			return nivel >= int(req.get("nivel", 1))
		"fase_campanha":
			return _phase_completed("campanha", int(req.get("fase", 1)))
		"andar_torre":
			var tp := _mode_progress("torre")
			var legacy := int(s.save_data.get("torre", 0)) if s else 0
			return maxi(int(tp.get("melhor_fase", 0)), legacy) >= int(req.get("andar", 1))
		"onda_modo":
			var alvo := resolve_id(str(req.get("modo", "sobrevivencia")))
			var mp := _mode_progress(alvo)
			var rec: Dictionary = {}
			if s:
				rec = s.save_data.get(SAVE_RECORDS, {}).get(alvo, {})
			var best := maxi(int(mp.get("melhor_onda", 0)), int(rec.get("melhor_onda", 0)))
			return best >= int(req.get("onda", 1))
		"modo_completo":
			var alvo2 := resolve_id(str(req.get("modo", "")))
			return bool(_mode_progress(alvo2).get("concluido", false))
		_:
			return false


func is_mode_unlocked(modo_id: String) -> bool:
	var id := resolve_id(modo_id)
	if not catalog.has(id):
		return false
	ensure_save_fields()
	var s := _save()
	if s == null:
		return str(get_mode(id).get("desbloqueio", {}).get("tipo", "sempre")) == "sempre"
	if s.save_data[SAVE_UNLOCKS].has(id):
		return true
	return _meets_unlock(id)


func unlock_mode(modo_id: String) -> bool:
	var id := resolve_id(modo_id)
	if not catalog.has(id) or is_mode_unlocked(id):
		return false
	_unlock_mode_internal(id, true)
	persist()
	return true


func _unlock_mode_internal(modo_id: String, emit_signal_now: bool) -> void:
	var s := _save()
	if s == null:
		return
	ensure_save_fields()
	if not s.save_data[SAVE_UNLOCKS].has(modo_id):
		s.save_data[SAVE_UNLOCKS].append(modo_id)
		if emit_signal_now:
			modo_desbloqueado.emit(modo_id)


func is_phase_unlocked(modo_id: String, fase: int) -> bool:
	var id := resolve_id(modo_id)
	if not is_mode_unlocked(id):
		return false
	var mode := get_mode(id)
	if bool(mode.get("infinito", false)):
		return true
	if fase < 1:
		return false
	var total := phase_count(id)
	if total > 0 and fase > total:
		return false
	if fase == 1:
		return true
	var regras: Dictionary = mode.get("regras", {})
	if not bool(regras.get("desbloqueio_sequencial", true)):
		return true
	return _phase_completed(id, fase - 1)


func _phase_completed(modo_id: String, fase: int) -> bool:
	var mp := _mode_progress(modo_id)
	var fp: Dictionary = mp.get("fases", {}).get(str(fase), {})
	return bool(fp.get("concluida", false))


func get_phase_progress(modo_id: String, fase: int) -> Dictionary:
	var mp := _mode_progress(modo_id)
	var fp = mp.get("fases", {}).get(str(fase), {})
	if fp is Dictionary and not fp.is_empty():
		return fp.duplicate(true)
	return {"estrelas": 0, "melhor_onda": 0, "concluida": false, "tentativas": 0}


func get_mode_progress(modo_id: String) -> Dictionary:
	return _mode_progress(modo_id).duplicate(true)


# ---------------------------------------------------------------- fases

func phase_count(modo_id: String) -> int:
	var mode := get_mode(modo_id)
	if bool(mode.get("infinito", false)):
		return 0
	return maxi(0, int(mode.get("fases", {}).get("total", 0)))


func waves_for_phase(modo_id: String, fase: int) -> int:
	var id := resolve_id(modo_id)
	var mode := get_mode(id)
	if id == "acampamento":
		ensure_save_fields()
		var s := _save()
		if s:
			return int(s.save_data.get(SAVE_CAMP, 5))
		return int(mode.get("regras", {}).get("ondas_base", 5))
	var named := _named_phase(mode, fase)
	if not named.is_empty() and named.has("ondas"):
		return maxi(1, int(named["ondas"]))
	if bool(mode.get("infinito", false)):
		return 0
	return maxi(1, int(mode.get("fases", {}).get("ondas_por_fase", mode.get("regras", {}).get("ondas_por_fase", 1))))


func _named_phase(mode: Dictionary, fase: int) -> Dictionary:
	var fases: Dictionary = mode.get("fases", {})
	for key in ["mapas_iniciais", "encontros"]:
		var arr = fases.get(key, [])
		if arr is Array:
			for item in arr:
				if item is Dictionary and int(item.get("fase", 0)) == fase:
					return item
	return {}


func get_phase_def(modo_id: String, fase: int) -> Dictionary:
	var id := resolve_id(modo_id)
	var mode := get_mode(id)
	if mode.is_empty():
		return {}
	var named := _named_phase(mode, fase)
	var ciclo: Array = mode.get("fases", {}).get("nomes_ciclo", [])
	var nome := str(named.get("nome", ""))
	if nome.is_empty():
		if ciclo.is_empty():
			nome = "%s %d" % [str(mode.get("nome", id)), fase]
		else:
			var base := str(ciclo[(fase - 1) % ciclo.size()])
			var volta := int((fase - 1) / ciclo.size()) + 1
			nome = base if volta == 1 else "%s (ciclo %d)" % [base, volta]
	var ondas := waves_for_phase(id, fase)
	var def := {
		"modo": id,
		"fase": fase,
		"nome": nome,
		"ondas": ondas,
		"chefe": bool(named.get("chefe", false)) or bool(mode.get("regras", {}).get("chefe_na_ultima_onda", false)) or str(mode.get("tipo", "")) in ["chefes", "chefe_unico"],
		"desbloqueada": is_phase_unlocked(id, fase),
		"progresso": get_phase_progress(id, fase),
		"dificuldade": difficulty_for(id, fase, 1),
	}
	if named.has("id_mapa"):
		def["id_mapa"] = named["id_mapa"]
	if named.has("id_chefe"):
		def["id_chefe"] = named["id_chefe"]
		def["chefe_hp"] = int(named.get("hp", 0))
		def["chefe_dano"] = int(named.get("dano", 0))
	return def


func set_camp_waves(ondas: int) -> int:
	ensure_save_fields()
	var regras: Dictionary = get_mode("acampamento").get("regras", {})
	var n := clampi(ondas, int(regras.get("ondas_min", 3)), int(regras.get("ondas_max", 20)))
	var s := _save()
	if s:
		s.save_data[SAVE_CAMP] = n
		persist()
	configured_waves = n
	return n


# ---------------------------------------------------------------- dificuldade / infinito

func difficulty_for(modo_id: String, fase: int, onda: int = 1) -> Dictionary:
	var id := resolve_id(modo_id)
	var mode := get_mode(id)
	var dif: Dictionary = mode.get("dificuldade", {})
	var f := maxi(1, fase)
	var w := maxi(1, onda)
	var hp := float(dif.get("hp_mult_base", 1.0))
	var dmg := float(dif.get("dano_mult_base", 1.0))
	var gold := 1.0
	var xp := 1.0
	if bool(mode.get("infinito", false)) or str(mode.get("tipo", "")) == "configuravel":
		hp *= pow(float(dif.get("hp_mult_por_onda", 1.1)), w - 1)
		dmg *= pow(float(dif.get("dano_mult_por_onda", 1.06)), w - 1)
		gold *= pow(float(dif.get("ouro_mult_por_onda", dif.get("ouro_mult_por_fase", 1.03))), w - 1)
		xp *= pow(float(dif.get("xp_mult_por_onda", 1.03)), w - 1)
	else:
		hp *= pow(float(dif.get("hp_mult_por_fase", 1.08)), f - 1)
		dmg *= pow(float(dif.get("dano_mult_por_fase", 1.05)), f - 1)
		gold *= pow(float(dif.get("ouro_mult_por_fase", 1.03)), f - 1)
		if w > 1:
			hp *= 1.0 + 0.04 * float(w - 1)
			dmg *= 1.0 + 0.03 * float(w - 1)
	if dif.has("hp_teto"):
		hp = minf(hp, float(dif["hp_teto"]))
	if dif.has("dano_teto"):
		dmg = minf(dmg, float(dif["dano_teto"]))
	var enemies := int(dif.get("inimigos_base", 3))
	if bool(mode.get("infinito", false)) or str(mode.get("tipo", "")) == "configuravel":
		enemies = int(round(float(dif.get("inimigos_base", 3)) + float(dif.get("inimigos_por_onda", 0.35)) * float(w - 1)))
	else:
		enemies = int(round(float(dif.get("inimigos_base", 3)) + float(dif.get("inimigos_por_fase", 0.04)) * float(f - 1)))
	enemies = clampi(enemies, 0, int(dif.get("inimigos_max", 12)))
	var ciclo := 1
	if bool(mode.get("infinito", false)):
		var start_cycle := int(mode.get("regras", {}).get("ciclo_a_partir_onda", 27))
		if w >= start_cycle:
			ciclo = 2 + int((w - start_cycle) / 24)
			hp *= 1.0 + 0.05 * float(ciclo - 1)
			dmg *= 1.0 + 0.04 * float(ciclo - 1)
			gold *= 1.0 + 0.10 * float(ciclo - 1)
			xp *= 1.0 + 0.10 * float(ciclo - 1)
	var chefe_a_cada := int(mode.get("regras", {}).get("chefe_a_cada", 0))
	var boss := false
	if bool(mode.get("infinito", false)) or str(mode.get("tipo", "")) == "configuravel":
		boss = chefe_a_cada > 0 and w % chefe_a_cada == 0
	else:
		var ondas_fase := waves_for_phase(id, f)
		boss = bool(mode.get("regras", {}).get("chefe_na_ultima_onda", false)) and w >= ondas_fase
		if chefe_a_cada > 0 and f % chefe_a_cada == 0:
			boss = true
		if str(mode.get("tipo", "")) in ["chefes", "chefe_unico"]:
			boss = true
	return {
		"modo": id,
		"fase": f,
		"onda": w,
		"hp_mult": snappedf(hp, 0.0001),
		"dano_mult": snappedf(dmg, 0.0001),
		"ouro_mult": snappedf(gold, 0.0001),
		"xp_mult": snappedf(xp, 0.0001),
		"inimigos": enemies,
		"chefe": boss,
		"ciclo": ciclo,
	}


func endless_scale(onda: int, modo_id: String = "sobrevivencia") -> Dictionary:
	return difficulty_for(modo_id, 1, onda)


func endless_rewards(onda: int, modo_id: String = "sobrevivencia") -> Dictionary:
	var id := resolve_id(modo_id)
	var mode := get_mode(id)
	var scale := endless_scale(onda, id)
	var por: Dictionary = mode.get("recompensas", {}).get("por_onda", {"ouro": 20, "xp": 15})
	var ouro := int(round(float(por.get("ouro", 20)) * float(scale.get("ouro_mult", 1.0))))
	var xp := int(round(float(por.get("xp", 15)) * float(scale.get("xp_mult", 1.0))))
	var mats := {}
	var regras: Dictionary = mode.get("regras", {})
	var marco_n := int(regras.get("marco_a_cada", 5))
	var rec: Dictionary = mode.get("recompensas", {}).get("marco", {})
	if marco_n > 0 and onda > 0 and onda % marco_n == 0:
		ouro += int(rec.get("ouro_base", 50)) + onda * int(rec.get("ouro_por_onda", 10))
		mats["perola"] = int(rec.get("perola", 1))
		if onda >= int(rec.get("selo_a_partir", 10)):
			mats["selo"] = 1
		var cry_every := int(rec.get("cristais_a_cada", regras.get("cristal_a_cada", 10)))
		if cry_every > 0 and onda % cry_every == 0:
			mats["cristais"] = int(onda / cry_every)
	return {"onda": onda, "ouro": ouro, "xp": xp, "materiais": mats, "marco": marco_n > 0 and onda % marco_n == 0, "escala": scale}


# ---------------------------------------------------------------- energia

func energy_cost(modo_id: String) -> int:
	var mode := get_mode(modo_id)
	if mode.has("energia"):
		return maxi(0, int(mode["energia"]))
	var custos: Dictionary = energy_cfg.get("custo", {})
	return maxi(0, int(custos.get(resolve_id(modo_id), 0)))


func current_energy() -> int:
	var s := _save()
	if s == null:
		return 0
	return maxi(0, int(s.save_data.get("energia", 0)))


func can_afford(modo_id: String) -> bool:
	return current_energy() >= energy_cost(modo_id)


# ---------------------------------------------------------------- sessão

func select_mode(modo_id: String, fase: int = 1) -> bool:
	var id := resolve_id(modo_id)
	if not is_mode_unlocked(id):
		return false
	if not bool(get_mode(id).get("infinito", false)) and not is_phase_unlocked(id, fase):
		return false
	current_mode = id
	current_phase = maxi(1, fase)
	var s := _save()
	if s:
		s.save_data[SAVE_CURRENT] = id
		persist()
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and "current_mode" in flow:
		flow.current_mode = id
	return true


func start_mode(modo_id: String, fase: int = 1, consumir_energia: bool = true) -> Dictionary:
	var id := resolve_id(modo_id)
	if not catalog.has(id):
		return {"ok": false, "motivo": "modo_inexistente"}
	refresh_unlocks()
	if not is_mode_unlocked(id):
		return {"ok": false, "motivo": "modo_bloqueado", "desbloqueio": get_mode(id).get("desbloqueio", {})}
	var mode := get_mode(id)
	var fase_n := maxi(1, fase)
	if not bool(mode.get("infinito", false)):
		if not is_phase_unlocked(id, fase_n):
			return {"ok": false, "motivo": "fase_bloqueada", "fase": fase_n}
	if consumir_energia:
		var custo := energy_cost(id)
		if current_energy() < custo:
			return {"ok": false, "motivo": "energia_insuficiente", "energia": current_energy(), "custo": custo}
		var s := _save()
		if s:
			s.save_data["energia"] = current_energy() - custo
	current_mode = id
	current_phase = fase_n
	current_wave = 1
	in_run = true
	run_stats = {
		"modo": id,
		"fase": fase_n,
		"onda": 1,
		"mortes": 0,
		"estrelas": 0,
		"tempo": 0.0,
		"pocoes": 0,
		"hp_ratio": 1.0,
		"combo": 0,
		"dano_causado": 0,
		"vitorias": 0,
		"pb": 0,
	}
	var mp := _mode_progress(id)
	var fp: Dictionary = mp["fases"].get(str(fase_n), {"estrelas": 0, "melhor_onda": 0, "concluida": false, "tentativas": 0})
	fp["tentativas"] = int(fp.get("tentativas", 0)) + 1
	mp["fases"][str(fase_n)] = fp
	mp["fase_atual"] = fase_n
	var s2 := _save()
	if s2:
		s2.save_data[SAVE_PROGRESS][id] = mp
		s2.save_data[SAVE_CURRENT] = id
	persist()
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and "current_mode" in flow:
		flow.current_mode = id
	modo_iniciado.emit(id, fase_n)
	return {
		"ok": true,
		"modo": id,
		"fase": fase_n,
		"fase_def": get_phase_def(id, fase_n) if not bool(mode.get("infinito", false)) else {},
		"escala": difficulty_for(id, fase_n, 1),
		"infinito": bool(mode.get("infinito", false)),
	}


func report_wave(onda: int, stats: Dictionary = {}) -> Dictionary:
	if not in_run:
		return {}
	current_wave = maxi(current_wave, onda)
	run_stats["onda"] = current_wave
	_merge_stats(stats)
	var scale := difficulty_for(current_mode, current_phase, current_wave)
	if bool(get_mode(current_mode).get("infinito", false)):
		var mp := _mode_progress(current_mode)
		mp["melhor_onda"] = maxi(int(mp.get("melhor_onda", 0)), current_wave)
		var s := _save()
		if s:
			s.save_data[SAVE_PROGRESS][current_mode] = mp
	onda_avancada.emit(current_mode, current_wave, scale)
	return scale


func _merge_stats(stats: Dictionary) -> void:
	for k in stats:
		if k in ["mortes", "pocoes", "combo", "dano_causado", "vitorias", "pb", "estrelas"]:
			run_stats[k] = stats[k]
		elif k == "hp_ratio" or k == "tempo":
			run_stats[k] = float(stats[k])
		else:
			run_stats[k] = stats[k]


func compute_stars(stats: Dictionary = {}) -> int:
	var src := run_stats.duplicate(true)
	_merge_into(src, stats)
	var stars := 1
	if int(src.get("pocoes", 0)) <= 0:
		stars += 1
	if float(src.get("hp_ratio", 0.0)) >= 0.5 or int(src.get("combo", 0)) >= 10:
		stars += 1
	return clampi(stars, 1, estrelas_max())


func _merge_into(dst: Dictionary, src: Dictionary) -> void:
	for k in src:
		dst[k] = src[k]


func complete_phase(stats: Dictionary = {}) -> Dictionary:
	if not in_run:
		return {"ok": false, "motivo": "sem_partida"}
	var id := current_mode
	var mode := get_mode(id)
	if bool(mode.get("infinito", false)):
		return finish_mode("encerrado", stats)
	_merge_stats(stats)
	var fase := current_phase
	var stars := compute_stars(stats) if bool(mode.get("estrelas", true)) else 0
	var first := not _phase_completed(id, fase)
	var next_locked_before := fase < phase_count(id) and not is_phase_unlocked(id, fase + 1)
	var rewards := _build_rewards(id, fase, current_wave, stars, first, true)
	_apply_rewards(rewards)
	var mp := _mode_progress(id)
	var fp: Dictionary = mp["fases"].get(str(fase), {"estrelas": 0, "melhor_onda": 0, "concluida": false, "tentativas": 0})
	fp["concluida"] = true
	fp["estrelas"] = maxi(int(fp.get("estrelas", 0)), stars)
	fp["melhor_onda"] = maxi(int(fp.get("melhor_onda", 0)), waves_for_phase(id, fase))
	mp["fases"][str(fase)] = fp
	mp["melhor_fase"] = maxi(int(mp.get("melhor_fase", 0)), fase)
	var total := phase_count(id)
	var unlocked_next := 0
	if next_locked_before and fase < total and is_phase_unlocked(id, fase + 1):
		unlocked_next = fase + 1
	if total > 0 and int(mp.get("melhor_fase", 0)) >= total:
		mp["concluido"] = true
	var s := _save()
	if s:
		s.save_data[SAVE_PROGRESS][id] = mp
		_mirror_legacy(id, fase, stars, true)
	fase_concluida.emit(id, fase, stars, rewards)
	if unlocked_next > 0:
		fase_desbloqueada.emit(id, unlocked_next)
	var rank_entry := {}
	if bool(mode.get("ranking", false)):
		rank_entry = _entry_from_run(stars)
		record_score(id, rank_entry)
	refresh_unlocks()
	persist()
	var result := {
		"ok": true,
		"modo": id,
		"fase": fase,
		"estrelas": stars,
		"recompensas": rewards,
		"fase_desbloqueada": unlocked_next,
		"primeira_conclusao": first,
		"ranking": get_ranking(id) if bool(mode.get("ranking", false)) else [],
	}
	in_run = false
	last_result = result
	modo_finalizado.emit(id, result)
	return result


func finish_mode(resultado: String = "encerrado", stats: Dictionary = {}) -> Dictionary:
	if current_mode.is_empty():
		return {"ok": false, "motivo": "sem_modo"}
	_merge_stats(stats)
	var id := current_mode
	var mode := get_mode(id)
	var onda := maxi(current_wave, int(run_stats.get("onda", 1)))
	var venceu := resultado == "vitoria"
	if venceu and not bool(mode.get("infinito", false)):
		return complete_phase(stats)
	var stars := 0
	if venceu and bool(mode.get("estrelas", false)):
		stars = compute_stars(stats)
	var rewards := {}
	if bool(mode.get("infinito", false)):
		rewards = endless_rewards(onda, id)
		_apply_rewards(rewards)
	elif resultado == "derrota":
		rewards = mode.get("recompensas", {}).get("derrota", {}).duplicate(true)
		_apply_rewards(rewards)
	var mp := _mode_progress(id)
	mp["melhor_onda"] = maxi(int(mp.get("melhor_onda", 0)), onda)
	var rec_break := false
	var s := _save()
	if s:
		s.save_data[SAVE_PROGRESS][id] = mp
		var rec: Dictionary = s.save_data[SAVE_RECORDS].get(id, {})
		if onda > int(rec.get("melhor_onda", 0)):
			rec["melhor_onda"] = onda
			rec_break = true
		s.save_data[SAVE_RECORDS][id] = rec
		if id == "sobrevivencia":
			s.save_data["melhor_onda"] = maxi(int(s.save_data.get("melhor_onda", 0)), onda)
	var entry := {}
	if bool(mode.get("ranking", false)):
		entry = _entry_from_run(stars)
		entry["onda"] = onda
		entry["pontuacao"] = _score_for(id, entry)
		var inserted := record_score(id, entry)
		if bool(inserted.get("novo_recorde", false)):
			rec_break = true
	refresh_unlocks()
	persist()
	var result := {
		"ok": true,
		"modo": id,
		"resultado": resultado,
		"fase": current_phase,
		"onda": onda,
		"estrelas": stars,
		"recompensas": rewards,
		"novo_recorde": rec_break,
		"melhor_onda": int(mp.get("melhor_onda", 0)),
		"ranking": get_ranking(id) if bool(mode.get("ranking", false)) else [],
	}
	in_run = false
	last_result = result
	modo_finalizado.emit(id, result)
	return result


func _entry_from_run(stars: int) -> Dictionary:
	var s := _save()
	var ciclo := int(difficulty_for(current_mode, current_phase, current_wave).get("ciclo", 1))
	var entry := {
		"pontuacao": 0,
		"onda": current_wave,
		"fase": current_phase,
		"mortes": int(run_stats.get("mortes", 0)),
		"estrelas": stars,
		"tempo": float(run_stats.get("tempo", 0.0)),
		"dano_causado": int(run_stats.get("dano_causado", 0)),
		"vitorias": int(run_stats.get("vitorias", 0)),
		"pb": int(run_stats.get("pb", 0)),
		"ciclo": ciclo,
		"classe": str(s.save_data.get("classe", "warrior")) if s else "warrior",
		"nivel": int(s.save_data.get("nivel", 1)) if s else 1,
		"timestamp": Time.get_datetime_string_from_system(),
	}
	entry["pontuacao"] = _score_for(current_mode, entry)
	return entry


func _score_for(modo_id: String, entry: Dictionary) -> int:
	var id := resolve_id(modo_id)
	var onda := int(entry.get("onda", 0))
	var fase := int(entry.get("fase", 1))
	var mortes := int(entry.get("mortes", 0))
	var estrelas := int(entry.get("estrelas", 0))
	var ciclo := int(entry.get("ciclo", 1))
	match id:
		"torre":
			return fase * 100 + mortes * 2 + estrelas * 25
		"torre_infernal":
			return fase * 180 + mortes * 3 + estrelas * 40
		"arena":
			return int(entry.get("vitorias", 0)) * 120 + mortes * 3 + int(entry.get("pb", 0))
		"chefes":
			return fase * 80 + maxi(0, 1000 - int(entry.get("tempo", 0))) + estrelas * 40
		"ascensao":
			return fase * 140 + mortes * 2 + estrelas * 30
		"tita":
			return int(entry.get("dano_causado", 0)) + estrelas * 200 + maxi(0, 600 - int(entry.get("tempo", 0)))
		"sobrevivencia_extrema":
			return onda * 80 + mortes * 3 + ciclo * 30
		_:
			return onda * 50 + mortes * 2 + ciclo * 20


func _build_rewards(modo_id: String, fase: int, onda: int, stars: int, first: bool, victory: bool) -> Dictionary:
	var mode := get_mode(modo_id)
	var rec: Dictionary = mode.get("recompensas", {})
	var scale := difficulty_for(modo_id, fase, maxi(1, onda))
	var out := {"ouro": 0, "xp": 0, "materiais": {}, "pb": 0, "cristais": 0, "jade": 0}
	if victory:
		var vit: Dictionary = rec.get("vitoria", rec.get("vitoria_sobrevivencia", {}))
		_add_reward_dict(out, vit, float(scale.get("ouro_mult", 1.0)), float(scale.get("xp_mult", 1.0)))
	var por: Dictionary = rec.get("por_onda", {})
	if not por.is_empty():
		var ondas := waves_for_phase(modo_id, fase)
		for _i in ondas:
			_add_reward_dict(out, por, float(scale.get("ouro_mult", 1.0)), float(scale.get("xp_mult", 1.0)))
	if first:
		_add_reward_dict(out, rec.get("primeira_conclusao", {}), 1.0, 1.0)
	if stars > 0:
		var per: Dictionary = rec.get("por_estrela", {})
		for _s in stars:
			_add_reward_dict(out, per, 1.0, 1.0)
	var marco_n := int(rec.get("marco_a_cada", 0))
	if marco_n > 0 and fase % marco_n == 0:
		_add_reward_dict(out, rec.get("marco", {}), 1.0, 1.0)
	return out


func _add_reward_dict(out: Dictionary, src: Dictionary, gold_mult: float, xp_mult: float) -> void:
	if src.is_empty():
		return
	out["ouro"] = int(out.get("ouro", 0)) + int(round(float(src.get("ouro", 0)) * gold_mult))
	out["xp"] = int(out.get("xp", 0)) + int(round(float(src.get("xp", 0)) * xp_mult))
	out["pb"] = int(out.get("pb", 0)) + int(src.get("pb", 0))
	out["cristais"] = int(out.get("cristais", 0)) + int(src.get("cristais", 0))
	out["jade"] = int(out.get("jade", 0)) + int(src.get("jade", 0))
	var mats: Dictionary = out.get("materiais", {})
	for k in src:
		if k in ["ouro", "xp", "pb", "cristais", "jade"]:
			continue
		mats[str(k)] = int(mats.get(str(k), 0)) + int(src[k])
	out["materiais"] = mats


func _apply_rewards(rewards: Dictionary) -> void:
	var s := _save()
	if s == null or rewards.is_empty():
		return
	s.save_data["ouro"] = int(s.save_data.get("ouro", 0)) + int(rewards.get("ouro", 0))
	s.save_data["cristais"] = int(s.save_data.get("cristais", 0)) + int(rewards.get("cristais", 0))
	s.save_data["jade"] = int(s.save_data.get("jade", 0)) + int(rewards.get("jade", 0))
	s.save_data["pb"] = int(s.save_data.get("pb", 0)) + int(rewards.get("pb", 0))
	if int(rewards.get("xp", 0)) > 0:
		var prog := get_node_or_null("/root/Progression")
		if prog != null and prog.has_method("add_xp"):
			prog.add_xp(int(rewards["xp"]))
		else:
			s.save_data["xp"] = int(s.save_data.get("xp", 0)) + int(rewards["xp"])
	var mats: Dictionary = rewards.get("materiais", {})
	if not mats.is_empty():
		if not (s.save_data.get("mat", null) is Dictionary):
			s.save_data["mat"] = {}
		for k in mats:
			if str(k) == "cristais":
				s.save_data["cristais"] = int(s.save_data.get("cristais", 0)) + int(mats[k])
			else:
				s.save_data["mat"][str(k)] = int(s.save_data["mat"].get(str(k), 0)) + int(mats[k])


func _mirror_legacy(modo_id: String, fase: int, stars: int, victory: bool) -> void:
	var s := _save()
	if s == null:
		return
	if modo_id == "campanha" and fase >= 1 and fase <= 4:
		var fp: Dictionary = s.save_data.get("fases_progresso", {})
		var key := str(fase)
		var st: Dictionary = fp.get(key, {"estrelas": 0, "melhor_onda": 0, "concluida": false})
		if victory:
			st["concluida"] = true
			st["estrelas"] = maxi(int(st.get("estrelas", 0)), stars)
		fp[key] = st
		s.save_data["fases_progresso"] = fp
		if victory and fase < 4:
			var lst: Array = s.save_data.get("fases_desbloqueadas", [1])
			if not lst.has(fase + 1):
				lst.append(fase + 1)
				lst.sort()
				s.save_data["fases_desbloqueadas"] = lst
	if modo_id == "torre" and victory:
		s.save_data["torre"] = maxi(int(s.save_data.get("torre", 0)), fase)


# ---------------------------------------------------------------- ranking

func record_score(modo_id: String, entrada: Dictionary) -> Dictionary:
	var id := resolve_id(modo_id)
	var mode := get_mode(id)
	if mode.is_empty() or not bool(mode.get("ranking", false)):
		return {"ok": false, "motivo": "modo_sem_ranking"}
	ensure_save_fields()
	var entry := entrada.duplicate(true)
	if not entry.has("pontuacao"):
		entry["pontuacao"] = _score_for(id, entry)
	if not entry.has("timestamp") or str(entry.get("timestamp", "")).is_empty():
		entry["timestamp"] = Time.get_datetime_string_from_system()
	var before_best := get_best_score(id)
	var ranking := _insert_ranking(id, entry, true)
	var best := get_best_score(id)
	var is_record := int(entry.get("pontuacao", 0)) > before_best or before_best <= 0
	if is_record:
		var s := _save()
		if s:
			var rec: Dictionary = s.save_data[SAVE_RECORDS].get(id, {})
			rec["melhor_pontuacao"] = int(best)
			rec["melhor_onda"] = maxi(int(rec.get("melhor_onda", 0)), int(entry.get("onda", 0)))
			rec["melhor_fase"] = maxi(int(rec.get("melhor_fase", 0)), int(entry.get("fase", 0)))
			s.save_data[SAVE_RECORDS][id] = rec
		novo_recorde.emit(id, entry)
	ranking_atualizado.emit(id, ranking)
	persist()
	return {"ok": true, "ranking": ranking, "novo_recorde": is_record, "posicao": _rank_position(ranking, entry)}


func _insert_ranking(modo_id: String, entry: Dictionary, _emit: bool) -> Array:
	var s := _save()
	if s == null:
		return []
	ensure_save_fields()
	var all: Dictionary = s.save_data[SAVE_RANKING]
	var ranking: Array = all.get(modo_id, [])
	if not (ranking is Array):
		ranking = []
	ranking = ranking.duplicate(true)
	ranking.append(entry.duplicate(true))
	ranking = _sorted_ranking(ranking, ranking_top_n())
	all[modo_id] = ranking
	s.save_data[SAVE_RANKING] = all
	return ranking


func _sorted_ranking(rows: Array, top_n: int) -> Array:
	var clean: Array = []
	for r in rows:
		if r is Dictionary:
			clean.append(r)
	clean.sort_custom(func(a, b): return _rank_before(a, b))
	if clean.size() > top_n:
		clean = clean.slice(0, top_n)
	return clean


func _rank_before(a: Dictionary, b: Dictionary) -> bool:
	var keys := [
		["pontuacao", true],
		["onda", true],
		["fase", true],
		["mortes", true],
		["estrelas", true],
	]
	for pair in keys:
		var k: String = pair[0]
		var desc: bool = pair[1]
		var va := float(a.get(k, 0))
		var vb := float(b.get(k, 0))
		if va != vb:
			return va > vb if desc else va < vb
	var ta := float(a.get("tempo", 0.0))
	var tb := float(b.get("tempo", 0.0))
	if ta > 0.0 and tb > 0.0 and ta != tb:
		return ta < tb
	var sa := str(a.get("timestamp", ""))
	var sb := str(b.get("timestamp", ""))
	if sa != sb and not sa.is_empty() and not sb.is_empty():
		return sa < sb
	return false


func _rank_position(ranking: Array, entry: Dictionary) -> int:
	for i in ranking.size():
		var row: Dictionary = ranking[i]
		if int(row.get("pontuacao", -1)) == int(entry.get("pontuacao", -2)) and str(row.get("timestamp", "")) == str(entry.get("timestamp", "x")):
			return i + 1
	return ranking.size()


func get_ranking(modo_id: String, top_n: int = -1) -> Array:
	ensure_save_fields()
	var id := resolve_id(modo_id)
	var s := _save()
	if s == null:
		return []
	var ranking: Array = s.save_data.get(SAVE_RANKING, {}).get(id, [])
	if not (ranking is Array):
		return []
	var n := ranking_top_n() if top_n < 0 else maxi(1, top_n)
	return _sorted_ranking(ranking, n)


func get_best_score(modo_id: String) -> int:
	var ranking := get_ranking(modo_id, 1)
	if ranking.is_empty():
		var s := _save()
		if s:
			return int(s.save_data.get(SAVE_RECORDS, {}).get(resolve_id(modo_id), {}).get("melhor_pontuacao", 0))
		return 0
	return int(ranking[0].get("pontuacao", 0))


func get_record(modo_id: String) -> Dictionary:
	ensure_save_fields()
	var s := _save()
	if s == null:
		return {}
	var rec = s.save_data.get(SAVE_RECORDS, {}).get(resolve_id(modo_id), {})
	return rec.duplicate(true) if rec is Dictionary else {}


func reload_from_save() -> void:
	load_catalog()
	ensure_save_fields()
	sync_legacy_progress()
	refresh_unlocks()
