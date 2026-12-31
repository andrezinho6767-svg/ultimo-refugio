extends Node
# Settings (autoload) — volumes (Master, SFX, Music), qualidade gráfica e tela cheia.
# Persiste em save_data["config"] e aplica ao iniciar.

signal settings_changed

const QUALITY_NAMES := ["Baixo", "Médio", "Alto", "Ultra"]

var master: float = 1.0
var sfx: float = 0.9
var music: float = 0.7
var fullscreen: bool = false
var graphics_quality: int = 2  # 0=LOW, 1=MEDIUM, 2=HIGH, 3=ULTRA
var screen_shake: float = 1.0  # 0.0..1.0
var reduce_motion: bool = false


func _ready() -> void:
	load_from_save()
	call_deferred("apply")


func load_from_save() -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	var cfg = s.save_data.get("config", {})
	if cfg is Dictionary:
		master = clampf(float(cfg.get("master", 1.0)), 0.0, 1.0)
		sfx = clampf(float(cfg.get("sfx", 0.9)), 0.0, 1.0)
		music = clampf(float(cfg.get("music", 0.7)), 0.0, 1.0)
		fullscreen = bool(cfg.get("fullscreen", false))
		graphics_quality = clampi(int(cfg.get("graphics_quality", 2)), 0, 3)
		screen_shake = clampf(float(cfg.get("screen_shake", 1.0)), 0.0, 1.0)
		reduce_motion = bool(cfg.get("reduce_motion", false))


func save_to_disk() -> void:
	var s := get_node_or_null("/root/SaveManager")
	if s == null:
		return
	s.save_data["config"] = {
		"master": master,
		"sfx": sfx,
		"music": music,
		"fullscreen": fullscreen,
		"graphics_quality": graphics_quality,
		"screen_shake": screen_shake,
		"reduce_motion": reduce_motion,
	}
	s.store()


func _set_bus_linear(bus_name: String, value: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	if value <= 0.001:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(value))


func apply() -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio and audio.has_method("ensure_buses"):
		audio.ensure_buses()
	_set_bus_linear("Master", master)
	_set_bus_linear("SFX", sfx)
	_set_bus_linear("Music", music)
	if DisplayServer.get_name() != "headless":
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var vab := get_node_or_null("/root/VisualAutoBoot")
	if vab and vab.has_method("set_quality"):
		vab.set_quality(graphics_quality)
	save_to_disk()
	settings_changed.emit()
