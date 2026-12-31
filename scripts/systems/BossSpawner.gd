extends Node
const _KayKit := preload("res://scripts/visual/KayKitPainterlyApplier.gd")
# BossSpawner (autoload) — cria chefes progressivos usando data/bosses.json
# (nome + peso de vida/dano por chefe) e ganchos visuais v2.

const BOSS_ORDER := ["guarda_floresta", "rei_caverna", "senhor_ruinas", "imperador"]
const FALLBACK_NAMES := ["Guardião da Floresta", "Rei da Caverna", "Senhor das Ruínas", "Imperador Sombrio"]

var _boss_data: Dictionary = {}


func _ready() -> void:
	_load_bosses()


func _load_bosses() -> void:
	if not FileAccess.file_exists("res://data/bosses.json"):
		return
	var f := FileAccess.open("res://data/bosses.json", FileAccess.READ)
	if f == null:
		return
	var json := JSON.new()
	if json.parse(f.get_as_text()) == OK and json.data is Dictionary:
		_boss_data = json.data
	f.close()


func boss_info_for_wave(wave: int) -> Dictionary:
	var tier := clampi(int((wave - 1) / 5), 0, BOSS_ORDER.size() - 1)
	var key: String = BOSS_ORDER[tier]
	if _boss_data.has(key) and _boss_data[key] is Dictionary:
		return _boss_data[key]
	return {"nome": FALLBACK_NAMES[tier], "hp": 800, "dano": 25}


func boss_name_for_wave(wave: int) -> String:
	var info := boss_info_for_wave(wave)
	return str(info.get("nome", FALLBACK_NAMES[0]))


func spawn_boss(wave: int = -1) -> Node:
	var boss = CharacterBody3D.new()
	boss.set_script(load("res://scripts/systems/Enemy.gd"))
	boss.max_health = 500
	boss.health = 500
	boss.damage = 18
	var boss_wave := wave
	if boss_wave < 0:
		var waves := get_tree().get_nodes_in_group("wave_manager")
		boss_wave = int(waves[0].wave) if not waves.is_empty() and "wave" in waves[0] else 5
	if has_node("/root/Difficulty") and get_node("/root/Difficulty").has_method("apply_to_boss"):
		get_node("/root/Difficulty").apply_to_boss(boss, boss_wave)
	var info := boss_info_for_wave(boss_wave)
	# Ajuste proporcional suave a partir de data/bosses.json (mantendo equilíbrio jogável)
	var json_hp_weight := clampf(float(info.get("hp", 800)) / 800.0, 1.0, 1.45)
	var json_dmg_weight := clampf(float(info.get("dano", 25)) / 25.0, 1.0, 1.30)
	boss.max_health = roundf(float(boss.max_health) * lerpf(1.0, json_hp_weight, 0.35))
	boss.health = boss.max_health
	boss.damage = roundf(float(boss.damage) * lerpf(1.0, json_dmg_weight, 0.25))
	var flow_s := get_node_or_null("/root/GameFlow")
	if flow_s and not flow_s.endless_mode and flow_s.has_method("current_stage"):
		var stage_mult := 1.0 + 0.07 * float(clampi(int(flow_s.current_stage()), 1, 4) - 1)
		boss.max_health = maxf(1.0, roundf(float(boss.max_health) * stage_mult))
		boss.health = boss.max_health
		boss.damage = maxf(1.0, roundf(float(boss.damage) * stage_mult))
	boss.set_meta("wave", boss_wave)
	boss.set_meta("is_boss", true)
	boss.is_boss = true
	boss.boss_name = str(info.get("nome", boss_name_for_wave(boss_wave)))
	boss.boss_tier = maxi(1, int(boss_wave / 5))
	boss.speed = 1.8 if boss.boss_tier < 4 else 2.05
	boss.scale = Vector3(1.8, 1.8, 1.8) if boss.boss_tier < 4 else Vector3(2.0, 2.0, 2.0)
	boss.position = Vector3(0, 0.5, -8)
	if has_node("/root/Audio"):
		get_node("/root/Audio").play_sfx("boss")
	var opcoes_visuais := {"rim_color": Color(0.95, 0.25, 0.35), "rim_strength": 0.75}
	if boss.boss_tier >= 4:
		opcoes_visuais = {"rim_color": Color(0.68, 0.22, 0.98), "rim_strength": 0.90}
	boss.set_meta("painterly_options", opcoes_visuais)
	boss.tree_entered.connect(func(): _KayKit.apply_to_node(boss, opcoes_visuais), CONNECT_ONE_SHOT)
	get_tree().current_scene.add_child(boss)
	return boss
