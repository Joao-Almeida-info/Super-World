extends RefCounted

# Monta um personagem simples com formas básicas (sem modelo 3D externo).
static func build(root: Node3D, gi: Color, pants: Color, skin: Color, hair: Color, spiky: bool) -> void:
	_part(root, _cyl(0.12, 0.8), pants, Vector3(-0.15, 0.4, 0))
	_part(root, _cyl(0.12, 0.8), pants, Vector3(0.15, 0.4, 0))
	_part(root, _box(Vector3(0.55, 0.6, 0.3)), gi, Vector3(0, 1.1, 0))
	_part(root, _cyl(0.09, 0.6), gi, Vector3(-0.38, 1.1, 0))
	_part(root, _cyl(0.09, 0.6), gi, Vector3(0.38, 1.1, 0))
	_part(root, _sphere(0.2), skin, Vector3(0, 1.6, 0))
	if spiky:
		_part(root, _cone(0.35, 0.09), hair, Vector3(0, 1.95, 0))
		_part(root, _cone(0.3, 0.08), hair, Vector3(-0.1, 1.9, 0.02), Vector3(0, 0, 25))
		_part(root, _cone(0.3, 0.08), hair, Vector3(0.1, 1.9, 0.02), Vector3(0, 0, -25))
		_part(root, _cone(0.3, 0.08), hair, Vector3(0, 1.88, -0.1), Vector3(-25, 0, 0))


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
