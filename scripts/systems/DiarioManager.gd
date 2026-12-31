extends Node
class_name DiarioManager
# Diário de eventos e log

var eventos: Array = []

func registrar(evento: String) -> void:
	eventos.append({"evento": evento, "tempo": Time.get_unix_time_from_system()})
