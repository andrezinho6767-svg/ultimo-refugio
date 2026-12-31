extends Node
# GameFlow (autoload) — navegação, sessão de combate, progressão de fases e missões de fase.

signal combat_started
signal combat_finished(result: String, stats: Dictionary)
signal enemy_killed(total: int)
signal phase_missions_changed
signal stage_unlocked(stage: int)

const MENU := "res://scenes/MainMenu.tscn"
const LOBBY := "res://scenes/lobby/Lobby.tscn"
const WAVES_PER_STAGE := 5
const STAGE_NAMES := {
	1: "Fase 1 — Floresta",
	2: "Fase 2 — Caverna",
	3: "Fase 3 — Ruínas",
	4: "Fase 4 — Cidadela Sombria",
}

# Catálogo das missões de fase (3 por fase).
const PHASE_MISSIONS_DEF := {
	1: [
		{"id": "f1_chefe", "tipo": "chefe", "texto": "Derrote o chefe da Fase 1", "alvo": 1, "ouro": 120, "mat": "pedra", "mat_qtd": 2},
		{"id": "f1_skill_kills", "tipo": "skill_kills", "texto": "5 abates com habilidade (Fase 1)", "alvo": 5, "ouro": 100, "mat": "", "mat_qtd": 0},
		{"id": "f1_sem_pocao", "tipo": "sem_pocao", "texto": "Conclua a Fase 1 sem usar poções", "alvo": 1, "ouro": 150, "mat": "frag", "mat_qtd": 2},
	],
	2: [
		{"id": "f2_chefe", "tipo": "chefe", "texto": "Derrote o chefe da Fase 2", "alvo": 1, "ouro": 200, "mat": "pedra", "mat_qtd": 3},
		{"id": "f2_combo", "tipo": "combo", "texto": "Alcance combo x10 na Fase 2", "alvo": 10, "ouro": 160, "mat": "frag", "mat_qtd": 2},
		{"id": "f2_sem_pocao", "tipo": "sem_pocao", "texto": "Conclua a Fase 2 sem usar poções", "alvo": 1, "ouro": 240, "mat": "perola", "mat_qtd": 1},
	],
	3: [
		{"id": "f3_chefe", "tipo": "chefe", "texto": "Derrote o chefe da Fase 3", "alvo": 1, "ouro": 350, "mat": "selo", "mat_qtd": 1},
		{"id": "f3_kills", "tipo": "kills", "texto": "Derrote 20 inimigos na Fase 3", "alvo": 20, "ouro": 240, "mat": "perola", "mat_qtd": 1},
		{"id": "f3_sem_pocao", "tipo": "sem_pocao", "texto": "Conclua a Fase 3 sem usar poções", "alvo": 1, "ouro": 400, "mat": "essencia", "mat_qtd": 1},
	],
	4: [
		{"id": "f4_chefe", "tipo": "chefe", "texto": "Derrote o Imperador Sombrio (Fase 4)", "alvo": 1, "ouro": 600, "mat": "essencia", "mat_qtd": 2},
		{"id": "f4_kills", "tipo": "kills", "texto": "Derrote 30 inimigos na Fase 4", "alvo": 30, "ouro": 350, "mat": "selo", "mat_qtd": 2},
		{"id": "f4_sem_pocao", "tipo": "sem_pocao", "texto": "Conclua a Fase 4 sem usar poções", "alvo": 1, "ouro": 750, "mat": "essencia", "mat_qtd": 3},
	],
}

var daily_return_scene: String = MENU
## Compatível com ModeSelectUI, que grava o modo escolhido antes do combate.
var current_mode: String = "campanha"

var in_combat: bool = false
var endless_mode: bool = false
var kills: int = 0
var skill_kills: int = 0
var bosses_killed: int = 0
var elites_killed: int = 0
var potions_used: int = 0
var max_combo_run: int = 0
var gold_start: int = 0
var wave_reached: int = 1
var waves_cleared: int = 0
var potions_gained: int = 0
var victory_wave: int = WAVES_PER_STAGE
var last_result: Dictionary = {}
var _fade_rect: ColorRect = null
var _last_faded_scene: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_fader()
	call_deferred("_connect_aux")


func _setup_fader() -> void:
	var cl := CanvasLayer.new()
	cl.name = "SceneFader"
	cl.layer = 100
	add_child(cl)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.03, 0.03, 0.05, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_fade_rect)


const SUBMENU_SCENES := [
	"res://scenes/ui/StageSelect.tscn",
	"res://scenes/ui/Shop.tscn",
	"res://scenes/forge/Forge.tscn",
	"res://scenes/ui/Bag.tscn",
	"res://scenes/ui/Equipment.tscn",
	"res://scenes/ui/Daily.tscn",
	"res://scenes/ui/Achievements.tscn",
	"res://scenes/ui/Talents.tscn",
	"res://scenes/ui/Settings.tscn",
	"res://scenes/ui/CareerStats.tscn",
]


func _process(_delta: float) -> void:
	if _fade_rect == null or get_tree() == null:
		return
	var cs := get_tree().current_scene
	if cs != null and cs != _last_faded_scene:
		_last_faded_scene = cs
		_fade_rect.color.a = 0.55
		var tw := create_tween()
		tw.tween_property(_fade_rect, "color:a", 0.0, 0.16)
		call_deferred("_focus_primary_button", cs)


func _focus_primary_button(scene: Node) -> void:
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	if scene.scene_file_path == "res://scenes/combat/Combat.tscn":
		return
	for n in scene.find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.visible and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()
			return


func _unhandled_input(event: InputEvent) -> void:
	if get_tree() == null or get_tree().current_scene == null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		var sp := get_tree().current_scene.scene_file_path
		if sp in SUBMENU_SCENES:
			var cur := get_tree().current_scene
			if cur != null:
				var diag_ov := cur.find_child("DiagnosticoOverlay", true, false) as Control
				if diag_ov != null and diag_ov.visible:
					diag_ov.visible = false
					get_viewport().set_input_as_handled()
					return
			get_viewport().set_input_as_handled()
			go_to_scene(daily_back_target(), false)
		elif sp == LOBBY:
			get_viewport().set_input_as_handled()
			go_to_scene(MENU, false)


func _connect_aux() -> void:
	var cons := get_node_or_null("/root/Consumables")
	if cons and cons.has_signal("potion_used") and not cons.potion_used.is_connected(_on_potion_used):
		cons.potion_used.connect(_on_potion_used)
	var combo := get_node_or_null("/root/Combo")
	if combo and combo.has_signal("combo_changed") and not combo.combo_changed.is_connected(_on_combo_changed):
		combo.combo_changed.connect(_on_combo_changed)


func _on_potion_used(_kind: String, _amount: float) -> void:
	if in_combat:
		potions_used += 1


func _on_combo_changed(count: int, _mult: float) -> void:
	if in_combat and count > max_combo_run:
		max_combo_run = count
		var s := get_node_or_null("/root/SaveManager")
		if s and s.has_method("set_max_stat"):
			s.set_max_stat("max_combo", count)
		_advance_phase_mission(current_stage(), "combo", count, true)
		var ach := get_node_or_null("/root/Achievements")
		if ach and ach.has_method("check_all"):
			ach.check_all()


# ---------------------------------------------------------------- navegação

func open_daily_from(scene_path: String) -> void:
	daily_return_scene = scene_path


func daily_back_target() -> String:
	if daily_return_scene == LOBBY:
		return LOBBY
	return MENU


# ---------------------------------------------------------------- fases

func current_stage() -> int:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return 1
	var f := int(s.save_data.get("fase", 1))
	return clampi(f, 1, 4)


func stage_name(stage: int) -> String:
	if endless_mode:
		return "Modo Infinito"
	return str(STAGE_NAMES.get(stage, "Fase %d" % stage))


func is_endless_unlocked() -> bool:
	return true


func start_endless() -> void:
	endless_mode = true


func start_stage(stage: int) -> void:
	endless_mode = false
	var s := get_node_or_null("/root/SaveManager")
	if s:
		s.save_data["fase"] = clampi(stage, 1, 4)
		s.store()


func get_endless_ranking() -> Array:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return []
	var r = s.save_data.get("endless_ranking", [])
	return r if r is Array else []


func record_endless_run(wave: int, total_kills: int) -> Array:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return []
	var ranking: Array = get_endless_ranking().duplicate(true)
	ranking.append({
		"onda": maxi(1, wave),
		"mortes": maxi(0, total_kills),
		"classe": str(s.save_data.get("classe", "Guerreiro")),
		"nivel": int(s.save_data.get("nivel", 1)),
		"afixos": maxi(0, int(wave / 3)),
	})
	ranking.sort_custom(func(a, b):
		var wa := int(a.get("onda", 0))
		var wb := int(b.get("onda", 0))
		if wa != wb:
			return wa > wb
		return int(a.get("mortes", 0)) > int(b.get("mortes", 0)))
	if ranking.size() > 10:
		ranking = ranking.slice(0, 10)
	s.save_data["endless_ranking"] = ranking
	s.store()
	return ranking


func is_stage_unlocked(stage: int) -> bool:
	if stage <= 1:
		return true
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return stage == 1
	var lst = s.save_data.get("fases_desbloqueadas", [1])
	if lst is Array:
		for v in lst:
			if int(v) == stage:
				return true
	return false


func select_stage(stage: int) -> bool:
	if not is_stage_unlocked(stage):
		return false
	var s := get_node_or_null("/root/SaveManager")
	if s:
		s.save_data["fase"] = clampi(stage, 1, 4)
		s.store()
	return true


func unlock_stage(stage: int) -> bool:
	if stage < 1 or stage > 4 or is_stage_unlocked(stage):
		return false
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return false
	var lst: Array = s.save_data.get("fases_desbloqueadas", [1])
	lst.append(stage)
	lst.sort()
	s.save_data["fases_desbloqueadas"] = lst
	s.store()
	stage_unlocked.emit(stage)
	return true


func get_stage_progress(stage: int) -> Dictionary:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return {"estrelas": 0, "melhor_onda": 0, "concluida": false}
	var fp = s.save_data.get("fases_progresso", {})
	var key := str(stage)
	if fp is Dictionary and fp.has(key) and fp[key] is Dictionary:
		return fp[key]
	return {"estrelas": 0, "melhor_onda": 0, "concluida": false}


# ---------------------------------------------------------------- missões de fase

func get_phase_missions(stage: int) -> Array:
	var defs: Array = PHASE_MISSIONS_DEF.get(stage, [])
	var s := get_node_or_null("/root/SaveManager")
	var saved_all: Dictionary = s.save_data.get("missoes_fase", {}) if s and s.save_data.get("missoes_fase", null) is Dictionary else {}
	var out: Array = []
	for d in defs:
		var m: Dictionary = d.duplicate(true)
		var st = saved_all.get(m.id, {})
		m["progresso"] = int(st.get("progresso", 0)) if st is Dictionary else 0
		m["concluida"] = bool(st.get("concluida", false)) if st is Dictionary else false
		m["coletada"] = bool(st.get("coletada", false)) if st is Dictionary else false
		out.append(m)
	return out


func _advance_phase_mission(stage: int, tipo: String, amount: int, absolute: bool = false) -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	if not (s.save_data.get("missoes_fase", null) is Dictionary):
		s.save_data["missoes_fase"] = {}
	var saved_all: Dictionary = s.save_data["missoes_fase"]
	var changed := false
	for d in PHASE_MISSIONS_DEF.get(stage, []):
		if d.tipo != tipo:
			continue
		var id: String = d.id
		var st: Dictionary = saved_all.get(id, {"progresso": 0, "concluida": false, "coletada": false})
		if st.get("concluida", false):
			continue
		var next_p: int = maxi(int(st.get("progresso", 0)), amount) if absolute else int(st.get("progresso", 0)) + amount
		next_p = mini(next_p, int(d.alvo))
		if next_p != int(st.get("progresso", 0)):
			st["progresso"] = next_p
			if next_p >= int(d.alvo):
				st["concluida"] = true
			saved_all[id] = st
			changed = true
	if changed:
		s.store()
		phase_missions_changed.emit()


func claim_phase_mission(stage: int, index: int) -> String:
	var defs: Array = PHASE_MISSIONS_DEF.get(stage, [])
	if index < 0 or index >= defs.size():
		return "Missão inválida"
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return "Sem save"
	var d: Dictionary = defs[index]
	var saved_all: Dictionary = s.save_data.get("missoes_fase", {})
	var st: Dictionary = saved_all.get(d.id, {"progresso": 0, "concluida": false, "coletada": false})
	if not bool(st.get("concluida", false)):
		return "Missão ainda não concluída"
	if bool(st.get("coletada", false)):
		return "Recompensa já coletada"
	st["coletada"] = true
	saved_all[d.id] = st
	s.save_data["missoes_fase"] = saved_all
	var gold := int(d.get("ouro", 0))
	s.save_data["ouro"] = int(s.save_data.get("ouro", 0)) + gold
	var extra := ""
	var mat_id := str(d.get("mat", ""))
	var mat_qtd := int(d.get("mat_qtd", 0))
	if mat_id != "" and mat_qtd > 0:
		if not (s.save_data.get("mat", null) is Dictionary):
			s.save_data["mat"] = {}
		s.save_data["mat"][mat_id] = int(s.save_data["mat"].get(mat_id, 0)) + mat_qtd
		extra = " +%d %s" % [mat_qtd, mat_id]
	s.store()
	phase_missions_changed.emit()
	return "Coletada: +%d ouro%s" % [gold, extra]


# ---------------------------------------------------------------- sessão de combate

func begin_combat() -> void:
	in_combat = true
	kills = 0
	skill_kills = 0
	bosses_killed = 0
	elites_killed = 0
	potions_used = 0
	max_combo_run = 0
	waves_cleared = 0
	wave_reached = 1
	potions_gained = 0
	gold_start = _gold()
	victory_wave = current_stage() * WAVES_PER_STAGE
	combat_started.emit()


func report_kill(is_boss: bool = false, by_skill: bool = false, is_elite: bool = false) -> void:
	if not in_combat:
		return
	kills += 1
	if is_elite:
		elites_killed += 1
	var stage := current_stage()
	var s := get_node_or_null("/root/SaveManager")
	if s and s.has_method("add_stat"):
		s.add_stat("kills_total", 1)
	_advance_phase_mission(stage, "kills", 1)
	if by_skill:
		skill_kills += 1
		if s and s.has_method("add_stat"):
			s.add_stat("skill_kills", 1)
		_advance_phase_mission(stage, "skill_kills", 1)
	if is_boss:
		bosses_killed += 1
		if s and s.has_method("add_stat"):
			s.add_stat("bosses_total", 1)
		_advance_phase_mission(stage, "chefe", 1)
	enemy_killed.emit(kills)
	var ach := get_node_or_null("/root/Achievements")
	if ach and ach.has_method("check_all"):
		ach.check_all()


func report_dodge() -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s and s.has_method("add_stat"):
		s.add_stat("esquivas_total", 1)


func report_wave_reached(wave: int) -> void:
	wave_reached = maxi(wave_reached, wave)


func report_wave_cleared(wave: int) -> void:
	waves_cleared = maxi(waves_cleared, wave)
	report_wave_reached(wave)
	var s := get_node_or_null("/root/SaveManager")
	if s and s.has_method("add_stat"):
		s.add_stat("ondas_total", 1)


func report_potion() -> void:
	potions_gained += 1


func gold_earned() -> int:
	return _gold() - gold_start


func best_wave() -> int:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return 0
	return int(s.save_data.get("melhor_onda", 0))


## Encerra a sessão e devolve o resumo. result: "vitoria" | "derrota" | "encerrado".
func finish_combat(result: String) -> Dictionary:
	var stage := current_stage()
	var reached := wave_reached
	var waves := get_tree().get_nodes_in_group("wave_manager")
	if not waves.is_empty() and "wave" in waves[0]:
		reached = maxi(reached, int(waves[0].wave))
	var s := get_node_or_null("/root/SaveManager")
	var new_record := false
	var stars_earned := 0
	var unlocked_next := 0
	if s != null:
		if reached > int(s.save_data.get("melhor_onda", 0)):
			s.save_data["melhor_onda"] = reached
			new_record = true
		var fp: Dictionary = s.save_data.get("fases_progresso", {})
		var key := str(stage)
		var st_prog: Dictionary = fp.get(key, {"estrelas": 0, "melhor_onda": 0, "concluida": false})
		st_prog["melhor_onda"] = maxi(int(st_prog.get("melhor_onda", 0)), reached)
		if result == "vitoria":
			st_prog["concluida"] = true
			stars_earned = 1
			if potions_used == 0:
				stars_earned += 1
				_advance_phase_mission(stage, "sem_pocao", 1)
			var hp_ratio := _player_hp_ratio()
			if hp_ratio >= 0.5 or max_combo_run >= 10:
				stars_earned += 1
			st_prog["estrelas"] = maxi(int(st_prog.get("estrelas", 0)), stars_earned)
			if stage < 4 and not endless_mode and unlock_stage(stage + 1):
				unlocked_next = stage + 1
		fp[key] = st_prog
		s.save_data["fases_progresso"] = fp
		if endless_mode:
			record_endless_run(reached, kills)
		s.store()
	var ach := get_node_or_null("/root/Achievements")
	if ach and ach.has_method("check_all"):
		ach.check_all()
	last_result = {
		"resultado": result,
		"onda": reached,
		"ondas_concluidas": waves_cleared,
		"mortes": kills,
		"abates_habilidade": skill_kills,
		"chefes": bosses_killed,
		"elites": elites_killed,
		"ouro": gold_earned(),
		"pocoes": potions_gained,
		"pocoes_usadas": potions_used,
		"max_combo": max_combo_run,
		"estrelas": stars_earned,
		"fase_desbloqueada": unlocked_next,
		"melhor_onda": best_wave(),
		"novo_recorde": new_record,
		"fase": stage,
		"infinito": endless_mode,
	}
	in_combat = false
	combat_finished.emit(result, last_result)
	return last_result


func _player_hp_ratio() -> float:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return 0.0
	var p = players[0]
	if "health" in p and "max_health" in p and float(p.max_health) > 0.0:
		return float(p.health) / float(p.max_health)
	return 0.0


func _gold() -> int:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return 0
	return int(s.save_data.get("ouro", 0))


var _scene_switching: bool = false
var _loading_layer: CanvasLayer = null


func go_to_scene(path: String, show_loading: bool = false) -> Error:
	if _scene_switching:
		return ERR_BUSY
	var tree := get_tree()
	if tree == null:
		return ERR_UNAVAILABLE
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		push_warning("GameFlow: cena não encontrada: " + path)
		if path != MENU and ResourceLoader.exists(MENU):
			return tree.change_scene_to_file(MENU)
		return ERR_FILE_NOT_FOUND
	_scene_switching = true
	tree.paused = false
	if show_loading and DisplayServer.get_name() != "headless":
		_show_loading_overlay("Carregando Combate..." if "Combat" in path else "Carregando...")
		call_deferred("_threaded_switch", path)
		return OK
	var err := tree.change_scene_to_file(path)
	call_deferred("_clear_scene_switch")
	return err


func _threaded_switch(path: String) -> void:
	var tree := get_tree()
	if tree == null:
		_hide_loading_overlay()
		_scene_switching = false
		return
	var req_err := ResourceLoader.load_threaded_request(path)
	if req_err != OK:
		tree.change_scene_to_file(path)
		_hide_loading_overlay()
		_scene_switching = false
		return
	var guard := 0
	while guard < 180:
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var packed := ResourceLoader.load_threaded_get(path) as PackedScene
			if packed != null:
				tree.change_scene_to_packed(packed)
			else:
				tree.change_scene_to_file(path)
			break
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			tree.change_scene_to_file(path)
			break
		guard += 1
		await tree.process_frame
	if guard >= 180:
		tree.change_scene_to_file(path)
	await tree.process_frame
	_hide_loading_overlay()
	_scene_switching = false


func _clear_scene_switch() -> void:
	_scene_switching = false


func _show_loading_overlay(msg: String) -> void:
	if _loading_layer != null and is_instance_valid(_loading_layer):
		return
	_loading_layer = CanvasLayer.new()
	_loading_layer.name = "LoadingOverlay"
	_loading_layer.layer = 100
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(bg)
	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
	_loading_layer.add_child(lbl)
	add_child(_loading_layer)


func _hide_loading_overlay() -> void:
	if _loading_layer != null and is_instance_valid(_loading_layer):
		_loading_layer.queue_free()
		_loading_layer = null
