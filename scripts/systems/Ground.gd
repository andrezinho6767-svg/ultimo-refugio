extends StaticBody3D

func _ready() -> void:
	var mesh = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(50, 50)
	mesh.mesh = plane
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.22, 0.18)
	mat.roughness = 0.9
	mesh.material_override = mat
	add_child(mesh)
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(50, 0.2, 50)
	col.shape = shape
	col.position.y = -0.1
	add_child(col)
