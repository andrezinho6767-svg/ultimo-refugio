extends Node
class_name CrashReportManager
# Relatório de crashes (placeholder)

var relatorios: Array = []

func registrar_erro(erro: String) -> void:
	relatorios.append({"erro": erro, "tempo": Time.get_unix_time_from_system()})
	push_error(erro)
