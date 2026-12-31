extends RefCounted
## Preferências visuais locais: idioma e escala de fonte.
## Grava em user://visual_prefs.cfg. Não altera scripts/systems nem o save.

const PATH := "user://visual_prefs.cfg"
const LANGS := ["pt", "en"]
const SCALE_MIN := 0.85
const SCALE_MAX := 1.30

static var language: String = "pt"
static var font_scale: float = 1.0
static var _loaded: bool = false
static var _applied_size: int = -1


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	language = str(cfg.get_value("ui", "language", "pt"))
	if language not in LANGS:
		language = "pt"
	font_scale = clampf(float(cfg.get_value("ui", "font_scale", 1.0)), SCALE_MIN, SCALE_MAX)


static func save() -> void:
	ensure_loaded()
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "language", language)
	cfg.set_value("ui", "font_scale", font_scale)
	cfg.save(PATH)


static func set_language(code: String) -> void:
	ensure_loaded()
	language = code if code in LANGS else "pt"
	save()
	TranslationServer.set_locale("en" if language == "en" else "pt_BR")


static func set_font_scale(value: float) -> void:
	ensure_loaded()
	font_scale = clampf(value, SCALE_MIN, SCALE_MAX)
	save()
	apply_font_scale()


static func apply_font_scale() -> void:
	ensure_loaded()
	var size := int(round(16.0 * font_scale))
	if size == _applied_size:
		return
	_applied_size = size
	ThemeDB.fallback_font_size = size


static func t(pt: String, en: String) -> String:
	ensure_loaded()
	return en if language == "en" else pt
