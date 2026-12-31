extends SceneTree
# Testes do sistema de Modos de Jogo e Fases do mapa v99.
# Cobre: carga do JSON, desbloqueio/progressão, escala do infinito,
# ranking (inserção, ordenação, top N, desempate) e persistência roundtrip.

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


func _run() -> void:
	var mm := root.get_node_or_null("ModeManager")
	var save := root.get_node_or_null("SaveManager")
	check(mm != null, "Autoload ModeManager presente")
	check(save != null, "Autoload SaveManager presente")
	if mm == null or save == null:
		print("RESULTADO MODOS V99: %d PASS, %d FAIL" % [passes, fails])
		quit(1)
		return

	var backup: Dictionary = save.save_data.duplicate(true)
	_reset_mode_save(save, mm)

	# 1. Carregamento do JSON
	check(FileAccess.file_exists("res://data/modes.json"), "data/modes.json existe")
	var raw := _read_json("res://data/modes.json")
	check(raw.has("_meta") and str(raw["_meta"].get("mapa", "")) == "v99", "JSON declara mapa v99")
	var expected := [
		"campanha", "torre", "arena", "sobrevivencia", "chefes", "ascensao",
		"espiritual", "tita", "acampamento", "campanha_dificil", "torre_infernal",
		"sobrevivencia_extrema",
	]
	var loaded_ok := true
	for id in expected:
		var mode: Dictionary = mm.get_mode(id)
		if mode.is_empty() or str(mode.get("id", "")) != id:
			loaded_ok = false
			break
		for field in ["nome", "descricao", "desbloqueio", "regras", "fases", "dificuldade", "recompensas", "ranking"]:
			if not mode.has(field):
				loaded_ok = false
				break
	check(loaded_ok, "Todos os 12 modos v99 carregam com id, nome, descricao, desbloqueio, regras, fases, dificuldade, recompensas e ranking")
	check(mm.list_mode_ids().size() == 12, "Catálogo contém exatamente 12 modos")
	check(mm.resolve_id("infinito") == "sobrevivencia", "Alias infinito resolve para sobrevivencia")
	check(int(mm.get_mode("campanha").get("fases", {}).get("total", 0)) == 300, "Campanha declara 300 fases")
	check(int(mm.get_mode("torre").get("fases", {}).get("total", 0)) == 300, "Torre declara 300 andares")
	check(bool(mm.get_mode("sobrevivencia").get("infinito", false)), "Sobrevivência é modo infinito")
	check(bool(mm.get_mode("arena").get("ranking", false)), "Arena tem ranking")
	check(not bool(mm.get_mode("campanha").get("ranking", true)), "Campanha não tem ranking")
	var fase1: Dictionary = mm.get_phase_def("campanha", 1)
	check(str(fase1.get("nome", "")).contains("Floresta") and int(fase1.get("ondas", 0)) == 5, "Fase 1 da Campanha é Floresta com 5 ondas")
	var fase5: Dictionary = mm.get_phase_def("campanha", 5)
	check(str(fase5.get("id_mapa", "")) == "vulcao" and int(fase5.get("ondas", 0)) == 8, "Fase 5 da Campanha usa o mapa Vulcão com 8 ondas")

	# 2. Desbloqueio e progressão sequencial
	check(mm.is_mode_unlocked("campanha") and mm.is_mode_unlocked("sobrevivencia") and mm.is_mode_unlocked("acampamento"), "Campanha, Sobrevivência e Acampamento começam desbloqueados")
	check(not mm.is_mode_unlocked("torre"), "Torre começa bloqueada")
	check(not mm.is_mode_unlocked("tita"), "Titã começa bloqueado")
	check(mm.is_phase_unlocked("campanha", 1), "Fase 1 da Campanha desbloqueada")
	check(not mm.is_phase_unlocked("campanha", 2), "Fase 2 da Campanha bloqueada no início")
	check(not mm.start_mode("campanha", 2, false).get("ok", true), "Não inicia fase bloqueada")
	save.save_data["energia"] = 100
	var started: Dictionary = mm.start_mode("campanha", 1, true)
	check(bool(started.get("ok", false)) and mm.in_run and mm.current_mode == "campanha", "Inicia Campanha fase 1 e consome energia")
	check(int(save.save_data.get("energia", 0)) == 95, "Campanha custa 5 de energia")
	var done: Dictionary = mm.complete_phase({"pocoes": 0, "hp_ratio": 0.8, "combo": 4, "mortes": 12})
	check(bool(done.get("ok", false)) and int(done.get("estrelas", 0)) == 3, "Concluir fase 1 sem poção e com vida alta rende 3 estrelas")
	check(int(done.get("fase_desbloqueada", 0)) == 2, "Concluir fase 1 desbloqueia fase 2")
	check(mm.is_phase_unlocked("campanha", 2), "Fase 2 fica jogável após a fase 1")
	check(bool(mm.get_phase_progress("campanha", 1).get("concluida", false)), "Progresso da fase 1 marca concluída")
	check(mm.is_mode_unlocked("torre"), "Concluir a Fase 1 da Campanha desbloqueia a Torre")
	var stars_low: int = mm.compute_stars({"pocoes": 2, "hp_ratio": 0.2, "combo": 1})
	check(stars_low == 1, "Sem poção extra e com vida baixa rende só 1 estrela")

	# Progressão da torre e espelho legado
	save.save_data["energia"] = 100
	check(bool(mm.start_mode("torre", 1, false).get("ok", false)), "Inicia Torre andar 1")
	var torre_done: Dictionary = mm.complete_phase({"pocoes": 1, "hp_ratio": 0.6, "mortes": 8})
	check(bool(torre_done.get("ok", false)) and mm.is_phase_unlocked("torre", 2), "Andar 1 da Torre desbloqueia o andar 2")
	check(int(save.save_data.get("torre", 0)) >= 1, "Progresso da Torre espelha o campo legado save.torre")

	# 3. Escala do infinito
	var s1: Dictionary = mm.endless_scale(1)
	var s5: Dictionary = mm.endless_scale(5)
	var s10: Dictionary = mm.endless_scale(10)
	var s27: Dictionary = mm.endless_scale(27)
	check(float(s1.get("hp_mult", 0.0)) < float(s5.get("hp_mult", 0.0)), "Infinito: HP da onda 5 maior que o da onda 1")
	check(float(s5.get("hp_mult", 0.0)) < float(s10.get("hp_mult", 0.0)), "Infinito: HP cresce da onda 5 para a 10")
	check(float(s10.get("dano_mult", 0.0)) > float(s1.get("dano_mult", 0.0)), "Infinito: dano cresce com a onda")
	check(int(s10.get("inimigos", 0)) >= int(s1.get("inimigos", 0)), "Infinito: quantidade de inimigos não diminui")
	check(int(s10.get("inimigos", 99)) <= 12, "Infinito: inimigos respeitam o teto de 12")
	check(bool(s5.get("chefe", false)) and not bool(s1.get("chefe", true)), "Infinito: chefe a cada 5 ondas")
	check(int(s27.get("ciclo", 1)) >= 2, "Infinito: ciclo 2+ a partir da onda 27")
	check(float(s27.get("ouro_mult", 0.0)) > float(s10.get("ouro_mult", 0.0)), "Infinito: recompensa escala no ciclo 2")
	var rew5: Dictionary = mm.endless_rewards(5)
	var rew10: Dictionary = mm.endless_rewards(10)
	check(bool(rew5.get("marco", false)) and int(rew5.get("ouro", 0)) > 0, "Marco da onda 5 concede ouro extra")
	check(int(rew10.get("materiais", {}).get("cristais", 0)) >= 1, "Onda 10 concede cristais")
	var ext: Dictionary = mm.endless_scale(5, "sobrevivencia_extrema")
	check(float(ext.get("hp_mult", 0.0)) > float(s5.get("hp_mult", 0.0)), "Sobrevivência Extrema escala acima da Sobrevivência")

	save.save_data["energia"] = 100
	var inf_start: Dictionary = mm.start_mode("infinito", 1, false)
	check(bool(inf_start.get("ok", false)) and mm.current_mode == "sobrevivencia", "start_mode(infinito) inicia Sobrevivência")
	mm.report_wave(8, {"mortes": 30})
	var inf_end: Dictionary = mm.finish_mode("derrota", {"mortes": 30, "onda": 8})
	check(int(inf_end.get("onda", 0)) == 8 and int(inf_end.get("melhor_onda", 0)) >= 8, "Fim do infinito registra onda 8 e recorde")
	check(mm.is_mode_unlocked("sobrevivencia_extrema") == false, "Extrema ainda bloqueada antes da onda 15")
	mm.start_mode("sobrevivencia", 1, false)
	mm.report_wave(15, {"mortes": 50})
	mm.finish_mode("encerrado", {"mortes": 50})
	check(mm.is_mode_unlocked("sobrevivencia_extrema"), "Onda 15 da Sobrevivência desbloqueia a Extrema")

	# 4. Ranking: inserção, ordenação, top N, desempate
	save.save_data["modos_ranking"]["arena"] = []
	var r1: Dictionary = mm.record_score("arena", {"pontuacao": 100, "onda": 2, "fase": 1, "mortes": 4, "estrelas": 0, "tempo": 40.0, "timestamp": "2026-01-01T10:00:00"})
	var r2: Dictionary = mm.record_score("arena", {"pontuacao": 250, "onda": 3, "fase": 2, "mortes": 6, "estrelas": 0, "tempo": 30.0, "timestamp": "2026-01-01T11:00:00"})
	var r3: Dictionary = mm.record_score("arena", {"pontuacao": 250, "onda": 3, "fase": 2, "mortes": 9, "estrelas": 0, "tempo": 50.0, "timestamp": "2026-01-01T12:00:00"})
	check(bool(r1.get("ok", false)) and bool(r2.get("ok", false)) and bool(r3.get("ok", false)), "Insere três pontuações na Arena")
	var rank: Array = mm.get_ranking("arena")
	check(rank.size() == 3, "Ranking da Arena guarda as 3 entradas")
	check(int(rank[0].get("mortes", 0)) == 9 and int(rank[1].get("mortes", 0)) == 6, "Desempate: mesma pontuação, mais mortes fica à frente")
	check(int(rank[2].get("pontuacao", 0)) == 100, "Menor pontuação fica por último")
	mm.record_score("arena", {"pontuacao": 250, "onda": 3, "fase": 2, "mortes": 9, "estrelas": 0, "tempo": 20.0, "timestamp": "2026-01-01T13:00:00"})
	rank = mm.get_ranking("arena")
	check(float(rank[0].get("tempo", 0.0)) == 20.0, "Desempate seguinte: menor tempo vence")
	for i in 12:
		mm.record_score("arena", {"pontuacao": 10 + i, "onda": 1, "fase": 1, "mortes": i, "estrelas": 0, "tempo": 10.0, "timestamp": "2026-02-%02dT00:00:00" % (i + 1)})
	rank = mm.get_ranking("arena")
	check(rank.size() == 10, "Ranking respeita top N = 10")
	check(int(rank[0].get("pontuacao", 0)) >= int(rank[9].get("pontuacao", 0)), "Top N permanece ordenado do maior para o menor")
	var top3: Array = mm.get_ranking("arena", 3)
	check(top3.size() == 3, "get_ranking aceita top N customizado")
	check(not bool(mm.record_score("campanha", {"pontuacao": 10}).get("ok", true)), "Campanha recusa inserção no ranking")

	# 5. Persistência roundtrip e save antigo
	var best_before: int = mm.get_best_score("arena")
	var fase2_before: bool = mm.is_phase_unlocked("campanha", 2)
	var rec_before: int = int(mm.get_record("sobrevivencia").get("melhor_onda", 0))
	save.store()
	save.load_save()
	mm.reload_from_save()
	check(mm.is_phase_unlocked("campanha", 2) == fase2_before, "Roundtrip preserva desbloqueio da fase 2")
	check(mm.get_best_score("arena") == best_before, "Roundtrip preserva melhor pontuação da Arena")
	check(mm.get_ranking("arena").size() == 10, "Roundtrip preserva top 10 da Arena")
	check(int(mm.get_record("sobrevivencia").get("melhor_onda", 0)) == rec_before, "Roundtrip preserva recorde de onda da Sobrevivência")
	check(int(save.save_data.get("versao", 0)) == 4, "Save continua na versão 4")

	# Save antigo sem chaves de modos
	var old := {
		"versao": 3,
		"classe": "ninja",
		"nivel": 6,
		"ouro": 400,
		"fases_desbloqueadas": [1, 2],
		"fases_progresso": {"1": {"estrelas": 2, "melhor_onda": 5, "concluida": true}},
		"endless_ranking": [{"onda": 11, "mortes": 22, "classe": "ninja", "nivel": 6}],
	}
	var f := FileAccess.open("user://refugio_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	save.load_save()
	mm.reload_from_save()
	check(int(save.save_data.get("versao", 0)) == 4, "Save antigo migra para v4")
	check(str(save.save_data.get("classe", "")) == "ninja", "Save antigo preserva classe")
	check(save.save_data.get("modos_progresso", null) is Dictionary, "Save antigo ganha modos_progresso sem quebrar")
	check(mm.is_phase_unlocked("campanha", 2), "Save antigo com fase 1 concluída libera fase 2 da Campanha")
	check(mm.is_mode_unlocked("torre"), "Save antigo com fase 1 concluída libera a Torre")
	check(int(mm.get_record("sobrevivencia").get("melhor_onda", 0)) >= 11, "Ranking infinito legado alimenta o recorde da Sobrevivência")

	# Acampamento configurável
	check(mm.set_camp_waves(12) == 12, "Acampamento aceita 12 ondas")
	check(mm.set_camp_waves(99) == 20, "Acampamento limita ao máximo de 20 ondas")
	check(mm.waves_for_phase("acampamento", 1) == 20, "Fase do Acampamento usa as ondas configuradas")

	save.save_data = backup
	save.store()
	print("RESULTADO MODOS V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)


func _reset_mode_save(save: Node, mm: Node) -> void:
	save.save_data["energia"] = 100
	save.save_data["nivel"] = 1
	save.save_data["torre"] = 0
	save.save_data["fases_desbloqueadas"] = [1]
	save.save_data["fases_progresso"] = {
		"1": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
		"2": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
		"3": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
		"4": {"estrelas": 0, "melhor_onda": 0, "concluida": false},
	}
	save.save_data["endless_ranking"] = []
	save.save_data["melhor_onda"] = 0
	save.save_data["modos_desbloqueados"] = []
	save.save_data["modos_progresso"] = {}
	save.save_data["modos_ranking"] = {}
	save.save_data["modos_recordes"] = {}
	save.save_data["acampamento_ondas"] = 5
	mm.in_run = false
	mm.current_mode = ""
	mm.reload_from_save()


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not (json.data is Dictionary):
		return {}
	return json.data
