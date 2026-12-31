extends Node
const _Diag := preload("res://scripts/core/DiagnosticService.gd")
# SaveManager (autoload) — save versionado v4 em user://refugio_save.json.
# - Migra v0/v1/v2/v3 -> v4 automaticamente.
# - Sanitiza tipos, faz backup do último save válido e recupera de corrupção.
# - Persiste pedras por nível, gemas e estado forjado (forja v99).
# - Bloco `economia` + espelho legado (ouro, cristais, jade, pb, esp, mat.*).

const SAVE_PATH := "user://refugio_save.json"
const BACKUP_PATH := "user://refugio_save.bak.json"
const TMP_PATH := "user://refugio_save.tmp.json"
const CORRUPT_PATH := "user://refugio_save_corrompido.json"
const SAVE_VERSION := 4

const DEFAULTS := {
	"versao": SAVE_VERSION,
	"nome": "Herói",
	"classe": "warrior",
	"nivel": 1,
	"level": 1,
	"xp": 0,
	"xp_prog": 0,
	"ouro": 300,
	"cristais": 20,
	"jade": 50,
	"energia": 10,
	"eq": {},
	"inv": [],
	"up": {},
	"mat": {
		"pedra": 3, "pedra_1": 3, "pedra_2": 0, "pedra_3": 0, "pedra_4": 0,
		"pedra_5": 0, "pedra_6": 0, "pedra_7": 0, "pedra_8": 0, "pedra_9": 0,
		"pedra_10": 0, "pedra_11": 0, "pedra_12": 0,
		"perola": 1, "broca": 1, "selo": 0, "frag": 10, "essencia": 0,
		"frag_menor": 0, "frag_medio": 0, "frag_maior": 0, "pedra_encaixada": 0,
		"jade": 50, "cristais": 20, "pb": 0,
	},
	"gem": {"dragao": 1, "fenix": 1, "tartaruga": 1, "furia": 1},
	"torre": 0,
	"fase": 1,
	"pb": 0,
	"esp": 0,
	"economia": {},
	"melhor_onda": 0,
	"skills_desbloqueadas": {},
	"fases_desbloqueadas": [1],
	"fases_progresso": {
		"1": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
		"2": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
		"3": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
		"4": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
	},
	"missoes_fase": {},
	"conquistas": {},
	"estatisticas": {
		"kills_total": 0,
		"skill_kills": 0,
		"bosses_total": 0,
		"forges_total": 0,
		"compras_total": 0,
		"ondas_total": 0,
		"esquivas_total": 0,
		"max_combo": 0,
		"elites_total": 0,
		"esquivas_perfeitas": 0,
	},
	"talentos": {},
	"endless_ranking": [],
	"tutorial_visto": false,
	"lot": [],
	"ranking_v99": {},
	"sets_ativos": {},
	"config": {
		"master": 1.0,
		"sfx": 0.9,
		"music": 0.7,
		"fullscreen": false,
		"graphics_quality": 2,
		"screen_shake": 1.0,
		"reduce_motion": false,
	},
}

const VALID_CLASSES := ["warrior", "trojan", "archer", "taoist", "ninja"]

signal sistemas_restaurados

var save_data: Dictionary = DEFAULTS.duplicate(true)
var _restaurando_sistemas: bool = false
var loaded_from_disk: bool = false
var recovered_from_backup: bool = false
var corrupt_detected: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_save()
	call_deferred("_run_startup_diagnostic")


func _run_startup_diagnostic() -> void:
	_Diag.run_and_save(get_tree(), "Inicialização automática")


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return {"__invalid__": true}
	if not (json.data is Dictionary):
		return {"__invalid__": true}
	return json.data


func load_save() -> void:
	_restaurando_sistemas = true
	_carregar_arquivo()
	_atualizar_sistemas(false)
	_restaurando_sistemas = false
	sistemas_restaurados.emit()


func _carregar_arquivo() -> void:
	save_data = DEFAULTS.duplicate(true)
	loaded_from_disk = false
	recovered_from_backup = false
	corrupt_detected = false
	var data: Variant = _read_json(SAVE_PATH)
	if data == null:
		_sync_economy_after_load()
		return
	if data is Dictionary and data.has("__invalid__"):
		corrupt_detected = true
		DirAccess.copy_absolute(SAVE_PATH, CORRUPT_PATH)
		var backup: Variant = _read_json(BACKUP_PATH)
		if backup is Dictionary and not backup.has("__invalid__"):
			data = backup
			recovered_from_backup = true
			push_warning("SaveManager: save corrompido; backup restaurado")
		else:
			push_warning("SaveManager: save corrompido e sem backup; usando padrões")
			return
	var _p = load("res://scripts/systems/PersistenciaUtils.gd")
	var orig_ver: int = _p.inteiro(data.get("versao", 0), 0)
	save_data.merge(data, true)
	loaded_from_disk = true
	_migrate(orig_ver)
	_sanitize()
	_sync_economy_after_load()


func _migrate(v: int) -> void:
	if v < 1:
		if save_data.has("level") and int(save_data.get("level", 1)) > int(save_data.get("nivel", 1)):
			save_data["nivel"] = int(save_data.level)
	if v < 2:
		if not save_data.has("xp_prog"):
			save_data["xp_prog"] = 0
		if not save_data.has("melhor_onda"):
			save_data["melhor_onda"] = 0
		if not save_data.has("skills_desbloqueadas"):
			save_data["skills_desbloqueadas"] = {}
	if v < 3:
		if not save_data.has("fases_desbloqueadas") or not (save_data["fases_desbloqueadas"] is Array):
			save_data["fases_desbloqueadas"] = [1]
		if not save_data.has("fases_progresso") or not (save_data["fases_progresso"] is Dictionary):
			save_data["fases_progresso"] = DEFAULTS["fases_progresso"].duplicate(true)
		if int(save_data.get("melhor_onda", 0)) >= 5:
			var fp: Dictionary = save_data["fases_progresso"]
			if fp.has("1") and fp["1"] is Dictionary:
				fp["1"]["melhor_onda"] = maxi(int(fp["1"].get("melhor_onda", 0)), int(save_data.get("melhor_onda", 0)))
		if not save_data.has("missoes_fase") or not (save_data["missoes_fase"] is Dictionary):
			save_data["missoes_fase"] = {}
		if not save_data.has("conquistas") or not (save_data["conquistas"] is Dictionary):
			save_data["conquistas"] = {}
		if save_data.has("achievements") and save_data["achievements"] is Array:
			for aid in save_data["achievements"]:
				var key := str(aid)
				if not save_data["conquistas"].has(key):
					save_data["conquistas"][key] = {"desbloqueada": true, "coletada": false}
		if not save_data.has("estatisticas") or not (save_data["estatisticas"] is Dictionary):
			save_data["estatisticas"] = DEFAULTS["estatisticas"].duplicate(true)
	if v < 4:
		if not save_data.has("talentos") or not (save_data["talentos"] is Dictionary):
			save_data["talentos"] = {}
		if not save_data.has("endless_ranking") or not (save_data["endless_ranking"] is Array):
			save_data["endless_ranking"] = []
		if not save_data.has("tutorial_visto"):
			save_data["tutorial_visto"] = false
		if not save_data.has("config") or not (save_data["config"] is Dictionary):
			save_data["config"] = DEFAULTS["config"].duplicate(true)
	save_data["versao"] = SAVE_VERSION


func _sanitize() -> void:
	for key in DEFAULTS:
		if not save_data.has(key):
			save_data[key] = _dup(DEFAULTS[key])
		elif typeof(DEFAULTS[key]) in [TYPE_DICTIONARY, TYPE_ARRAY] and typeof(save_data[key]) != typeof(DEFAULTS[key]):
			save_data[key] = _dup(DEFAULTS[key])
	for key in ["nivel", "level", "xp", "xp_prog", "ouro", "cristais", "jade", "energia", "melhor_onda", "fase", "pb", "esp"]:
		if not save_data.has(key) or not (save_data[key] is float or save_data[key] is int):
			save_data[key] = DEFAULTS.get(key, 0)
		save_data[key] = int(save_data[key])
	save_data["nivel"] = clampi(int(save_data["nivel"]), 1, 99)
	save_data["level"] = save_data["nivel"]
	save_data["ouro"] = maxi(0, int(save_data["ouro"]))
	save_data["cristais"] = maxi(0, int(save_data["cristais"]))
	save_data["jade"] = maxi(0, int(save_data["jade"]))
	save_data["pb"] = maxi(0, int(save_data.get("pb", 0)))
	save_data["esp"] = maxi(0, int(save_data.get("esp", 0)))
	if not (save_data.get("economia", null) is Dictionary):
		save_data["economia"] = {}
	if int(save_data["fase"]) < 1 or int(save_data["fase"]) > 4:
		save_data["fase"] = 1
	var cls_raw := str(save_data.get("classe", "warrior")).strip_edges().to_lower()
	const CLS_ALIAS := {
		"guerreiro": "warrior", "troiano": "trojan", "arqueiro": "archer",
		"taoista": "taoist", "taoísta": "taoist", "ninja": "ninja"
	}
	cls_raw = str(CLS_ALIAS.get(cls_raw, cls_raw))
	save_data["classe"] = cls_raw if VALID_CLASSES.has(cls_raw) else "warrior"
	var clean_eq: Dictionary = {}
	for slot in save_data["eq"]:
		if save_data["eq"][slot] is Dictionary:
			clean_eq[str(slot)] = _sanitize_item(save_data["eq"][slot])
	save_data["eq"] = clean_eq
	for dkey in ["talentos", "up"]:
		var clean_d: Dictionary = {}
		for k in save_data[dkey]:
			var v = save_data[dkey][k]
			if v is int or v is float:
				clean_d[str(k)] = maxi(0, int(v))
		save_data[dkey] = clean_d
	var inv: Array = []
	for it in save_data["inv"]:
		if it is Dictionary:
			inv.append(_sanitize_item(it))
	save_data["inv"] = inv
	_sanitize_materials()
	_sanitize_gems()
	var unlocked: Array = []
	for st in save_data["fases_desbloqueadas"]:
		var n := int(st)
		if n >= 1 and n <= 4 and not unlocked.has(n):
			unlocked.append(n)
	if not unlocked.has(1):
		unlocked.append(1)
	unlocked.sort()
	save_data["fases_desbloqueadas"] = unlocked
	for sk in ["1", "2", "3", "4"]:
		if not save_data["fases_progresso"].has(sk) or not (save_data["fases_progresso"][sk] is Dictionary):
			save_data["fases_progresso"][sk] = {"estrelas": 0, "melhor_onda": 0, "concluida": false}
		else:
			var fp: Dictionary = save_data["fases_progresso"][sk]
			fp["estrelas"] = clampi(int(fp.get("estrelas", 0)), 0, 3)
			fp["melhor_onda"] = maxi(0, int(fp.get("melhor_onda", 0)))
			fp["concluida"] = bool(fp.get("concluida", false))
	for ek in DEFAULTS["estatisticas"]:
		if not save_data["estatisticas"].has(ek):
			save_data["estatisticas"][ek] = 0
		else:
			save_data["estatisticas"][ek] = maxi(0, int(save_data["estatisticas"][ek]))
	save_data["tutorial_visto"] = bool(save_data.get("tutorial_visto", false))
	var cfg: Dictionary = save_data["config"]
	cfg["master"] = clampf(float(cfg.get("master", 1.0)), 0.0, 1.0)
	cfg["sfx"] = clampf(float(cfg.get("sfx", 0.9)), 0.0, 1.0)
	cfg["music"] = clampf(float(cfg.get("music", 0.7)), 0.0, 1.0)
	cfg["fullscreen"] = bool(cfg.get("fullscreen", false))
	cfg["graphics_quality"] = clampi(int(cfg.get("graphics_quality", 2)), 0, 3)
	cfg["screen_shake"] = clampf(float(cfg.get("screen_shake", 1.0)), 0.0, 1.0)
	cfg["reduce_motion"] = bool(cfg.get("reduce_motion", false))
	var clean_rank: Array = []
	for r in save_data["endless_ranking"]:
		if r is Dictionary:
			clean_rank.append(r)
	save_data["endless_ranking"] = clean_rank


func _sanitize_materials() -> void:
	if not (save_data.get("mat", null) is Dictionary):
		save_data["mat"] = DEFAULTS["mat"].duplicate(true)
	var mats: Dictionary = save_data["mat"]
	# Saves antigos só tinham "pedra" (Pedra +1). Espelha em pedra_1.
	if mats.has("pedra"):
		mats["pedra"] = maxi(0, int(mats["pedra"]))
		mats["pedra_1"] = int(mats["pedra"])
	elif mats.has("pedra_1"):
		mats["pedra_1"] = maxi(0, int(mats["pedra_1"]))
		mats["pedra"] = int(mats["pedra_1"])
	for k in DEFAULTS["mat"]:
		if not mats.has(k):
			mats[k] = DEFAULTS["mat"][k]
		else:
			mats[k] = maxi(0, int(mats[k]))
	# Qualquer chave extra numérica (drops futuros) permanece, só normaliza o tipo.
	for k in mats.keys():
		var v: Variant = mats[k]
		if v is int or v is float:
			mats[k] = maxi(0, int(v))
	mats["pedra_1"] = int(mats.get("pedra", 0))
	# Jade/cristais/PB: o topo do save é a fonte da verdade; mat só espelha.
	for cur in ["jade", "cristais", "pb"]:
		if not save_data.has(cur):
			save_data[cur] = maxi(0, int(mats.get(cur, DEFAULTS.get(cur, 0))))
		save_data[cur] = maxi(0, int(save_data[cur]))
		mats[cur] = int(save_data[cur])


func _sanitize_gems() -> void:
	if not (save_data.get("gem", null) is Dictionary):
		save_data["gem"] = DEFAULTS["gem"].duplicate(true)
	var gems: Dictionary = save_data["gem"]
	for gid in DEFAULTS["gem"]:
		if not gems.has(gid):
			gems[gid] = 0
		else:
			gems[gid] = maxi(0, int(gems[gid]))
	for gid in gems.keys():
		gems[str(gid)] = maxi(0, int(gems[gid]))


func _sanitize_item(item: Dictionary) -> Dictionary:
	if str(item.get("slot", "")).strip_edges() == "":
		return item
	item["forge"] = clampi(int(item.get("forge", 0)), 0, 12)
	item["sockets"] = clampi(int(item.get("sockets", 0)), 0, 2)
	var gems: Array = []
	if item.get("gems", null) is Array:
		for g in item["gems"]:
			var gid := str(g)
			if gid != "":
				gems.append(gid)
	while gems.size() > int(item["sockets"]):
		gems.pop_back()
	item["gems"] = gems
	if not (item.get("stats", null) is Dictionary):
		item["stats"] = {}
	return item


func _dup(v: Variant) -> Variant:
	if v is Dictionary or v is Array:
		return v.duplicate(true)
	return v


func add_stat(key: String, amount: int = 1) -> int:
	if not (save_data.get("estatisticas", null) is Dictionary):
		save_data["estatisticas"] = DEFAULTS["estatisticas"].duplicate(true)
	var cur := int(save_data["estatisticas"].get(key, 0)) + amount
	save_data["estatisticas"][key] = cur
	return cur


func set_max_stat(key: String, value: int) -> int:
	if not (save_data.get("estatisticas", null) is Dictionary):
		save_data["estatisticas"] = DEFAULTS["estatisticas"].duplicate(true)
	var cur := maxi(int(save_data["estatisticas"].get(key, 0)), value)
	save_data["estatisticas"][key] = cur
	return cur


func _economy() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/EconomyManager")


func _sync_economy_after_load() -> void:
	var eco := _economy()
	if eco != null and eco.has_method("reload_from_save"):
		eco.reload_from_save()


func _flush_economy_before_store() -> void:
	var eco := _economy()
	if eco != null and eco.has_method("persist_to_save"):
		eco.persist_to_save(false)


func get_ouro() -> int:
	var eco := _economy()
	if eco != null and eco.has_method("get_ouro"):
		return int(eco.get_ouro())
	return maxi(0, int(save_data.get("ouro", 0)))


func add_ouro(amount: int) -> bool:
	var eco := _economy()
	if eco != null and eco.has_method("add_ouro"):
		var res: Dictionary = eco.add_ouro(amount)
		return bool(res.get("ok", false))
	if amount < 0:
		return false
	save_data["ouro"] = maxi(0, int(save_data.get("ouro", 0)) + amount)
	store()
	return true


func spend_ouro(amount: int) -> bool:
	var eco := _economy()
	if eco != null and eco.has_method("spend_ouro"):
		var res: Dictionary = eco.spend_ouro(amount)
		return bool(res.get("ok", false))
	if amount < 0:
		return false
	if int(save_data.get("ouro", 0)) < amount:
		return false
	save_data["ouro"] = int(save_data.get("ouro", 0)) - amount
	store()
	return true


func store() -> void:
	if _restaurando_sistemas:
		return
	_flush_economy_before_store()
	_atualizar_sistemas(true)
	save_data["versao"] = SAVE_VERSION
	if FileAccess.file_exists(SAVE_PATH):
		var prev: Variant = _read_json(SAVE_PATH)
		if prev is Dictionary and not prev.has("__invalid__"):
			DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH)
	var payload := JSON.stringify(save_data, "	")
	var tmp := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if tmp != null:
		tmp.store_string(payload)
		tmp.flush()
		tmp.close()
		var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
		if err == OK:
			return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: não foi possível gravar o save")
		return
	file.store_string(payload)
	file.close()


func _atualizar_sistemas(gravando: bool) -> void:
	var ranking_script = load("res://scripts/systems/RankingManager.gd")
	var set_script = load("res://scripts/systems/SetManager.gd")
	var lot_script = load("res://scripts/systems/LoteriaManager.gd")
	var t := Engine.get_main_loop() as SceneTree
	var principal: bool = t != null and t.root != null and t.root.get_node_or_null("SaveManager") == self
	var rank: Node = null
	var sets: Node = null
	var lot_mgr: Node = null
	var anterior_override: Node = null

	if principal:
		# Cria a mesma instância usada pela UI, adiando sua entrada na árvore
		# se o root ainda estiver inicializando os autoloads.
		rank = ranking_script.obter()
		sets = set_script.obter()
		lot_mgr = lot_script.obter()
		anterior_override = rank._save_override
		rank._save_override = self
	else:
		rank = ranking_script.new()
		sets = set_script.new()
		lot_mgr = lot_script.new()
		rank.configurar(self)

	if gravando:
		save_data["lot"] = lot_mgr.serialize(self)
		save_data["ranking_v99"] = rank.serialize()
		save_data["sets_ativos"] = sets.serialize(self)
	else:
		lot_mgr.deserialize(save_data.get("lot", []), self)
		rank.deserialize(save_data.get("ranking_v99", {}), false)
		var sets_salvos: Variant = save_data.get("sets_ativos", {})
		sets.deserialize(sets_salvos)
		# Saves antigos ou inválidos recalculam os bônus a partir dos equipamentos.
		if not (sets_salvos is Dictionary) or (sets_salvos as Dictionary).is_empty():
			sets.serialize(self)
		save_data["sets_ativos"] = sets.get_estado_ativo()

	if principal:
		rank._save_override = anterior_override
	else:
		rank.free()
		sets.free()
		lot_mgr.free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		var p := get_node_or_null("/root/Progression")
		if p != null and "level" in p:
			save_data["nivel"] = int(p.level)
			save_data["level"] = int(p.level)
			save_data["xp_prog"] = int(p.xp)
		store()


func get_level() -> int:
	return maxi(1, int(save_data.get("nivel", 1)))


func reset_progress() -> void:
	var prev_cfg: Dictionary = save_data.get("config", DEFAULTS["config"]).duplicate(true)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH)
	save_data = DEFAULTS.duplicate(true)
	save_data["config"] = prev_cfg
	save_data["tutorial_visto"] = true
	save_data["inv"] = [
		{"nome": "Espada de Ferro", "slot": "arma", "stats": {"atk": 12}, "forge": 0, "qualidade": "comum"},
		{"nome": "Armadura de Couro", "slot": "armadura", "stats": {"def": 8, "vida": 30}, "forge": 0, "qualidade": "comum"},
		{"nome": "Botas Leves", "slot": "botas", "stats": {"vel": 6, "def": 2}, "forge": 0, "qualidade": "comum"},
		{"nome": "Anel de Cobre", "slot": "anel", "stats": {"atk": 5}, "forge": 0, "qualidade": "comum"},
		{"nome": "Colar Simples", "slot": "colar", "stats": {"vida": 20, "atk": 2}, "forge": 0, "qualidade": "comum"},
		{"nome": "Poção de Vida", "tipo": "consumivel", "efeito": "cura", "valor": 50, "forge": 0},
		{"nome": "Poção de Mana", "tipo": "consumivel", "efeito": "energia", "valor": 30, "forge": 0},
	]
	_sanitize()
	_restaurando_sistemas = true
	_atualizar_sistemas(false)
	_restaurando_sistemas = false
	var eco := _economy()
	if eco != null and eco.has_method("reset_economy"):
		eco.reset_economy()
	else:
		store()
	var prog := get_node_or_null("/root/Progression")
	if prog != null and "level" in prog:
		prog.level = 1
		prog.xp = 0
		prog.xp_to_next = 100
		if prog.has_signal("xp_changed"):
			prog.xp_changed.emit(0, 100, 1)
	var dm := get_node_or_null("/root/DailyMissions")
	if dm != null and dm.has_method("reset_state"):
		dm.reset_state()
	var sk := get_node_or_null("/root/SkillSystem")
	if sk != null and sk.has_method("reset"):
		sk.reset()
	var tal := get_node_or_null("/root/Talents")
	if tal != null and tal.has_signal("talents_changed"):
		tal.talents_changed.emit()
	sistemas_restaurados.emit()
