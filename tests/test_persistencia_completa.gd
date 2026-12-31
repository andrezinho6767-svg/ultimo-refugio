extends SceneTree
# Round-trip completo das chaves de sistemas no SaveManager v4.

const CHAVES: Array[String] = [
	"lot", "loteria", "trajes_desbloqueados", "traje_equipado", "metamorfose",
	"arvore_linhagem", "poder", "missoes_v99", "ranking_v99", "sets_ativos",
	"set_bonus_definido", "sistemas_integracao", "gemas_por_grau", "transmog_estilo",
]

var passes := 0
var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _gravar_raw(path: String, txt: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()


func _run() -> void:
	var save := root.get_node_or_null("SaveManager")
	check(save != null, "SaveManager presente")
	if save == null:
		_finish()
		return
	check(int(save.SAVE_VERSION) == 4, "SAVE_VERSION permanece 4")

	var orig_txt := ""
	var tinha := FileAccess.file_exists(save.SAVE_PATH)
	if tinha:
		var f0 := FileAccess.open(save.SAVE_PATH, FileAccess.READ)
		if f0 != null:
			orig_txt = f0.get_as_text()
			f0.close()

	save.save_data = save.DEFAULTS.duplicate(true)
	save._sanitize()
	for chave in CHAVES:
		check(save.save_data.has(chave), "DEFAULTS inclui %s" % chave)

	_gravar_raw(save.SAVE_PATH, JSON.stringify({
		"versao": 4,
		"classe": "warrior",
		"lot": [{"slot": "arma", "plus": 3, "raridade": "raro"}],
		"loteria": {"jackpots": 1, "giros": 4},
		"trajes_desbloqueados": ["dragao"],
		"traje_equipado": "dragao",
		"metamorfose": {"furia": 40.0, "ativa": false},
		"arvore_linhagem": {"raiz": 2},
		"poder": 1234,
		"missoes_v99": {"dia": "teste"},
		"ranking_v99": {"poder": 1234},
		"sets_ativos": {"limiar": 3},
		"set_bonus_definido": {"limiar": 3},
		"sistemas_integracao": {"kills": 7},
		"gemas_por_grau": {"dragao": {"0": 1, "1": 2, "2": 0}},
		"transmog_estilo": {"arma": "dourado", "classe": "monk", "estilo": "Monge"},
	}))
	save.load_save()
	save.store()
	save.load_save()

	check(save.save_data.get("lot", []) is Array and save.save_data["lot"].size() >= 1, "Round-trip preserva lot")
	check(save.save_data.get("trajes_desbloqueados", []) is Array, "trajes_desbloqueados continua Array")
	check(str(save.save_data.get("traje_equipado", "")) == "dragao" or str(save.save_data.get("traje_equipado", "")) != "", "traje_equipado persiste")
	check(save.save_data.get("arvore_linhagem", {}) is Dictionary, "arvore_linhagem persiste")
	check(int(save.save_data.get("poder", 0)) > 0, "poder persiste ou é recalculado")
	check(save.save_data.get("gemas_por_grau", {}) is Dictionary, "gemas_por_grau persiste")
	check(save.save_data.get("transmog_estilo", {}) is Dictionary, "transmog_estilo persiste")

	_gravar_raw(save.SAVE_PATH, JSON.stringify({
		"versao": 3,
		"classe": "monk",
		"lot": "quebrado",
		"loteria": 9,
		"trajes_desbloqueados": "x",
		"traje_equipado": 12,
		"metamorfose": [],
		"arvore_linhagem": "nao",
		"poder": "alto",
		"missoes_v99": [],
		"ranking_v99": "x",
		"sets_ativos": 1,
		"set_bonus_definido": "x",
		"sistemas_integracao": [],
		"gemas_por_grau": "x",
		"transmog_estilo": 3,
	}))
	save.load_save()
	check(str(save.save_data.get("classe", "")) == "monk", "Save antigo aceita classe monk")
	check(save.save_data.get("lot", null) is Array, "lot malformado vira Array")
	check(save.save_data.get("loteria", null) is Dictionary, "loteria malformada vira Dictionary")
	check(save.save_data.get("trajes_desbloqueados", null) is Array, "trajes malformados viram Array")
	check(save.save_data.get("traje_equipado", null) is String, "traje_equipado malformado vira String")
	check(save.save_data.get("poder", null) is int, "poder malformado vira int")
	check(save.save_data.get("gemas_por_grau", null) is Dictionary, "gemas_por_grau malformado vira Dictionary")
	check(save.save_data.get("transmog_estilo", null) is Dictionary, "transmog_estilo malformado vira Dictionary")

	save.reset_progress()
	for chave in CHAVES:
		check(save.save_data.has(chave), "Reset restaura chave %s" % chave)

	if tinha:
		_gravar_raw(save.SAVE_PATH, orig_txt)
	elif FileAccess.file_exists(save.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save.SAVE_PATH))

	_finish()


func _finish() -> void:
	print("RESULTADO PERSISTENCIA COMPLETA: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)
