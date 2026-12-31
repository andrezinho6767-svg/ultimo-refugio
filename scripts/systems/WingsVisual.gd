extends Node3D

func _ready() -> void:
	var left = MeshInstance3D.new()
	var right = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(0.6, 0.3)
	left.mesh = plane
	right.mesh = plane
	left.position = Vector3(-0.35, 1.3, -0.1)
	right.position = Vector3(0.35, 1.3, -0.1)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.8, 1.0, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	left.material_override = mat
	right.material_override = mat
	add_child(left)
	add_child(right)

func _process(_delta: float) -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		global_position = players[0].global_position
		global_rotation = players[0].global_rotation
