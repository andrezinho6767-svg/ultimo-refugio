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
	"loteria": {},
	"trajes_desbloqueados": [],
	"traje_equipado": "",
	"metamorfose": {},
	"arvore_linhagem": {},
	"poder": 0,
	"missoes_v99": {},
	"ranking_v99": {},
	"sets_ativos": {},
	"set_bonus_definido": {},
	"sistemas_integracao": {},
	"gemas_por_grau": {},
	"transmog_estilo": {},
	"habilidades": {},
	"consumiveis": {},
	"modos_v99": {},
	"energia_ts": 0,
	"missoes_mapa": {},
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

const VALID_CLASSES := ["warrior", "trojan", "archer", "taoist", "ninja", "monk"]

signal sistemas_restaurados

var save_data: Dictionary = DEFAULTS.duplicate(true)
var loaded_from_disk: bool = false
var recovered_from_backup: bool = false
var corrupt_detected: bool = false
var _restaurando_sistemas: bool = false
var _serializando_sistemas: bool = false
var _sistemas_boot_ok: bool = false
var _em_autoload_ready: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_em_autoload_ready = true
	load_save()
	_em_autoload_ready = false
	call_deferred("_finalizar_boot_sistemas")
	call_deferred("_ligar_transmog_changed")
	call_deferred("_run_startup_diagnostic")


func _ligar_transmog_changed() -> void:
	var transmog := _sys_node("TransmogManager", "res://scripts/systems/TransmogManager.gd")
	if transmog != null:
		if transmog.has_method("configurar"):
			transmog.configurar(self)
		if transmog.has_method("ligar_ponte"):
			transmog.ligar_ponte()
	var arvore := get_tree()
	if arvore != null and not arvore.node_added.is_connected(_on_node_added_transmog):
		arvore.node_added.connect(_on_node_added_transmog)
	_conectar_emissores_transmog(arvore.root if arvore != null else null)


func _on_node_added_transmog(node: Node) -> void:
	if node != null and node.has_signal("transmog_changed"):
		_conectar_sinal_transmog(node)


func _conectar_emissores_transmog(raiz: Node) -> void:
	if raiz == null:
		return
	if raiz.has_signal("transmog_changed"):
		_conectar_sinal_transmog(raiz)
	for filho in raiz.get_children():
		_conectar_emissores_transmog(filho)


func _conectar_sinal_transmog(emissor: Node) -> void:
	if emissor == null or not emissor.has_signal("transmog_changed"):
		return
	if not emissor.transmog_changed.is_connected(_on_transmog_changed):
		emissor.transmog_changed.connect(_on_transmog_changed)


func _on_transmog_changed(classe: String, estilo: String) -> void:
	var transmog := _sys_node("TransmogManager", "res://scripts/systems/TransmogManager.gd")
	if transmog != null and transmog.has_method("gravar_escolha_visual"):
		transmog.gravar_escolha_visual(classe, estilo)
		return
	if not (save_data.get("transmog_estilo", null) is Dictionary):
		save_data["transmog_estilo"] = {}
	var bloco: Dictionary = save_data["transmog_estilo"]
	bloco["classe"] = classe.strip_edges().to_lower()
	bloco["estilo"] = estilo
	save_data["transmog_estilo"] = bloco
	store()


func _finalizar_boot_sistemas() -> void:
	_sistemas_boot_ok = true
	_restaurar_sistemas(int(save_data.get("poder", 0)) <= 0)
	sistemas_restaurados.emit()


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
	save_data = DEFAULTS.duplicate(true)
	loaded_from_disk = false
	recovered_from_backup = false
	corrupt_detected = false
	var data: Variant = _read_json(SAVE_PATH)
	if data == null:
		_sync_economy_after_load()
		_agendar_restauracao(false)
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
			_sync_economy_after_load()
			_agendar_restauracao(false)
			return
	var orig_ver := int(data.get("versao", 0))
	var tinha_poder: bool = data is Dictionary and (data as Dictionary).has("poder")
	save_data.merge(data, true)
	if not tinha_poder:
		save_data["poder"] = 0
	loaded_from_disk = true
	_migrate(orig_ver)
	_sanitize()
	_sync_economy_after_load()
	_agendar_restauracao(not tinha_poder)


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
		"taoista": "taoist", "taoísta": "taoist", "ninja": "ninja",
		"monge": "monk", "monk": "monk"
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
	_sanitize_sistemas_v99()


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
	_serializar_sistemas()
	_flush_economy_before_store()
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
	_resetar_sistemas()
	_restaurar_sistemas(true)
	sistemas_restaurados.emit()


func _sanitize_sistemas_v99() -> void:
	if not (save_data.get("lot", null) is Array):
		save_data["lot"] = []
	if not (save_data.get("loteria", null) is Dictionary):
		save_data["loteria"] = {}
	if not (save_data.get("trajes_desbloqueados", null) is Array):
		save_data["trajes_desbloqueados"] = []
	if not (save_data.get("traje_equipado", null) is String):
		save_data["traje_equipado"] = ""
	if not (save_data.get("metamorfose", null) is Dictionary):
		save_data["metamorfose"] = {}
	if not (save_data.get("arvore_linhagem", null) is Dictionary):
		save_data["arvore_linhagem"] = {}
	if not (save_data.get("missoes_v99", null) is Dictionary):
		save_data["missoes_v99"] = {}
	if not (save_data.get("ranking_v99", null) is Dictionary):
		save_data["ranking_v99"] = {}
	if not (save_data.get("sets_ativos", null) is Dictionary):
		save_data["sets_ativos"] = {}
	if not (save_data.get("set_bonus_definido", null) is Dictionary):
		save_data["set_bonus_definido"] = {}
	if not (save_data.get("sistemas_integracao", null) is Dictionary):
		save_data["sistemas_integracao"] = {}
	if not (save_data.get("gemas_por_grau", null) is Dictionary):
		save_data["gemas_por_grau"] = {}
	if not (save_data.get("transmog_estilo", null) is Dictionary):
		save_data["transmog_estilo"] = {}
	if not (save_data.get("habilidades", null) is Dictionary):
		save_data["habilidades"] = {}
	var poder_raw: Variant = save_data.get("poder", 0)
	if not (poder_raw is int or poder_raw is float):
		save_data["poder"] = 0
	else:
		save_data["poder"] = int(poder_raw)


func _sys_node(autoload_name: String, path: String) -> Node:
	if is_inside_tree():
		var n := get_node_or_null("/root/" + autoload_name)
		if n != null:
			return n
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n2 := t.root.get_node_or_null(autoload_name)
		if n2 != null:
			return n2
	if not ResourceLoader.exists(path):
		return null
	var scr: Variant = load(path)
	if scr == null:
		return null
	if scr is GDScript and not (scr as GDScript).can_instantiate():
		return null
	if scr.has_method("obter"):
		return scr.obter()
	if scr.has_method("instancia"):
		return scr.instancia()
	if scr is GDScript:
		return (scr as GDScript).new()
	return null


func _agendar_restauracao(recalcular_poder: bool) -> void:
	if _em_autoload_ready:
		return
	_restaurar_sistemas(recalcular_poder)
	sistemas_restaurados.emit()


func _serializar_sistemas() -> void:
	if _serializando_sistemas or _restaurando_sistemas:
		return
	_serializando_sistemas = true
	var lot := _sys_node("LoteriaManager", "res://scripts/systems/LoteriaManager.gd")
	if lot != null and lot.has_method("serialize_lot"):
		save_data["lot"] = lot.serialize_lot(self)
	if lot != null and lot.has_method("serialize_loteria"):
		save_data["loteria"] = lot.serialize_loteria()
	var trajes := _sys_node("TrajesManager", "res://scripts/systems/TrajesManager.gd")
	if trajes != null and trajes.has_method("serialize"):
		var bloco_t: Variant = trajes.serialize(self)
		if bloco_t is Dictionary:
			save_data["trajes_desbloqueados"] = (bloco_t as Dictionary).get("trajes_desbloqueados", save_data.get("trajes_desbloqueados", []))
			save_data["traje_equipado"] = str((bloco_t as Dictionary).get("traje_equipado", save_data.get("traje_equipado", "")))
	var meta := _sys_node("MetamorfoseManager", "res://scripts/systems/MetamorfoseManager.gd")
	if meta != null and meta.has_method("serialize"):
		save_data["metamorfose"] = meta.serialize()
	var missoes := _sys_node("MissoesSys", "res://scripts/systems/MissoesManager.gd")
	if missoes != null and missoes.has_method("serialize"):
		save_data["missoes_v99"] = missoes.serialize()
	var arvore := _sys_node("ArvoreLinhagem", "res://scripts/systems/ArvoreLinhagem.gd")
	if arvore != null and arvore.has_method("serialize"):
		save_data["arvore_linhagem"] = arvore.serialize()
	var poder := _sys_node("PoderBatalha", "res://scripts/systems/PoderBatalha.gd")
	if poder != null and poder.has_method("serialize"):
		save_data["poder"] = poder.serialize(self)
	var rank := _sys_node("RankingManager", "res://scripts/systems/RankingManager.gd")
	if rank != null and rank.has_method("serialize"):
		save_data["ranking_v99"] = rank.serialize()
	var sets := _sys_node("SetManager", "res://scripts/systems/SetManager.gd")
	if sets != null and sets.has_method("serialize"):
		save_data["sets_ativos"] = sets.serialize(self)
	var set_def := _sys_node("SetBonusDefinido", "res://scripts/systems/SetBonusDefinido.gd")
	if set_def != null and set_def.has_method("serialize"):
		save_data["set_bonus_definido"] = set_def.serialize(self)
	var sist := _sys_node("SistemasIntegracao", "res://scripts/systems/SistemasIntegracao.gd")
	if sist != null and sist.has_method("serialize"):
		save_data["sistemas_integracao"] = sist.serialize()
	var forge := get_node_or_null("/root/ForgeSys") if is_inside_tree() else null
	if forge == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			forge = tree.root.get_node_or_null("ForgeSys")
	if forge != null and forge.has_method("serialize_gemas_por_grau"):
		save_data["gemas_por_grau"] = forge.serialize_gemas_por_grau()
	var transmog := _sys_node("TransmogManager", "res://scripts/systems/TransmogManager.gd")
	if transmog != null and transmog.has_method("serialize"):
		save_data["transmog_estilo"] = transmog.serialize()
	var hab := _sys_node("HabilidadesSys", "res://scripts/systems/HabilidadesManager.gd")
	if hab != null and hab.has_method("serialize"):
		save_data["habilidades"] = hab.serialize()
	_serializando_sistemas = false


func _restaurar_sistemas(recalcular_poder: bool) -> void:
	_restaurando_sistemas = true
	var lot := _sys_node("LoteriaManager", "res://scripts/systems/LoteriaManager.gd")
	if lot != null:
		if lot.has_method("configurar"):
			lot.configurar(self)
		if lot.has_method("deserialize_save"):
			lot.deserialize_save(save_data.get("lot", []), save_data.get("loteria", {}), self)
		elif lot.has_method("sanitizar_lot"):
			save_data["lot"] = lot.sanitizar_lot(save_data.get("lot", []))
	var trajes := _sys_node("TrajesManager", "res://scripts/systems/TrajesManager.gd")
	if trajes != null:
		if trajes.has_method("configurar"):
			trajes.configurar(self, _economy())
		if trajes.has_method("deserialize"):
			trajes.deserialize(save_data.get("trajes_desbloqueados", []), save_data.get("traje_equipado", ""), self)
	var meta := _sys_node("MetamorfoseManager", "res://scripts/systems/MetamorfoseManager.gd")
	if meta != null:
		if meta.has_method("configurar"):
			meta.configurar(self)
		if meta.has_method("deserialize"):
			meta.deserialize(save_data.get("metamorfose", {}))
	var missoes := _sys_node("MissoesSys", "res://scripts/systems/MissoesManager.gd")
	if missoes != null:
		if missoes.has_method("configurar"):
			missoes.configurar(self, _economy(), get_node_or_null("/root/ForgeSys") if is_inside_tree() else null, false)
		var bloco_m: Variant = save_data.get("missoes_v99", {})
		if missoes.has_method("deserialize"):
			if bloco_m is Dictionary:
				missoes.deserialize(bloco_m)
			else:
				missoes.deserialize({})
		if missoes.has_method("serialize"):
			save_data["missoes_v99"] = missoes.serialize()
	var arvore := _sys_node("ArvoreLinhagem", "res://scripts/systems/ArvoreLinhagem.gd")
	if arvore != null:
		if arvore.has_method("configurar"):
			arvore.configurar(self, _economy())
		if arvore.has_method("deserialize"):
			arvore.deserialize(save_data.get("arvore_linhagem", {}), self)
		if arvore.has_method("serialize"):
			save_data["arvore_linhagem"] = arvore.serialize()
	var forge := get_node_or_null("/root/ForgeSys") if is_inside_tree() else null
	if forge == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			forge = tree.root.get_node_or_null("ForgeSys")
	if forge != null and forge.has_method("deserialize_gemas_por_grau"):
		forge.deserialize_gemas_por_grau(save_data.get("gemas_por_grau", {}))
		if forge.has_method("serialize_gemas_por_grau"):
			save_data["gemas_por_grau"] = forge.serialize_gemas_por_grau()
	var transmog := _sys_node("TransmogManager", "res://scripts/systems/TransmogManager.gd")
	if transmog != null:
		if transmog.has_method("configurar"):
			transmog.configurar(self)
		if transmog.has_method("deserialize"):
			transmog.deserialize(save_data.get("transmog_estilo", {}))
		if transmog.has_method("aplicar_no_visual"):
			transmog.aplicar_no_visual()
		if transmog.has_method("serialize"):
			save_data["transmog_estilo"] = transmog.serialize()
		if transmog.has_method("ligar_ponte"):
			transmog.ligar_ponte()
	var hab := _sys_node("HabilidadesSys", "res://scripts/systems/HabilidadesManager.gd")
	if hab != null:
		if hab.has_method("configurar"):
			hab.configurar(self, false)
		if hab.has_method("deserialize"):
			var bloco_h: Variant = save_data.get("habilidades", {})
			hab.deserialize(bloco_h if bloco_h is Dictionary else {})
		if hab.has_method("serialize"):
			save_data["habilidades"] = hab.serialize()
	var poder_carregado: Variant = save_data.get("poder", 0)
	var rank := _sys_node("RankingManager", "res://scripts/systems/RankingManager.gd")
	if rank != null:
		if rank.has_method("configurar"):
			rank.configurar(self, _economy(), null)
		if rank.has_method("set_auto_store"):
			rank.set_auto_store(false)
		var bloco_r: Variant = save_data.get("ranking_v99", {})
		if bloco_r is Dictionary and not (bloco_r as Dictionary).is_empty() and rank.has_method("deserialize"):
			rank.deserialize(bloco_r)
		elif rank.has_method("ensure_save_fields"):
			rank.ensure_save_fields()
		if rank.has_method("serialize"):
			save_data["ranking_v99"] = rank.serialize()
	var sets := _sys_node("SetManager", "res://scripts/systems/SetManager.gd")
	if sets != null:
		if sets.has_method("deserialize"):
			sets.deserialize(save_data.get("sets_ativos", {}), self)
		if sets.has_method("serialize"):
			save_data["sets_ativos"] = sets.serialize(self)
	var set_def := _sys_node("SetBonusDefinido", "res://scripts/systems/SetBonusDefinido.gd")
	if set_def != null:
		if set_def.has_method("configurar"):
			set_def.configurar(self)
		if set_def.has_method("deserialize"):
			set_def.deserialize(save_data.get("set_bonus_definido", {}), self)
		if set_def.has_method("estado_atual"):
			save_data["set_bonus_definido"] = set_def.estado_atual()
	var sist := _sys_node("SistemasIntegracao", "res://scripts/systems/SistemasIntegracao.gd")
	if sist != null:
		if sist.has_method("configurar"):
			sist.configurar(self, _economy())
		if sist.has_method("deserialize"):
			sist.deserialize(save_data.get("sistemas_integracao", {}))
		if sist.has_method("serialize"):
			save_data["sistemas_integracao"] = sist.serialize()
	if (poder_carregado is int or poder_carregado is float) and int(poder_carregado) > 0 and not recalcular_poder:
		save_data["poder"] = int(poder_carregado)
	var poder := _sys_node("PoderBatalha", "res://scripts/systems/PoderBatalha.gd")
	if poder != null:
		if poder.has_method("configurar"):
			poder.configurar(self, _economy(), arvore, trajes)
		var poder_raw: Variant = save_data.get("poder", 0)
		if recalcular_poder or not (poder_raw is int or poder_raw is float) or int(poder_raw) <= 0:
			if poder.has_method("deserialize"):
				poder.deserialize(0, self)
			elif poder.has_method("calcular"):
				save_data["poder"] = int(poder.calcular())
		elif poder.has_method("deserialize"):
			poder.deserialize(poder_raw, self)
		if poder.has_method("poder_atual"):
			save_data["poder"] = int(poder.poder_atual())
	_restaurando_sistemas = false


func _resetar_sistemas() -> void:
	_restaurando_sistemas = true
	for path in [
		"res://scripts/systems/LoteriaManager.gd",
		"res://scripts/systems/TrajesManager.gd",
		"res://scripts/systems/MetamorfoseManager.gd",
		"res://scripts/systems/MissoesManager.gd",
		"res://scripts/systems/ArvoreLinhagem.gd",
		"res://scripts/systems/PoderBatalha.gd",
		"res://scripts/systems/SetBonusDefinido.gd",
		"res://scripts/systems/SistemasIntegracao.gd",
		"res://scripts/systems/TransmogManager.gd",
		"res://scripts/systems/HabilidadesManager.gd",
	]:
		if not ResourceLoader.exists(path):
			continue
		var scr: Variant = load(path)
		if scr == null:
			continue
		var no: Node = null
		if scr.has_method("obter"):
			no = scr.obter()
		elif scr.has_method("instancia"):
			no = scr.instancia()
		if no != null and no.has_method("reset_estado"):
			no.reset_estado()
	save_data["lot"] = []
	save_data["loteria"] = {}
	save_data["trajes_desbloqueados"] = []
	save_data["traje_equipado"] = ""
	save_data["metamorfose"] = {}
	save_data["arvore_linhagem"] = {}
	save_data["poder"] = 0
	save_data["missoes_v99"] = {}
	save_data["ranking_v99"] = {}
	save_data["sets_ativos"] = {}
	save_data["set_bonus_definido"] = {}
	save_data["sistemas_integracao"] = {}
	save_data["gemas_por_grau"] = {}
	save_data["transmog_estilo"] = {}
	save_data["habilidades"] = {}
	_restaurando_sistemas = false
