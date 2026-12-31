extends RefCounted
# DiagnosticService — autodiagnóstico na inicialização e sob demanda em Configurações.
# Grava user://diagnostico.txt com status de autoloads, cenas, dados, assets 3D, save e último combate.

const _Skins := preload("res://scripts/visual/VisualCharacterSkins.gd")

const DIAG_PATH := "user://diagnostico.txt"

const EXPECTED_AUTOLOADS := [
	"FeedbackService", "VisualAutoBoot", "GameData", "SaveManager", "EconomyManager", "GameFlow",
	"ForgeSys", "EquipSys", "ItemEquip", "Rewards", "Starters", "InventorySys", "Shop",
	"Consumables", "Daily", "Audio", "Settings", "Talents", "Achievements",
	"Quests", "BossSpawner", "Difficulty", "Loot", "Combo", "Buffs",
	"MapEnhancer", "Progression", "DailyMissions", "EnemyVariety", "SkillSystem",
	"Skills", "EquipmentDrop", "SkillsComplete", "SaveComplete",
]

const CRITICAL_SCENES := [
	"res://scenes/MainMenu.tscn",
	"res://scenes/lobby/Lobby.tscn",
	"res://scenes/combat/Combat.tscn",
	"res://scenes/ui/StageSelect.tscn",
	"res://scenes/forge/Forge.tscn",
	"res://scenes/ui/Bag.tscn",
	"res://scenes/ui/Equipment.tscn",
	"res://scenes/ui/Shop.tscn",
	"res://scenes/ui/Talents.tscn",
	"res://scenes/ui/Daily.tscn",
	"res://scenes/ui/Achievements.tscn",
	"res://scenes/ui/CareerStats.tscn",
	"res://scenes/ui/Settings.tscn",
]

const CRITICAL_DATA := [
	"res://data/classes.json",
	"res://data/waves.json",
	"res://data/bosses.json",
	"res://data/items.json",
	"res://data/stages.json",
	"res://data/economia.json",
]

const OPTIONAL_MODELS := [
	"res://assets/kaykit/adventurers/Knight.glb",
	"res://assets/kaykit/adventurers/Mage.glb",
	"res://assets/kaykit/skeletons/Skeleton_Minion.glb",
	"res://assets/kaykit/skeletons/Skeleton_Warrior.glb",
]

const LEGACY_LEFTOVERS := [
	"res://scripts/systems/EnemyScaler.gd",
	"res://scripts/ui/HUDStatus.gd",
]

static var last_combat_info: Dictionary = {}


static func record_combat_start(stage: int, endless: bool, classe: String, player_ok: bool, note: String = "") -> void:
	last_combat_info = {
		"timestamp": Time.get_datetime_string_from_system(),
		"stage": stage,
		"endless": endless,
		"classe": classe,
		"player_ok": player_ok,
		"note": note,
	}


static func run_and_save(tree: SceneTree = null, extra_note: String = "") -> Dictionary:
	var t := tree if tree != null else (Engine.get_main_loop() as SceneTree)
	var issues: Array[String] = []
	var warnings: Array[String] = []
	var lines: Array[String] = []

	lines.append("=== ÚLTIMO REFÚGIO 3D — DIAGNÓSTICO DO SISTEMA (BETA R13) ===")
	lines.append("Data/Hora: %s" % Time.get_datetime_string_from_system())
	lines.append("Godot: %s | OS: %s | Display: %s" % [
		Engine.get_version_info().get("string", "?"),
		OS.get_name(),
		DisplayServer.get_name(),
	])
	lines.append("Áudio Driver: %s | Mix Rate: %.0f Hz" % [
		AudioServer.get_driver_name(),
		AudioServer.get_mix_rate(),
	])
	if not extra_note.is_empty():
		lines.append("Evento: %s" % extra_note)
	lines.append("")

	# 1. Autoloads
	var missing_auto: Array[String] = []
	if t != null and t.root != null:
		for an in EXPECTED_AUTOLOADS:
			if not t.root.has_node(an):
				missing_auto.append(an)
				issues.append("Autoload ausente: " + an)
	lines.append("[1] Autoloads: %d/%d OK%s" % [
		EXPECTED_AUTOLOADS.size() - missing_auto.size(),
		EXPECTED_AUTOLOADS.size(),
		("" if missing_auto.is_empty() else " | AUSENTES: " + ", ".join(missing_auto))
	])

	# 2. Cenas críticas
	var missing_scenes: Array[String] = []
	for sc in CRITICAL_SCENES:
		if not ResourceLoader.exists(sc) and not FileAccess.file_exists(sc):
			missing_scenes.append(sc)
			issues.append("Cena ausente: " + sc)
	lines.append("[2] Cenas críticas: %d/%d OK%s" % [
		CRITICAL_SCENES.size() - missing_scenes.size(),
		CRITICAL_SCENES.size(),
		("" if missing_scenes.is_empty() else " | AUSENTES: " + ", ".join(missing_scenes))
	])

	# 3. Dados JSON
	var missing_data: Array[String] = []
	for dp in CRITICAL_DATA:
		if not FileAccess.file_exists(dp):
			missing_data.append(dp)
			issues.append("Arquivo de dados ausente: " + dp)
	lines.append("[3] Dados JSON: %d/%d OK%s" % [
		CRITICAL_DATA.size() - missing_data.size(),
		CRITICAL_DATA.size(),
		("" if missing_data.is_empty() else " | AUSENTES: " + ", ".join(missing_data))
	])

	# 4. Assets 3D opcionais (KayKit v8)
	var imported_models := 0
	var fallback_models: Array[String] = []
	for mp in OPTIONAL_MODELS:
		if _Skins.can_load_glb(mp):
			imported_models += 1
		else:
			fallback_models.append(mp.get_file())
	if fallback_models.is_empty():
		lines.append("[4] Modelos 3D KayKit v8: %d/%d importados e prontos" % [imported_models, OPTIONAL_MODELS.size()])
	else:
		warnings.append("Modelos 3D usando fallback procedural: " + ", ".join(fallback_models))
		lines.append("[4] Modelos 3D KayKit v8: %d/%d importados (fallback procedural ativo para: %s)" % [
			imported_models, OPTIONAL_MODELS.size(), ", ".join(fallback_models)
		])

	# 5. Save
	if t != null and t.root != null and t.root.has_node("SaveManager"):
		var sm := t.root.get_node("SaveManager")
		var sd: Dictionary = sm.get("save_data") if sm.get("save_data") is Dictionary else {}
		var rec := bool(sm.get("recovered_from_backup"))
		var corr := bool(sm.get("corrupt_detected"))
		if corr:
			warnings.append("Save anterior corrompido detectado (recuperado com segurança)")
		lines.append("[5] Save: v%d | Classe=%s | Nv.%d | Ouro=%d | Disco=%s | BackupRestaurado=%s" % [
			int(sd.get("versao", 0)),
			str(sd.get("classe", "?")),
			int(sd.get("nivel", 1)),
			int(sd.get("ouro", 0)),
			str(bool(sm.get("loaded_from_disk"))),
			str(rec),
		])
	else:
		lines.append("[5] Save: SaveManager indisponível")

	# 6. Legados
	var found_legacy: Array[String] = []
	for lp in LEGACY_LEFTOVERS:
		if FileAccess.file_exists(lp):
			found_legacy.append(lp.get_file())
	if found_legacy.is_empty():
		lines.append("[6] Arquivos legados obsoletos: nenhum (pasta limpa)")
	else:
		lines.append("[6] Arquivos legados presentes (desacoplados/inofensivos): %s" % ", ".join(found_legacy))

	# 7. Último combate
	if not last_combat_info.is_empty():
		lines.append("[7] Último início de combate: %s | Fase=%d | Infinito=%s | Classe=%s | HeróiOK=%s %s" % [
			str(last_combat_info.get("timestamp", "")),
			int(last_combat_info.get("stage", 1)),
			str(bool(last_combat_info.get("endless", false))),
			str(last_combat_info.get("classe", "")),
			str(bool(last_combat_info.get("player_ok", false))),
			str(last_combat_info.get("note", "")),
		])
	else:
		lines.append("[7] Último início de combate: ainda não iniciado nesta sessão")

	lines.append("")
	var status_str := "TUDO OK" if issues.is_empty() and warnings.is_empty() else ("CRÍTICO (%d falhas)" % issues.size() if not issues.is_empty() else "OK COM AVISOS (%d)" % warnings.size())
	lines.append("RESULTADO GERAL: %s" % status_str)
	lines.append("Arquivo salvo em: %s" % ProjectSettings.globalize_path(DIAG_PATH))

	var full_text := "\n".join(lines) + "\n"
	var f := FileAccess.open(DIAG_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(full_text)
		f.close()

	return {
		"ok": issues.is_empty(),
		"status": status_str,
		"issues": issues,
		"warnings": warnings,
		"text": full_text,
		"path": ProjectSettings.globalize_path(DIAG_PATH),
	}
