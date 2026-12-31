extends Node
class_name WaypointManager
# Pontos de teleporte

var waypoints: Dictionary = {}

func adicionar(id: String, pos: Vector2) -> void:
	waypoints[id] = pos

func teleportar(id: String) -> Vector2:
	return waypoints.get(id, Vector2.ZERO)
