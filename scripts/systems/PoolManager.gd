extends Node
class_name PoolManager
# Object pooling para performance

var pools: Dictionary = {}

func get_from_pool(tipo: String) -> Node:
	if not pools.has(tipo):
		pools[tipo] = []
	if pools[tipo].is_empty():
		return null
	return pools[tipo].pop_back()

func return_to_pool(tipo: String, node: Node) -> void:
	if not pools.has(tipo):
		pools[tipo] = []
	pools[tipo].append(node)
