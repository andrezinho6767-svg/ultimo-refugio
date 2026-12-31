extends Node
class_name AnalyticsManager
# Analytics e métricas (placeholder)

var eventos: Array = []

func registrar_evento(nome: String, dados: Dictionary = {}) -> void:
	eventos.append({"nome": nome, "dados": dados, "tempo": Time.get_unix_time_from_system()})
