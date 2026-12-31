extends Node
# Achievements (autoload) — conquistas com progresso, desbloqueio automático,
# popup (sinal achievement_unlocked), coleta de recompensa e salvamento em save_data["conquistas"].

signal achievement_unlocked(id: String, nome: String, ouro: int)
signal achievements_changed

const CATALOG := [
	{"id": "primeiro_sangue", "nome": "Primeiro Sangue", "desc": "Derrote 1 inimigo", "stat": "kills_total", "alvo": 1, "ouro": 50, "mat": "", "mat_qtd": 0},
	{"id": "cacador_50", "nome": "Caçador Veterano", "desc": "Derrote 50 inimigos", "stat": "kills_total", "alvo": 50, "ouro": 180, "mat": "pedra", "mat_qtd": 2},
	{"id": "matador_chefe", "nome": "Matador de Chefe", "desc": "Derrote 1 chefe", "stat": "bosses_total", "alvo": 1, "ouro": 150, "mat": "frag", "mat_qtd": 2},
	{"id": "combo_mestre", "nome": "Mestre do Combo", "desc": "Alcance combo x10", "stat": "max_combo", "alvo": 10, "ouro": 120, "mat": "pedra", "mat_qtd": 1},
	{"id": "ferreiro", "nome": "Aprendiz de Ferreiro", "desc": "Forje 1 equipamento com sucesso", "stat": "forges_total", "alvo": 1, "ouro": 100, "mat": "pedra", "mat_qtd": 2},
	{"id": "comprador", "nome": "Cliente Fiel", "desc": "Faça 3 compras na loja", "stat": "compras_total", "alvo": 3, "ouro": 90, "mat": "", "mat_qtd": 0},
	{"id": "fase_1", "nome": "Guardião da Floresta", "desc": "Conclua a Fase 1", "stat": "stage_1", "alvo": 1, "ouro": 150, "mat": "perola", "mat_qtd": 1},
	{"id": "todas_fases", "nome": "Lenda do Refúgio", "desc": "Conclua as 3 fases", "stat": "stages_all", "alvo": 3, "ouro": 500, "mat": "essencia", "mat_qtd": 2},
	{"id": "cacador_elites", "nome": "Caçador de Elites", "desc": "Derrote 5 inimigos Elite", "stat": "elites_total", "alvo": 5, "ouro": 250, "mat": "pedra", "mat_qtd": 2},
	{"id": "reflexos_aco", "nome": "Reflexos de Aço", "desc": "Execute 3 Esquivas Perfeitas", "stat": "esquivas_perfeitas", "alvo": 3, "ouro": 250, "mat": "perola", "mat_qtd": 1},
	{"id": "cidadela_sombria", "nome": "Conquistador da Cidadela", "desc": "Conclua a Fase 4 — Cidadela Sombria", "stat": "stage_4", "alvo": 1, "ouro": 600, "mat": "essencia", "mat_qtd": 2},
	{"id": "sobrevivente_infinito", "nome": "Sobrevivente do Infinito", "desc": "Alcance a onda 10 no Modo Infinito", "stat": "endless_best", "alvo": 10, "ouro": 400, "mat": "selo", "mat_qtd": 1},
]

var unlocked: Dictionary = {}


func _ready() -> void:
	_load_from_save()


func _load_from_save() -> void:
	unlocked.clear()
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	var saved = s.save_data.get("conquistas", {})
	if saved is Dictionary:
		for k in saved:
			if saved[k] is Dictionary and bool(saved[k].get("desbloqueada", false)):
				unlocked[str(k)] = true


func get_progress(entry: Dictionary) -> int:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return 0
	var stat := str(entry.get("stat", ""))
	if stat == "stage_1":
		var fp = s.save_data.get("fases_progresso", {}).get("1", {})
		return 1 if (fp is Dictionary and bool(fp.get("concluida", false))) else 0
	if stat == "endless_best":
		var best_e := 0
		var rk = s.save_data.get("endless_ranking", [])
		if rk is Array:
			for row in rk:
				if row is Dictionary:
					best_e = maxi(best_e, int(row.get("onda", 0)))
		return best_e
	if stat == "stage_4":
		var fp4 = s.save_data.get("fases_progresso", {}).get("4", {})
		return 1 if (fp4 is Dictionary and bool(fp4.get("concluida", false))) else 0
	if stat == "stages_all":
		var n := 0
		var fp_all = s.save_data.get("fases_progresso", {})
		if fp_all is Dictionary:
			for sk in ["1", "2", "3"]:
				var fp = fp_all.get(sk, {})
				if fp is Dictionary and bool(fp.get("concluida", false)):
					n += 1
		return n
	var stats = s.save_data.get("estatisticas", {})
	if stats is Dictionary:
		return int(stats.get(stat, 0))
	return 0


func get_all() -> Array:
	var s := get_node_or_null("/root/SaveManager")
	var saved: Dictionary = s.save_data.get("conquistas", {}) if s and s.save_data.get("conquistas", null) is Dictionary else {}
	var out: Array = []
	for d in CATALOG:
		var item: Dictionary = d.duplicate(true)
		var st = saved.get(d.id, {})
		var prog := mini(get_progress(d), int(d.alvo))
		var is_unl := bool(st.get("desbloqueada", false)) if st is Dictionary else false
		if prog >= int(d.alvo):
			is_unl = true
		item["progresso"] = prog
		item["desbloqueada"] = is_unl
		item["coletada"] = bool(st.get("coletada", false)) if st is Dictionary else false
		out.append(item)
	return out


func check_all() -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	if not (s.save_data.get("conquistas", null) is Dictionary):
		s.save_data["conquistas"] = {}
	var saved: Dictionary = s.save_data["conquistas"]
	var changed := false
	for d in CATALOG:
		var id: String = d.id
		var st: Dictionary = saved.get(id, {"desbloqueada": false, "coletada": false})
		if not bool(st.get("desbloqueada", false)) and get_progress(d) >= int(d.alvo):
			st["desbloqueada"] = true
			saved[id] = st
			unlocked[id] = true
			changed = true
			achievement_unlocked.emit(id, str(d.nome), int(d.ouro))
	if changed:
		s.store()
		achievements_changed.emit()


## Compatibilidade com chamadas antigas.
func unlock(id: String, nome: String) -> void:
	if unlocked.has(id):
		return
	unlocked[id] = true
	var s := get_node_or_null("/root/SaveManager")
	if s:
		if not (s.save_data.get("conquistas", null) is Dictionary):
			s.save_data["conquistas"] = {}
		if not s.save_data["conquistas"].has(id):
			s.save_data["conquistas"][id] = {"desbloqueada": true, "coletada": false}
		else:
			s.save_data["conquistas"][id]["desbloqueada"] = true
		s.store()
	achievement_unlocked.emit(id, nome, 0)
	achievements_changed.emit()


func claim(id: String) -> String:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return "Sem save"
	check_all()
	var entry: Dictionary = {}
	for d in CATALOG:
		if d.id == id:
			entry = d
			break
	if entry.is_empty():
		return "Conquista inválida"
	var saved: Dictionary = s.save_data.get("conquistas", {})
	var st: Dictionary = saved.get(id, {"desbloqueada": false, "coletada": false})
	if not bool(st.get("desbloqueada", false)):
		return "Conquista ainda não desbloqueada"
	if bool(st.get("coletada", false)):
		return "Recompensa já coletada"
	st["coletada"] = true
	saved[id] = st
	s.save_data["conquistas"] = saved
	var gold := int(entry.get("ouro", 0))
	s.save_data["ouro"] = int(s.save_data.get("ouro", 0)) + gold
	var extra := ""
	var mat_id := str(entry.get("mat", ""))
	var mat_qtd := int(entry.get("mat_qtd", 0))
	if mat_id != "" and mat_qtd > 0:
		if not (s.save_data.get("mat", null) is Dictionary):
			s.save_data["mat"] = {}
		s.save_data["mat"][mat_id] = int(s.save_data["mat"].get(mat_id, 0)) + mat_qtd
		extra = " +%d %s" % [mat_qtd, mat_id]
	s.store()
	achievements_changed.emit()
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("ui_claim")
	return "Coletada: +%d ouro%s" % [gold, extra]
