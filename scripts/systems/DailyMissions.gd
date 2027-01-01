extends Node
# DailyMissions (autoload) — missões diárias com progresso, coleta de recompensa,
# reinício diário e persistência no save.
# Progresso vem de eventos reais:
#   kills  -> Enemy.die()            (report_kill)
#   waves  -> WaveManager            (report_wave)
#   gold   -> loot por morte/onda    (report_gold)
#   skills -> SkillSystem.skill_cast (conectado aqui)

signal missions_changed

var missions = [
	{"tipo": "kills", "texto": "Derrote 30 inimigos", "alvo": 30, "progresso": 0, "concluida": false, "coletada": false, "recompensa": 100},
	{"tipo": "waves", "texto": "Complete 5 ondas", "alvo": 5, "progresso": 0, "concluida": false, "coletada": false, "recompensa": 120},
	{"tipo": "gold", "texto": "Colete 300 de ouro", "alvo": 300, "progresso": 0, "concluida": false, "coletada": false, "recompensa": 80},
	{"tipo": "skills", "texto": "Use 25 habilidades", "alvo": 25, "progresso": 0, "concluida": false, "coletada": false, "recompensa": 60},
]

var weekly_challenges = [
	{"id": "w_kills", "tipo": "kills", "texto": "Derrote 150 inimigos na semana", "alvo": 150, "progresso": 0, "concluida": false, "coletada": false, "ouro": 450, "cristais": 15},
	{"id": "w_elites", "tipo": "elites", "texto": "Derrote 5 inimigos Elite", "alvo": 5, "progresso": 0, "concluida": false, "coletada": false, "ouro": 350, "cristais": 12},
	{"id": "w_waves", "tipo": "waves", "texto": "Conclua 15 ondas na semana", "alvo": 15, "progresso": 0, "concluida": false, "coletada": false, "ouro": 400, "cristais": 15},
]
var day: String = ""
var week_key: String = ""
# IDs do mapa seção 7.1. O array `missions` legado permanece com 4 entradas
# para a tela Diária atual. O progresso do mapa fica em missoes_mapa.
var missoes_mapa: Dictionary = {}
const IDS_MAPA: Array[String] = ["kills", "fase", "terr", "ads", "boss", "arena"]
const METAS_MAPA := {"kills": 100, "fase": 3, "terr": 3, "ads": 1, "boss": 1, "arena": 1}


func _ready() -> void:
	_load_state()
	_check_day()
	var sys := get_node_or_null("/root/SkillSystem")
	if sys and sys.has_signal("skill_cast") and not sys.skill_cast.is_connected(_on_skill_cast):
		sys.skill_cast.connect(_on_skill_cast)


func _on_skill_cast(_hero_class: String, _index: int, _skill: Dictionary) -> void:
	_advance("skills", 1)


func report_kill() -> void:
	_advance("kills", 1)
	reportar_mapa("kills", 1)


func report_elite() -> void:
	_advance("elites", 1)


func report_wave() -> void:
	_advance("waves", 1)


func report_gold(amount: int) -> void:
	if amount > 0:
		_advance("gold", amount)


func _advance(tipo: String, amount: int) -> void:
	_check_day()
	var changed := false
	for m in missions:
		if m.tipo == tipo and not m.concluida:
			m.progresso = mini(int(m.progresso) + amount, int(m.alvo))
			if m.progresso >= m.alvo:
				m.concluida = true
			changed = true
	for w in weekly_challenges:
		if w.tipo == tipo and not w.concluida:
			w.progresso = mini(int(w.progresso) + amount, int(w.alvo))
			if w.progresso >= w.alvo:
				w.concluida = true
			changed = true
	if changed:
		_save_state()
		missions_changed.emit()


## Coleta a recompensa da missão [index]. Retorna mensagem para a UI.
func claim(index: int) -> String:
	_check_day()
	if index < 0 or index >= missions.size():
		return "Missão inválida"
	var m: Dictionary = missions[index]
	if not m.concluida:
		return "Missão ainda não concluída"
	if m.coletada:
		return "Recompensa já coletada"
	m.coletada = true
	var reward := int(m.get("recompensa", 0))
	if has_node("/root/SaveManager"):
		var s = get_node("/root/SaveManager")
		s.save_data.ouro = int(s.save_data.get("ouro", 0)) + reward
	_save_state()
	missions_changed.emit()
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("ui_claim")
	return "Recompensa coletada: +%d ouro" % reward


func claim_weekly(index: int) -> String:
	_check_day()
	if index < 0 or index >= weekly_challenges.size():
		return "Desafio semanal inválido"
	var w: Dictionary = weekly_challenges[index]
	if not w.concluida:
		return "Desafio ainda não concluído"
	if w.coletada:
		return "Recompensa já coletada"
	w.coletada = true
	var g := int(w.get("ouro", 0))
	var cr := int(w.get("cristais", 0))
	if has_node("/root/SaveManager"):
		var s = get_node("/root/SaveManager")
		s.save_data.ouro = int(s.save_data.get("ouro", 0)) + g
		s.save_data.cristais = int(s.save_data.get("cristais", 0)) + cr
	_save_state()
	missions_changed.emit()
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("ui_claim")
	return "Desafio Semanal coletado: +%d ouro +%d cristais" % [g, cr]


func has_claimable() -> bool:
	for m in missions:
		if m.concluida and not m.coletada:
			return true
	for w in weekly_challenges:
		if w.concluida and not w.coletada:
			return true
	return false


func get_status() -> String:
	var text = "Missões Diárias:\n"
	for m in missions:
		var status = "✓" if m.concluida else "%d/%d" % [m.progresso, m.alvo]
		text += "%s - %s\n" % [m.texto, status]
	return text


# ---------------------------------------------------------------- dia / save

func _today() -> String:
	return Time.get_date_string_from_system()


## Chave da semana ISO (segunda a domingo), ex.: "2026-W53".
func iso_week_key(unix: int = -1) -> String:
	var t := int(Time.get_unix_time_from_system()) if unix < 0 else unix
	var dt := Time.get_datetime_dict_from_unix_time(t)
	var wd := int(dt.weekday)            # 0 = domingo ... 6 = sábado
	var iso_dow := 7 if wd == 0 else wd  # 1 = segunda ... 7 = domingo
	# A quinta-feira da mesma semana define o ano ISO.
	var thu := t + (4 - iso_dow) * 86400
	var td := Time.get_datetime_dict_from_unix_time(thu)
	var year := int(td.year)
	var jan1 := int(Time.get_unix_time_from_datetime_dict({"year": year, "month": 1, "day": 1, "hour": 12, "minute": 0, "second": 0}))
	var doy := int(floor(float(thu - jan1) / 86400.0)) + 1
	var week := int((doy - 1) / 7) + 1
	return "%d-W%02d" % [year, week]


func reset_state() -> void:
	for m in missions:
		m.progresso = 0
		m.concluida = false
		m.coletada = false
	for w in weekly_challenges:
		w.progresso = 0
		w.concluida = false
		w.coletada = false
	day = _today()
	week_key = iso_week_key()
	_save_state()
	missions_changed.emit()


func _check_week() -> bool:
	var wk := iso_week_key()
	if week_key == wk:
		return false
	if week_key != "":
		for w in weekly_challenges:
			w.progresso = 0
			w.concluida = false
			w.coletada = false
	week_key = wk
	return true


func _check_day() -> void:
	var today := _today()
	var week_changed := _check_week()
	if day == today:
		if week_changed:
			_save_state()
			missions_changed.emit()
		return
	if day != "":
		for m in missions:
			m.progresso = 0
			m.concluida = false
			m.coletada = false
	day = today
	_save_state()
	missions_changed.emit()


func _save_state() -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager")
	var data := {"day": day, "missions": []}
	for m in missions:
		data.missions.append({"tipo": m.tipo, "progresso": m.progresso, "concluida": m.concluida, "coletada": m.coletada})
	var wdata := {"week": week_key, "items": []}
	for w in weekly_challenges:
		wdata.items.append({"id": w.id, "progresso": w.progresso, "concluida": w.concluida, "coletada": w.coletada})
	s.save_data["daily_missions"] = data
	s.save_data["weekly_challenges"] = wdata
	s.save_data["missoes_mapa"] = missoes_mapa.duplicate(true)
	s.store()


func ids_mapa() -> Array[String]:
	return IDS_MAPA.duplicate()


func _missoes_sys() -> Node:
	var scr: Variant = load("res://scripts/systems/MissoesManager.gd")
	if scr != null and scr.has_method("obter"):
		return scr.obter()
	return null


func reportar_mapa(id: String, qtd: int = 1, contexto: Dictionary = {}) -> Dictionary:
	var chave := id.strip_edges().to_lower()
	if not IDS_MAPA.has(chave) and chave not in ["kills500", "boss3", "terr10", "fase8", "vende"]:
		return {"ok": false, "motivo": "id"}
	_garantir_mapa()
	var st: Dictionary = missoes_mapa.get(chave, {"progresso": 0, "concluida": false, "resgatada": false})
	var meta := int(METAS_MAPA.get(chave, 1))
	if chave == "fase":
		st["progresso"] = maxi(int(st.get("progresso", 0)), qtd)
	else:
		st["progresso"] = int(st.get("progresso", 0)) + qtd
	if int(st["progresso"]) >= meta:
		st["concluida"] = true
	missoes_mapa[chave] = st
	var sys := _missoes_sys()
	if sys != null and sys.has_method("registrar_evento"):
		sys.registrar_evento(chave, qtd, contexto)
	_salvar_mapa()
	missions_changed.emit()
	return {"ok": true, "id": chave, "progresso": int(st["progresso"]), "concluida": bool(st["concluida"])}


func claim_id(id: String) -> Dictionary:
	var chave := id.strip_edges().to_lower()
	var sys := _missoes_sys()
	if sys != null and sys.has_method("resgatar"):
		var res: Variant = sys.resgatar(chave)
		if res is Dictionary:
			return res
	_garantir_mapa()
	var st: Dictionary = missoes_mapa.get(chave, {})
	if st.is_empty() or not bool(st.get("concluida", false)):
		return {"ok": false, "motivo": "incompleta"}
	if bool(st.get("resgatada", false)):
		return {"ok": false, "motivo": "ja_resgatada"}
	st["resgatada"] = true
	missoes_mapa[chave] = st
	_salvar_mapa()
	return {"ok": true, "id": chave}


func resgatar_extra(id: String) -> Dictionary:
	return claim_id(id)


func resgatar_escudo(id: String) -> Dictionary:
	var chave := id if id.begins_with("esc_") else "esc_" + id
	return claim_id(chave)


func resgatar_cronica(id: String) -> Dictionary:
	var chave := id if id.begins_with("cronica_") else "cronica_" + id
	return claim_id(chave)


func resgatar_marco(trilha: String, indice: int = 0) -> Dictionary:
	return claim_id("marco_%s_%d" % [trilha, indice])


func _garantir_mapa() -> void:
	for id in IDS_MAPA:
		if not missoes_mapa.has(id):
			missoes_mapa[id] = {"progresso": 0, "concluida": false, "resgatada": false}


func _salvar_mapa() -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager")
	s.save_data["missoes_mapa"] = missoes_mapa.duplicate(true)


func _load_state() -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager")
	var mapa_salvo: Variant = s.save_data.get("missoes_mapa", {})
	if mapa_salvo is Dictionary:
		missoes_mapa = (mapa_salvo as Dictionary).duplicate(true)
	_garantir_mapa()
	var data = s.save_data.get("daily_missions", {})
	if not (data is Dictionary) or data.is_empty():
		return
	day = str(data.get("day", ""))
	for saved in data.get("missions", []):
		for m in missions:
			if m.tipo == saved.get("tipo", ""):
				m.progresso = int(saved.get("progresso", 0))
				m.concluida = bool(saved.get("concluida", false))
				m.coletada = bool(saved.get("coletada", false))
	var wdata = s.save_data.get("weekly_challenges", {})
	if wdata is Dictionary and not wdata.is_empty():
		week_key = str(wdata.get("week", ""))
		for sw in wdata.get("items", []):
			for w in weekly_challenges:
				if w.id == sw.get("id", ""):
					w.progresso = int(sw.get("progresso", 0))
					w.concluida = bool(sw.get("concluida", false))
					w.coletada = bool(sw.get("coletada", false))
