extends RefCounted
class_name ClasseMonge
# Lógica da classe Monge do mapa v99, seções 1.1 e 1.2.
# HabilidadesManager.gd fica reservado ao PR de boot; este módulo lê o mesmo catálogo.

const CLASSES_PATH := "res://data/classes.json"
const HAB_PATH := "res://data/habilidades.json"

const ID := "monk"
const ALIASES := ["monk", "monge"]


static func eh_monge(classe: String) -> bool:
	return classe.strip_edges().to_lower() in ALIASES


static func ficha() -> Dictionary:
	var data := _json(CLASSES_PATH)
	var row: Variant = data.get(ID, {})
	return row if row is Dictionary else {}


static func habilidades() -> Dictionary:
	var data := _json(HAB_PATH)
	var pack: Variant = data.get("classes", {}).get(ID, {})
	if pack is Dictionary:
		return (pack as Dictionary).get("skills", {})
	return {}


static func kit_inicial() -> Array:
	# Ao escolher a classe: arma, capacete, armadura, botas e o EXTRAKIT, todos +0.
	return [
		{"id": "arma-monk-0", "nome": "Bastão", "slot": "arma", "classe": "monk", "r": 0, "forge": 0, "plus": 0},
		{"id": "capacete-x-0", "nome": "Capacete", "slot": "capacete", "classe": "x", "r": 0, "forge": 0, "plus": 0},
		{"id": "armadura-x-0", "nome": "Armadura", "slot": "armadura", "classe": "x", "r": 0, "forge": 0, "plus": 0},
		{"id": "botas-x-0", "nome": "Botas", "slot": "botas", "classe": "x", "r": 0, "forge": 0, "plus": 0},
		{"id": "pulseira-x-0", "nome": "Pulseira", "slot": "pulseira", "classe": "x", "r": 0, "forge": 0, "plus": 0},
	]


static func fraqueza_do_chefe(indice: int) -> bool:
	# FRAQUEZA = [trojan, archer, taoist, ninja, warrior, monk]
	return posmod(indice, 6) == 5


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
