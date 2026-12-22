extends RefCounted

# Monta um personagem com formas básicas (sem modelo 3D externo).
# Retorna os pivôs de braços e pernas para as animações.
static func build(root: Node3D, gi: Color, pants: Color, skin: Color, hair: Color, spiky: bool) -> Dictionary:
	var legs: Array = []
	var arms: Array = []
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.15 * side, 0.8, 0)
		root.add_child(hip)
		_part(hip, _cyl(0.12, 0.8), pants, Vector3(0, -0.4, 0))
		_part(hip, _box(Vector3(0.18, 0.1, 0.3)), Color(0.1, 0.1, 0.1), Vector3(0, -0.8, -0.05))
		legs.append(hip)

		var sh := Node3D.new()
		sh.position = Vector3(0.38 * side, 1.35, 0)
		root.add_child(sh)
		_part(sh, _cyl(0.09, 0.6), gi, Vector3(0, -0.3, 0))
		_part(sh, _sphere(0.1), skin, Vector3(0, -0.65, 0))
		arms.append(sh)

	_part(root, _box(Vector3(0.55, 0.6, 0.3)), gi, Vector3(0, 1.1, 0))
	_part(root, _box(Vector3(0.58, 0.08, 0.32)), Color(0.1, 0.1, 0.15), Vector3(0, 0.8, 0))
	_part(root, _sphere(0.2), skin, Vector3(0, 1.6, 0))
	_part(root, _sphere(0.035), Color(0.05, 0.05, 0.05), Vector3(-0.08, 1.62, -0.18))
	_part(root, _sphere(0.035), Color(0.05, 0.05, 0.05), Vector3(0.08, 1.62, -0.18))
	if spiky:
		_part(root, _cone(0.35, 0.09), hair, Vector3(0, 1.95, 0))
		_part(root, _cone(0.3, 0.08), hair, Vector3(-0.1, 1.9, 0.02), Vector3(0, 0, 25))
		_part(root, _cone(0.3, 0.08), hair, Vector3(0.1, 1.9, 0.02), Vector3(0, 0, -25))
		_part(root, _cone(0.3, 0.08), hair, Vector3(0, 1.88, -0.1), Vector3(-25, 0, 0))
	return {"legs": legs, "arms": arms}


static func _part(root: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	root.add_child(mi)


static func _cyl(radius: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	return c


static func _cone(height: float, radius: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = radius
	c.height = height
	return c


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _sphere(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return s
