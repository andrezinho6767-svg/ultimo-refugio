extends Node3D

var owner_node: Node3D

func _ready() -> void:
	var mesh = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.25
	mesh.mesh = sphere
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.7, 0.2)
	mesh.material_override = mat
	add_child(mesh)

func _process(delta: float) -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var target = players[0].global_position + Vector3(1.2, 0.5, 0.8)
	global_position = global_position.lerp(target, 4.0 * delta)
