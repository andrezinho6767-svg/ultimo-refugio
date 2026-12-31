extends Node
class_name EvolucaoManager
# Evolução de raridade: Divino → Celestial → Ancestral → Primordial

signal evolucao_sucesso(item: Dictionary, nova_raridade: String)

const CAMINHO := ["divino", "celestial", "ancestral", "primordial"]

func pode_evoluir(item: Dictionary) -> bool:
	var rar := str(item.get("raridade", ""))
	return CAMINHO.has(rar) and rar != "primordial"

func proxima_raridade(atual: String) -> String:
	var idx := CAMINHO.find(atual)
	if idx < 0 or idx >= CAMINHO.size() - 1:
		return ""
	return CAMINHO[idx + 1]

func evoluir(item: Dictionary) -> Dictionary:
	if not pode_evoluir(item):
		return {"success": false, "msg": "Item não pode evoluir"}
	var atual := str(item.get("raridade", ""))
	var proxima := proxima_raridade(atual)
	# TODO: consumir essência via EconomiaManager
	item["raridade"] = proxima
	evolucao_sucesso.emit(item, proxima)
	return {"success": true, "msg": "Evoluído para %s" % proxima.capitalize(), "item": item}
