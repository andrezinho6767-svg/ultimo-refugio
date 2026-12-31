extends Node
class_name NPCManager
# Sistema de NPCs

signal dialogo_iniciado(npc_id: String)

func interagir(npc_id: String) -> Dictionary:
	dialogo_iniciado.emit(npc_id)
	return {"success": true, "npc": npc_id}
