extends Node
class_name TooltipManager
# Gera texto de tooltip para itens com todos os informativos

func gerar_tooltip(item: Dictionary) -> String:
	var linhas: Array[String] = []
	linhas.append(str(item.get("nome", "Item")))
	var raridade := str(item.get("raridade", "comum"))
	linhas.append("Raridade: %s" % raridade.capitalize())
	var forge := int(item.get("forge", 0))
	if forge > 0:
		linhas.append("+%d" % forge)
	var pd := int(item.get("pd", 0))
	if pd > 0:
		linhas.append("Pedra Encaixada: %d" % pd)
	var bencao := int(item.get("bencao", 0))
	if bencao > 0:
		linhas.append("Bênção: %d" % bencao)
	var polimento := int(item.get("polimento", 0))
	if polimento > 0:
		linhas.append("Polimento: %d" % polimento)
	var stats: Dictionary = item.get("stats", {})
	for k in stats:
		linhas.append("%s: %d" % [str(k).capitalize(), int(stats[k])])
	var gems: Array = item.get("gems", [])
	if not gems.is_empty():
		linhas.append("Gemas: %s" % ", ".join(gems))
	return "\n".join(linhas)
