extends RefCounted
class_name ProceduralCharacters
# Modelos low-poly procedurais para heróis (por classe) e inimigos (por arquétipo),
# usados quando os .glb externos não existem. Compatíveis com KayKitPainterlyApplier.


static func _mat(color: Color, emissive: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.72
	if emissive != Color.BLACK:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = 1.2
	return m


static func _box(size: Vector3, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emissive: Color = Color.BLACK) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _mat(color, emissive)
	mi.position = pos
	mi.rotation_degrees = rot
	return mi


static func _cyl(r_top: float, r_bot: float, h: float, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emissive: Color = Color.BLACK) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = 8
	mi.mesh = mesh
	mi.material_override = _mat(color, emissive)
	mi.position = pos
	mi.rotation_degrees = rot
	return mi


static func _sph(radius: float, pos: Vector3, color: Color, emissive: Color = Color.BLACK) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	mi.mesh = mesh
	mi.material_override = _mat(color, emissive)
	mi.position = pos
	return mi


## Constrói um herói low-poly distinto para cada uma das 5 classes.
static func build_hero(classe: String) -> Node3D:
	var root := Node3D.new()
	root.name = "HeroVisual"
	var c := classe.to_lower()

	var palette := {
		"warrior": {"body": Color(0.2, 0.42, 0.82), "trim": Color(0.85, 0.72, 0.35), "cloak": Color(0.65, 0.16, 0.18)},
		"trojan":  {"body": Color(0.68, 0.18, 0.18), "trim": Color(0.32, 0.32, 0.38), "cloak": Color(0.22, 0.12, 0.12)},
		"archer":  {"body": Color(0.2, 0.56, 0.32), "trim": Color(0.55, 0.38, 0.2),  "cloak": Color(0.14, 0.36, 0.22)},
		"ninja":   {"body": Color(0.22, 0.18, 0.36), "trim": Color(0.75, 0.25, 0.45), "cloak": Color(0.12, 0.1, 0.2)},
		"taoist":  {"body": Color(0.86, 0.82, 0.72), "trim": Color(0.9, 0.72, 0.25),  "cloak": Color(0.24, 0.48, 0.76)},
	}
	var pal: Dictionary = palette.get(c, palette["warrior"])
	var skin := Color(0.92, 0.76, 0.62)

	# Pernas / botas
	root.add_child(_box(Vector3(0.2, 0.5, 0.22), Vector3(-0.14, 0.25, 0), Color(0.22, 0.18, 0.16)))
	root.add_child(_box(Vector3(0.2, 0.5, 0.22), Vector3(0.14, 0.25, 0), Color(0.22, 0.18, 0.16)))
	# Torso + cinto
	root.add_child(_box(Vector3(0.56, 0.68, 0.34), Vector3(0, 0.84, 0), pal.body))
	root.add_child(_box(Vector3(0.6, 0.12, 0.38), Vector3(0, 0.58, 0), pal.trim))
	# Ombreiras
	root.add_child(_box(Vector3(0.22, 0.22, 0.32), Vector3(-0.38, 1.06, 0), pal.trim))
	root.add_child(_box(Vector3(0.22, 0.22, 0.32), Vector3(0.38, 1.06, 0), pal.trim))
	# Capa nas costas
	root.add_child(_box(Vector3(0.48, 0.65, 0.08), Vector3(0, 0.82, 0.21), pal.cloak, Vector3(10, 0, 0)))
	# Cabeça
	root.add_child(_sph(0.24, Vector3(0, 1.42, 0), skin))

	# Pivô da arma (animado ao atacar)
	var weapon_pivot := Node3D.new()
	weapon_pivot.name = "WeaponPivot"
	weapon_pivot.position = Vector3(0.42, 0.9, -0.1)
	root.add_child(weapon_pivot)

	match c:
		"warrior":
			# Elmo com crista
			root.add_child(_cyl(0.26, 0.26, 0.2, Vector3(0, 1.54, 0), Color(0.6, 0.64, 0.7)))
			root.add_child(_box(Vector3(0.08, 0.22, 0.36), Vector3(0, 1.68, 0), pal.cloak))
			# Espada larga na mão direita
			weapon_pivot.add_child(_box(Vector3(0.08, 0.95, 0.12), Vector3(0, 0.38, -0.2), Color(0.82, 0.86, 0.92), Vector3(-20, 0, 0)))
			weapon_pivot.add_child(_box(Vector3(0.28, 0.08, 0.1), Vector3(0, -0.05, -0.08), pal.trim))
			# Escudo na mão esquerda
			root.add_child(_box(Vector3(0.1, 0.65, 0.48), Vector3(-0.46, 0.86, -0.18), pal.body, Vector3(0, 15, 0)))
			root.add_child(_box(Vector3(0.12, 0.22, 0.22), Vector3(-0.47, 0.86, -0.18), pal.trim, Vector3(0, 15, 0)))
		"trojan":
			# Elmo com chifres
			root.add_child(_cyl(0.25, 0.26, 0.22, Vector3(0, 1.52, 0), Color(0.28, 0.28, 0.32)))
			root.add_child(_cyl(0.02, 0.07, 0.3, Vector3(-0.26, 1.64, 0), Color(0.88, 0.84, 0.72), Vector3(0, 0, 35)))
			root.add_child(_cyl(0.02, 0.07, 0.3, Vector3(0.26, 1.64, 0), Color(0.88, 0.84, 0.72), Vector3(0, 0, -35)))
			# Machados duplos
			weapon_pivot.add_child(_cyl(0.04, 0.04, 0.85, Vector3(0, 0.25, -0.15), Color(0.42, 0.26, 0.14), Vector3(-25, 0, 0)))
			weapon_pivot.add_child(_box(Vector3(0.08, 0.32, 0.3), Vector3(0, 0.56, -0.3), Color(0.75, 0.78, 0.82), Vector3(-25, 0, 0)))
			root.add_child(_cyl(0.04, 0.04, 0.85, Vector3(-0.44, 0.96, -0.2), Color(0.42, 0.26, 0.14), Vector3(-25, 0, 0)))
			root.add_child(_box(Vector3(0.08, 0.32, 0.3), Vector3(-0.44, 1.24, -0.34), Color(0.75, 0.78, 0.82), Vector3(-25, 0, 0)))
		"archer":
			# Capuz + aljava nas costas
			root.add_child(_cyl(0.12, 0.28, 0.28, Vector3(0, 1.56, 0.02), pal.cloak))
			root.add_child(_cyl(0.1, 0.08, 0.55, Vector3(0.16, 1.0, 0.26), pal.trim, Vector3(15, 0, -18)))
			# Arco na mão
			weapon_pivot.add_child(_box(Vector3(0.06, 0.95, 0.08), Vector3(0, 0.12, -0.28), Color(0.58, 0.38, 0.18)))
			weapon_pivot.add_child(_box(Vector3(0.03, 0.88, 0.03), Vector3(0, 0.12, -0.16), Color(0.9, 0.88, 0.8)))
		"ninja":
			# Máscara e faixa esvoaçante
			root.add_child(_cyl(0.25, 0.25, 0.26, Vector3(0, 1.46, 0), Color(0.14, 0.12, 0.22)))
			root.add_child(_box(Vector3(0.32, 0.08, 0.12), Vector3(0, 1.46, -0.22), Color(0.95, 0.88, 0.75)))
			root.add_child(_box(Vector3(0.14, 0.1, 0.55), Vector3(0, 1.42, 0.38), pal.trim, Vector3(-18, 0, 0)))
			# Adagas duplas
			weapon_pivot.add_child(_box(Vector3(0.05, 0.55, 0.08), Vector3(0, 0.12, -0.25), Color(0.75, 0.8, 0.9), Vector3(-55, 0, 0)))
			root.add_child(_box(Vector3(0.05, 0.55, 0.08), Vector3(-0.42, 0.86, -0.32), Color(0.75, 0.8, 0.9), Vector3(-55, 0, 0)))
		"taoist":
			# Chapéu cônico místico
			root.add_child(_cyl(0.04, 0.42, 0.24, Vector3(0, 1.64, 0), pal.trim))
			# Cajado com orbe brilhante
			weapon_pivot.add_child(_cyl(0.04, 0.04, 1.45, Vector3(0, 0.32, -0.18), Color(0.45, 0.3, 0.16)))
			weapon_pivot.add_child(_sph(0.14, Vector3(0, 1.1, -0.18), Color(0.4, 0.88, 1.0), Color(0.3, 0.8, 1.0)))
	return root


## Constrói um inimigo low-poly com silhueta própria por arquétipo.
static func build_enemy(archetype: String, tint: Color, is_boss: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "EnemyVisual"
	var base := tint if tint != Color.WHITE else Color(0.75, 0.22, 0.22)
	var dark := base.darkened(0.35)

	if is_boss:
		# Titã blindado com coroa e montante
		root.add_child(_box(Vector3(0.85, 0.95, 0.55), Vector3(0, 0.9, 0), Color(0.48, 0.1, 0.14)))
		root.add_child(_box(Vector3(0.32, 0.45, 0.32), Vector3(-0.26, 0.24, 0), Color(0.22, 0.1, 0.12)))
		root.add_child(_box(Vector3(0.32, 0.45, 0.32), Vector3(0.26, 0.24, 0), Color(0.22, 0.1, 0.12)))
		root.add_child(_sph(0.34, Vector3(0, 1.62, 0), Color(0.65, 0.14, 0.18), Color(0.35, 0.04, 0.04)))
		root.add_child(_cyl(0.38, 0.32, 0.24, Vector3(0, 1.92, 0), Color(0.95, 0.78, 0.25)))
		root.add_child(_box(Vector3(0.14, 1.45, 0.2), Vector3(0.62, 1.15, -0.25), Color(0.85, 0.25, 0.22), Vector3(-20, 0, 0), Color(0.6, 0.1, 0.1)))
		return root

	match archetype:
		"ranged":
			# Arqueiro / Mago sombrio esguio com capuz e cajado brilhante
			root.add_child(_cyl(0.18, 0.32, 0.95, Vector3(0, 0.5, 0), base))
			root.add_child(_sph(0.22, Vector3(0, 1.16, 0), dark))
			root.add_child(_cyl(0.04, 0.28, 0.3, Vector3(0, 1.38, 0), dark))
			root.add_child(_cyl(0.035, 0.035, 1.25, Vector3(0.35, 0.72, -0.14), Color(0.3, 0.2, 0.28)))
			root.add_child(_sph(0.11, Vector3(0.35, 1.38, -0.14), Color(0.9, 0.3, 1.0), Color(0.85, 0.2, 1.0)))
		"charger":
			# Bruto corcunda largo com chifres
			root.add_child(_box(Vector3(0.74, 0.68, 0.54), Vector3(0, 0.68, 0), base))
			root.add_child(_box(Vector3(0.22, 0.4, 0.24), Vector3(-0.22, 0.2, 0), dark))
			root.add_child(_box(Vector3(0.22, 0.4, 0.24), Vector3(0.22, 0.2, 0), dark))
			root.add_child(_sph(0.24, Vector3(0, 1.08, -0.18), dark))
			root.add_child(_cyl(0.02, 0.08, 0.36, Vector3(-0.24, 1.22, -0.26), Color(0.9, 0.85, 0.72), Vector3(-45, 0, 25)))
			root.add_child(_cyl(0.02, 0.08, 0.36, Vector3(0.24, 1.22, -0.26), Color(0.9, 0.85, 0.72), Vector3(-45, 0, -25)))
		"healer":
			# Acólito curandeiro com manto e auréola esmeralda
			root.add_child(_cyl(0.22, 0.36, 0.96, Vector3(0, 0.48, 0), base))
			root.add_child(_sph(0.21, Vector3(0, 1.16, 0), Color(0.85, 0.92, 0.85)))
			root.add_child(_box(Vector3(0.32, 0.08, 0.08), Vector3(0, 1.56, 0), Color(0.3, 1.0, 0.5), Vector3.ZERO, Color(0.2, 0.95, 0.4)))
			root.add_child(_box(Vector3(0.08, 0.32, 0.08), Vector3(0, 1.56, 0), Color(0.3, 1.0, 0.5), Vector3.ZERO, Color(0.2, 0.95, 0.4)))
		_:
			# Humanoide corpo a corpo padrão (Zumbi / Esqueleto / Goblin / Demônio / Cavaleiro)
			root.add_child(_box(Vector3(0.46, 0.58, 0.3), Vector3(0, 0.68, 0), base))
			root.add_child(_box(Vector3(0.16, 0.4, 0.18), Vector3(-0.12, 0.2, 0), dark))
			root.add_child(_box(Vector3(0.16, 0.4, 0.18), Vector3(0.12, 0.2, 0), dark))
			root.add_child(_sph(0.21, Vector3(0, 1.16, 0), base.lightened(0.15)))
			root.add_child(_box(Vector3(0.1, 0.52, 0.1), Vector3(0.34, 0.72, -0.18), Color(0.5, 0.45, 0.42), Vector3(-30, 0, 0)))
	return root
