extends Node
class_name BackupManager
# Sistema de backup de save

func criar_backup() -> Dictionary:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return {"success": false}
	# Placeholder — copiar save_data
	return {"success": true, "msg": "Backup criado"}
