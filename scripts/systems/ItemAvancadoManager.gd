extends Node
class_name ItemAvancadoManager
# Sistemas avançados de item (v99)
# Pedra Encaixada, Bênção, Polimento, Refino Espiritual, Fragmentos, Fusão de Gemas

signal pedra_encaixada_aplicada(item: Dictionary, nivel: int, sucesso: bool)
signal bencao_aplicada(item: Dictionary, nivel: int)
signal polimento_aplicado(item: Dictionary, nivel: int)
signal refino_espiritual_aplicado(item: Dictionary, atributo: String, nivel: int)
signal gemas_fundidas(grau_origem: String, grau_destino: String, quantidade: int)

const DATA_PATH := "res://data/itens_avancados.json"

var regras: Dictionary = {}

func _ready() -> void:
	_carregar_regras()

func _carregar_regras() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("ItemAvancado: %s ausente" % DATA_PATH)
		return
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		return
	var json := JSON.new()
	if json.parse(f.get_as_text()) == OK and json.data is Dictionary:
		regras = json.data
	f.close()

func aplicar_pedra_encaixada(item: Dictionary) -> Dictionary:
	var nivel_atual := int(item.get("pd", 0))
	var max_nivel := int(regras.get("pedra_encaixada", {}).get("max_nivel", 5))
	if nivel_atual >= max_nivel:
		return {"success": false, "msg": "Pedra encaixada no máximo"}
	# TODO: consumir recursos e aplicar chance
	item["pd"] = nivel_atual + 1
	pedra_encaixada_aplicada.emit(item, int(item["pd"]), true)
	return {"success": true, "msg": "Pedra encaixada +1", "item": item}

func aplicar_bencao(item: Dictionary) -> Dictionary:
	var nivel := int(item.get("bencao", 0))
	var max_nivel := int(regras.get("bencao", {}).get("max_nivel", 4))
	if nivel >= max_nivel:
		return {"success": false, "msg": "Bênção no máximo"}
	item["bencao"] = nivel + 1
	bencao_aplicada.emit(item, int(item["bencao"]))
	return {"success": true, "msg": "Bênção +1", "item": item}

func aplicar_polimento(item: Dictionary) -> Dictionary:
	var nivel := int(item.get("polimento", 0))
	var max_nivel := int(regras.get("polimento", {}).get("max_nivel", 5))
	if nivel >= max_nivel:
		return {"success": false, "msg": "Polimento no máximo"}
	item["polimento"] = nivel + 1
	polimento_aplicado.emit(item, int(item["polimento"]))
	return {"success": true, "msg": "Polimento +1", "item": item}

func aplicar_refino_espiritual(item: Dictionary, atributo: String) -> Dictionary:
	if not regras.get("refino_espiritual", {}).get("atributos", []).has(atributo):
		return {"success": false, "msg": "Atributo inválido"}
	var chave := "esp_" + atributo
	var nivel := int(item.get(chave, 0))
	var max_nivel := int(regras.get("refino_espiritual", {}).get("max_por_atributo", 20))
	if nivel >= max_nivel:
		return {"success": false, "msg": "Refino espiritual máximo"}
	item[chave] = nivel + 1
	refino_espiritual_aplicado.emit(item, atributo, int(item[chave]))
	return {"success": true, "msg": "%s espiritual +1" % atributo.capitalize(), "item": item}
