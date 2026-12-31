extends Node

var classes: Dictionary = {}
var slots: Dictionary = {}
var materials: Dictionary = {}
var gems: Dictionary = {}
var items: Dictionary = {}
var consumables: Dictionary = {}
var modes: Dictionary = {}
var economia: Dictionary = {}

func _ready() -> void:
	classes = load_json("res://data/classes.json")
	slots = load_json("res://data/slots.json")
	materials = load_json("res://data/materials.json")
	gems = load_json("res://data/gems.json")
	items = load_json("res://data/items.json")
	consumables = load_json("res://data/consumables.json")
	modes = load_json("res://data/modes.json")
	economia = load_json("res://data/economia.json")

func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Arquivo não encontrado: " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Não foi possível abrir: " + path)
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("JSON inválido ou formato inesperado: " + path)
		return {}
	return json.data
