extends Node
class_name EconomiaManager
# Sistema de economia (ouro, cristais, jade, pb, pontos espirituais, materiais)

signal moeda_alterada(tipo: String, valor: int)
signal material_alterado(tipo: String, valor: int)

func _save() -> Node:
	return get_node_or_null("/root/SaveManager")

func get_moeda(tipo: String) -> int:
	var save := _save()
	if save == null:
		return 0
	return int(save.save_data.get(tipo, 0))

func add_moeda(tipo: String, qtd: int) -> void:
	var save := _save()
	if save == null:
		return
	save.save_data[tipo] = int(save.save_data.get(tipo, 0)) + qtd
	save.store()
	moeda_alterada.emit(tipo, get_moeda(tipo))

func get_material(tipo: String) -> int:
	var save := _save()
	if save == null:
		return 0
	var mat: Dictionary = save.save_data.get("mat", {})
	return int(mat.get(tipo, 0))

func add_material(tipo: String, qtd: int) -> void:
	var save := _save()
	if save == null:
		return
	if not (save.save_data.get("mat", null) is Dictionary):
		save.save_data["mat"] = {}
	save.save_data["mat"][tipo] = int(save.save_data["mat"].get(tipo, 0)) + qtd
	save.store()
	material_alterado.emit(tipo, get_material(tipo))

func tem_recursos(custos: Dictionary) -> bool:
	for k in custos:
		var precisa := int(custos[k])
		if k in ["ouro", "cristais", "jade", "pb"]:
			if get_moeda(k) < precisa:
				return false
		else:
			if get_material(k) < precisa:
				return false
	return true

func consumir(custos: Dictionary) -> bool:
	if not tem_recursos(custos):
		return false
	for k in custos:
		var qtd := int(custos[k])
		if k in ["ouro", "cristais", "jade", "pb"]:
			add_moeda(k, -qtd)
		else:
			add_material(k, -qtd)
	return true
